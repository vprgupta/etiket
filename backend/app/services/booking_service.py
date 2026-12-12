import secrets
from datetime import datetime, timedelta, timezone
from decimal import Decimal

from fastapi import HTTPException, status
from sqlalchemy import and_, or_, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.redis_client import realtime_hub
from app.core.security import generate_qr_token
from app.integrations.payment_gateway import PaymentGatewayAdapter
from app.models.entities import (
    Booking,
    BookingPassenger,
    BookingStatus,
    HoldStatus,
    Notification,
    Operator,
    Payment,
    PaymentStatus,
    Refund,
    RefundStatus,
    Route,
    SeatHold,
    SeatStatus,
    Stop,
    Trip,
    TripSeat,
    Vehicle,
)
from app.schemas.dto import BookingCreateRequest, BookingOut, BookingPassengerOut


def _as_utc(dt: datetime | None) -> datetime | None:
    if dt is None:
        return None
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


async def acquire_seat_hold(
    db: AsyncSession, *, trip_id: str, user_id: str, seat_codes: list[str]
) -> SeatHold:
    settings = get_settings()
    normalized = sorted({s.strip().upper() for s in seat_codes if s.strip()})
    if not normalized or len(normalized) > settings.MAX_SEATS_PER_HOLD:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Select between 1 and {settings.MAX_SEATS_PER_HOLD} valid seats",
        )

    trip_res = await db.execute(select(Trip).where(Trip.id == trip_id))
    trip = trip_res.scalar_one_or_none()
    if trip is None:
        raise HTTPException(status_code=404, detail="Trip not found")

    now = datetime.now(timezone.utc)
    expires_at = now + timedelta(seconds=settings.SEAT_HOLD_TTL_SECONDS)

    # Lock rows in deterministic ID order to prevent deadlocks under concurrent requests
    stmt = (
        select(TripSeat)
        .where(TripSeat.trip_id == trip_id, TripSeat.seat_code.in_(normalized))
        .order_by(TripSeat.id)
        .with_for_update()
    )
    seats = list((await db.execute(stmt)).scalars().all())
    if len(seats) != len(normalized):
        found = {s.seat_code for s in seats}
        missing = sorted(set(normalized) - found)
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Seats not found on this trip: {', '.join(missing)}",
        )

    unavailable: list[str] = []
    reclaim_hold_ids: set[str] = set()
    for seat in seats:
        if seat.seat_type in ("aisle", "empty", "driver"):
            unavailable.append(seat.seat_code)
        elif seat.status == SeatStatus.booked or seat.status == SeatStatus.blocked:
            unavailable.append(seat.seat_code)
        elif seat.status == SeatStatus.held:
            exp = _as_utc(seat.hold_expires_at)
            if exp is not None and exp > now:
                unavailable.append(seat.seat_code)
            elif seat.held_by_hold_id:
                reclaim_hold_ids.add(seat.held_by_hold_id)

    if unavailable:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail={
                "code": "seat_unavailable",
                "message": f"Seats already held or booked: {', '.join(unavailable)}",
                "unavailable_seats": unavailable,
            },
        )

    if reclaim_hold_ids:
        old_holds = (
            await db.execute(
                select(SeatHold).where(SeatHold.id.in_(reclaim_hold_ids))
            )
        ).scalars().all()
        for oh in old_holds:
            if oh.status == HoldStatus.active:
                oh.status = HoldStatus.expired

    hold = SeatHold(
        trip_id=trip_id,
        user_id=user_id,
        seat_codes=normalized,
        status=HoldStatus.active,
        expires_at=expires_at,
    )
    db.add(hold)
    await db.flush()

    # Atomic conditional update (defense-in-depth alongside FOR UPDATE)
    updated_count = 0
    for seat in seats:
        res = await db.execute(
            update(TripSeat)
            .where(
                TripSeat.id == seat.id,
                TripSeat.version == seat.version,
                or_(
                    TripSeat.status == SeatStatus.available,
                    and_(
                        TripSeat.status == SeatStatus.held,
                        TripSeat.hold_expires_at <= now,
                    ),
                ),
            )
            .values(
                status=SeatStatus.held,
                held_by_hold_id=hold.id,
                hold_expires_at=expires_at,
                version=seat.version + 1,
            )
        )
        updated_count += res.rowcount or 0

    if updated_count != len(seats):
        await db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail={
                "code": "seat_unavailable",
                "message": "One or more seats were locked by another traveler",
                "unavailable_seats": normalized,
            },
        )

    await db.commit()
    await db.refresh(hold)

    await realtime_hub.cache_hold_hint(
        trip_id, normalized, hold.id, settings.SEAT_HOLD_TTL_SECONDS
    )
    await realtime_hub.publish(
        f"trip:{trip_id}:seats",
        {
            "event": "seat_held",
            "trip_id": trip_id,
            "seat_codes": normalized,
            "status": "held",
            "hold_expires_at": expires_at.isoformat(),
        },
    )
    return hold


async def release_seat_hold(
    db: AsyncSession, *, hold_id: str, user_id: str
) -> None:
    hold_res = await db.execute(
        select(SeatHold).where(SeatHold.id == hold_id).with_for_update()
    )
    hold = hold_res.scalar_one_or_none()
    if hold is None or hold.user_id != user_id:
        raise HTTPException(status_code=404, detail="Seat hold not found")
    if hold.status != HoldStatus.active:
        return

    seats = (
        await db.execute(
            select(TripSeat)
            .where(TripSeat.trip_id == hold.trip_id, TripSeat.held_by_hold_id == hold.id)
            .with_for_update()
        )
    ).scalars().all()
    for s in seats:
        s.status = SeatStatus.available
        s.held_by_hold_id = None
        s.hold_expires_at = None
        s.version += 1

    hold.status = HoldStatus.released
    await db.commit()

    await realtime_hub.clear_hold_hint(hold.trip_id, hold.seat_codes)
    await realtime_hub.publish(
        f"trip:{hold.trip_id}:seats",
        {
            "event": "seat_released",
            "trip_id": hold.trip_id,
            "seat_codes": hold.seat_codes,
            "status": "available",
        },
    )


async def create_booking_from_hold(
    db: AsyncSession, *, user_id: str, payload: BookingCreateRequest
) -> BookingOut:
    now = datetime.now(timezone.utc)
    hold_res = await db.execute(
        select(SeatHold).where(SeatHold.id == payload.hold_id).with_for_update()
    )
    hold = hold_res.scalar_one_or_none()
    if hold is None or hold.user_id != user_id:
        raise HTTPException(status_code=404, detail="Seat hold not found")
    if hold.status != HoldStatus.active:
        raise HTTPException(
            status_code=409, detail=f"Seat hold is {hold.status.value}, not active"
        )
    exp = _as_utc(hold.expires_at)
    if exp is not None and exp <= now:
        hold.status = HoldStatus.expired
        await db.commit()
        raise HTTPException(status_code=409, detail="Seat hold has expired")

    req_codes = sorted({p.seat_code.strip().upper() for p in payload.passengers})
    if req_codes != sorted(hold.seat_codes):
        raise HTTPException(
            status_code=400,
            detail="Passenger seat codes must exactly match the locked seat hold",
        )

    boarding_stop = (
        await db.execute(select(Stop).where(Stop.id == payload.boarding_stop_id))
    ).scalar_one_or_none()
    dropoff_stop = (
        await db.execute(select(Stop).where(Stop.id == payload.dropoff_stop_id))
    ).scalar_one_or_none()
    if boarding_stop is None or dropoff_stop is None:
        raise HTTPException(status_code=400, detail="Invalid boarding or drop-off stop")
    if boarding_stop.sequence_order >= dropoff_stop.sequence_order:
        raise HTTPException(
            status_code=400, detail="Drop-off stop must come after boarding stop"
        )

    trip_seats = (
        await db.execute(
            select(TripSeat).where(
                TripSeat.trip_id == hold.trip_id,
                TripSeat.seat_code.in_(req_codes),
            )
        )
    ).scalars().all()
    seat_by_code = {s.seat_code: s for s in trip_seats}

    subtotal = Decimal("0.00")
    for p in payload.passengers:
        seat = seat_by_code[p.seat_code.strip().upper()]
        subtotal += Decimal(str(seat.fare))

    service_fee = (subtotal * Decimal("0.05")).quantize(Decimal("0.01"))
    tax_amount = (subtotal * Decimal("0.08")).quantize(Decimal("0.01"))
    total_amount = subtotal + service_fee + tax_amount

    trip = (await db.execute(select(Trip).where(Trip.id == hold.trip_id))).scalar_one()
    ref = f"RS{secrets.token_hex(4).upper()}"

    booking = Booking(
        booking_reference=ref,
        trip_id=trip.id,
        user_id=user_id,
        hold_id=hold.id,
        boarding_stop_id=boarding_stop.id,
        dropoff_stop_id=dropoff_stop.id,
        subtotal=float(subtotal),
        service_fee=float(service_fee),
        tax_amount=float(tax_amount),
        total_amount=float(total_amount),
        currency=trip.currency,
        status=BookingStatus.pending_payment,
        whatsapp_opt_in=payload.whatsapp_opt_in,
        whatsapp_phone=payload.whatsapp_phone,
        alarm_enabled=payload.alarm_enabled,
        alarm_radius_km=payload.alarm_radius_km,
        alarm_area_name=payload.alarm_area_name or dropoff_stop.name,
        alarm_latitude=payload.alarm_latitude if payload.alarm_latitude is not None else dropoff_stop.latitude,
        alarm_longitude=payload.alarm_longitude if payload.alarm_longitude is not None else dropoff_stop.longitude,
    )
    db.add(booking)
    await db.flush()

    for p in payload.passengers:
        code = p.seat_code.strip().upper()
        seat = seat_by_code[code]
        db.add(
            BookingPassenger(
                booking_id=booking.id,
                seat_code=code,
                full_name=p.full_name,
                age=p.age,
                gender=p.gender,
                id_document_last4=p.id_document_last4,
                fare_amount=float(seat.fare),
            )
        )

    await db.commit()
    return await build_booking_out(db, booking.id)


async def initiate_payment_intent(
    db: AsyncSession, *, booking_id: str, user_id: str, provider: str
) -> tuple[Payment, str]:
    booking = (
        await db.execute(select(Booking).where(Booking.id == booking_id))
    ).scalar_one_or_none()
    if booking is None or booking.user_id != user_id:
        raise HTTPException(status_code=404, detail="Booking not found")
    if booking.status != BookingStatus.pending_payment:
        raise HTTPException(
            status_code=409,
            detail=f"Cannot pay for booking in status {booking.status.value}",
        )

    payment = Payment(
        booking_id=booking.id,
        user_id=user_id,
        provider=provider,
        provider_intent_id=f"pending_{secrets.token_hex(6)}",
        amount=float(booking.total_amount),
        currency=booking.currency,
        status=PaymentStatus.initiated,
    )
    db.add(payment)
    await db.flush()

    provider_intent_id, challenge = PaymentGatewayAdapter.create_intent(
        payment_id=payment.id,
        provider=provider,
        amount=float(booking.total_amount),
    )
    payment.provider_intent_id = provider_intent_id
    await db.commit()
    await db.refresh(payment)
    return payment, challenge


async def confirm_payment_server_side(
    db: AsyncSession,
    *,
    payment_id: str,
    user_id: str,
    verification_token: str,
    signature: str,
) -> BookingOut:
    now = datetime.now(timezone.utc)
    payment = (
        await db.execute(
            select(Payment).where(Payment.id == payment_id).with_for_update()
        )
    ).scalar_one_or_none()
    if payment is None or payment.user_id != user_id:
        raise HTTPException(status_code=404, detail="Payment record not found")

    if not PaymentGatewayAdapter.verify_confirmation(
        payment_id=payment.id,
        provider_intent_id=payment.provider_intent_id,
        amount=float(payment.amount),
        verification_token=verification_token,
        signature=signature,
    ):
        payment.status = PaymentStatus.failed
        await db.commit()
        raise HTTPException(
            status_code=status.HTTP_402_PAYMENT_REQUIRED,
            detail="Payment verification failed: invalid server signature or token",
        )

    booking = (
        await db.execute(
            select(Booking).where(Booking.id == payment.booking_id).with_for_update()
        )
    ).scalar_one()

    if booking.status == BookingStatus.confirmed:
        return await build_booking_out(db, booking.id)

    hold = (
        await db.execute(
            select(SeatHold).where(SeatHold.id == booking.hold_id).with_for_update()
        )
    ).scalar_one_or_none()
    if hold is None or hold.status != HoldStatus.active:
        raise HTTPException(
            status_code=409,
            detail="Seat hold is no longer active; payment cannot finalize booking",
        )
    exp = _as_utc(hold.expires_at)
    if exp is not None and exp <= now:
        hold.status = HoldStatus.expired
        booking.status = BookingStatus.expired
        await db.commit()
        raise HTTPException(
            status_code=409,
            detail="Seat hold expired before payment verification",
        )

    seats = (
        await db.execute(
            select(TripSeat)
            .where(
                TripSeat.trip_id == booking.trip_id,
                TripSeat.seat_code.in_(hold.seat_codes),
            )
            .order_by(TripSeat.id)
            .with_for_update()
        )
    ).scalars().all()

    for seat in seats:
        if seat.status != SeatStatus.held or seat.held_by_hold_id != hold.id:
            raise HTTPException(
                status_code=409,
                detail=f"Seat {seat.seat_code} ownership changed before confirmation",
            )

    updated_count = 0
    for seat in seats:
        res = await db.execute(
            update(TripSeat)
            .where(
                TripSeat.id == seat.id,
                TripSeat.version == seat.version,
                TripSeat.status == SeatStatus.held,
                TripSeat.held_by_hold_id == hold.id,
            )
            .values(
                status=SeatStatus.booked,
                booking_id=booking.id,
                held_by_hold_id=None,
                hold_expires_at=None,
                version=seat.version + 1,
            )
        )
        updated_count += res.rowcount or 0

    if updated_count != len(seats):
        await db.rollback()
        raise HTTPException(
            status_code=409,
            detail="Concurrent seat state change detected during payment confirmation",
        )

    hold.status = HoldStatus.converted
    payment.status = PaymentStatus.verified
    payment.verified_at = now
    payment.raw_verification_payload = {
        "verified": True,
        "provider_intent_id": payment.provider_intent_id,
        "verified_at": now.isoformat(),
    }
    booking.status = BookingStatus.confirmed
    booking.qr_token = generate_qr_token(booking.booking_reference, booking.trip_id)

    db.add(
        Notification(
            user_id=booking.user_id,
            title="RideSeat Ticket Confirmed",
            body=f"Booking {booking.booking_reference} confirmed for seats {', '.join(hold.seat_codes)}.",
            channel="push",
            status="queued",
            metadata_json={"booking_id": booking.id},
        )
    )
    await db.commit()

    await realtime_hub.clear_hold_hint(booking.trip_id, hold.seat_codes)
    await realtime_hub.publish(
        f"trip:{booking.trip_id}:seats",
        {
            "event": "seat_booked",
            "trip_id": booking.trip_id,
            "seat_codes": hold.seat_codes,
            "status": "booked",
        },
    )
    return await build_booking_out(db, booking.id)


async def cancel_booking_with_refund(
    db: AsyncSession, *, booking_id: str, user_id: str, reason: str
) -> BookingOut:
    booking = (
        await db.execute(
            select(Booking).where(Booking.id == booking_id).with_for_update()
        )
    ).scalar_one_or_none()
    if booking is None or booking.user_id != user_id:
        raise HTTPException(status_code=404, detail="Booking not found")
    if booking.status not in (BookingStatus.confirmed, BookingStatus.pending_payment):
        raise HTTPException(
            status_code=409,
            detail=f"Cannot cancel booking in status {booking.status.value}",
        )

    seats = (
        await db.execute(
            select(TripSeat)
            .where(TripSeat.booking_id == booking.id)
            .with_for_update()
        )
    ).scalars().all()
    released_codes = [s.seat_code for s in seats]
    for seat in seats:
        seat.status = SeatStatus.available
        seat.booking_id = None
        seat.version += 1

    if booking.status == BookingStatus.confirmed:
        payment = (
            await db.execute(
                select(Payment).where(
                    Payment.booking_id == booking.id,
                    Payment.status == PaymentStatus.verified,
                )
            )
        ).scalar_one_or_none()
        if payment is not None:
            refund_amount = (Decimal(str(booking.total_amount)) * Decimal("0.90")).quantize(
                Decimal("0.01")
            )
            db.add(
                Refund(
                    booking_id=booking.id,
                    payment_id=payment.id,
                    amount=float(refund_amount),
                    reason=reason,
                    status=RefundStatus.pending,
                )
            )

    booking.status = BookingStatus.cancelled
    await db.commit()

    if released_codes:
        await realtime_hub.publish(
            f"trip:{booking.trip_id}:seats",
            {
                "event": "seat_released",
                "trip_id": booking.trip_id,
                "seat_codes": released_codes,
                "status": "available",
            },
        )
    return await build_booking_out(db, booking.id)


async def build_booking_out(db: AsyncSession, booking_id: str) -> BookingOut:
    booking = (
        await db.execute(select(Booking).where(Booking.id == booking_id))
    ).scalar_one()
    passengers = (
        await db.execute(
            select(BookingPassenger).where(BookingPassenger.booking_id == booking.id)
        )
    ).scalars().all()
    trip = (await db.execute(select(Trip).where(Trip.id == booking.trip_id))).scalar_one()
    route = (await db.execute(select(Route).where(Route.id == trip.route_id))).scalar_one()
    op = (
        await db.execute(select(Operator).where(Operator.id == trip.operator_id))
    ).scalar_one()
    vehicle = (
        await db.execute(select(Vehicle).where(Vehicle.id == trip.vehicle_id))
    ).scalar_one()
    b_stop = (
        await db.execute(select(Stop).where(Stop.id == booking.boarding_stop_id))
    ).scalar_one()
    d_stop = (
        await db.execute(select(Stop).where(Stop.id == booking.dropoff_stop_id))
    ).scalar_one()

    return BookingOut(
        id=booking.id,
        booking_reference=booking.booking_reference,
        trip_id=booking.trip_id,
        route_name=route.name,
        origin_city=route.origin_city,
        destination_city=route.destination_city,
        departure_time=trip.departure_time,
        operator_name=op.company_name,
        vehicle_model=vehicle.make_model,
        boarding_stop_name=b_stop.name,
        dropoff_stop_name=d_stop.name,
        subtotal=float(booking.subtotal),
        service_fee=float(booking.service_fee),
        tax_amount=float(booking.tax_amount),
        total_amount=float(booking.total_amount),
        currency=booking.currency,
        status=booking.status.value,
        qr_token=booking.qr_token,
        whatsapp_opt_in=booking.whatsapp_opt_in,
        whatsapp_phone=booking.whatsapp_phone,
        pickup_whatsapp_sent_at=booking.pickup_whatsapp_sent_at,
        alarm_enabled=booking.alarm_enabled,
        alarm_radius_km=booking.alarm_radius_km,
        alarm_area_name=booking.alarm_area_name,
        dropoff_alarm_triggered_at=booking.dropoff_alarm_triggered_at,
        passengers=[BookingPassengerOut.model_validate(p) for p in passengers],
        created_at=booking.created_at,
    )
