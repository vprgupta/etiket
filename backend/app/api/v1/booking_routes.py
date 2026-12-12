from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import get_current_user, require_roles
from app.core.redis_client import realtime_hub
from app.models.entities import (
    Booking,
    GpsTelemetry,
    Notification,
    Operator,
    Refund,
    Review,
    SupportTicket,
    Trip,
    User,
    UserRole,
)
from app.schemas.dto import (
    BookingAlertUpdateRequest,
    BookingCreateRequest,
    BookingOut,
    CancelBookingRequest,
    GpsTelemetryIn,
    GpsTelemetryOut,
    PaymentConfirmRequest,
    PaymentIntentOut,
    PaymentIntentRequest,
    RefundOut,
    ReviewCreateRequest,
    SeatHoldCreateRequest,
    SeatHoldOut,
    SupportTicketCreateRequest,
    SupportTicketOut,
)
from app.services.booking_service import (
    acquire_seat_hold,
    build_booking_out,
    cancel_booking_with_refund,
    confirm_payment_server_side,
    create_booking_from_hold,
    initiate_payment_intent,
    release_seat_hold,
)
from app.services.geo_alerts_service import evaluate_trip_geofence_alerts

router = APIRouter(tags=["bookings", "payments", "tracking", "support"])


@router.post("/holds", response_model=SeatHoldOut, status_code=201)
async def create_hold(
    payload: SeatHoldCreateRequest,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    hold = await acquire_seat_hold(
        db, trip_id=payload.trip_id, user_id=user.id, seat_codes=payload.seat_codes
    )
    return SeatHoldOut(
        id=hold.id,
        trip_id=hold.trip_id,
        seat_codes=hold.seat_codes,
        status=hold.status.value,
        expires_at=hold.expires_at,
    )


@router.delete("/holds/{hold_id}", status_code=204)
async def delete_hold(
    hold_id: str,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    await release_seat_hold(db, hold_id=hold_id, user_id=user.id)


@router.post("/bookings", response_model=BookingOut, status_code=201)
async def create_booking(
    payload: BookingCreateRequest,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    return await create_booking_from_hold(db, user_id=user.id, payload=payload)


@router.get("/bookings", response_model=list[BookingOut])
async def list_my_bookings(
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    bookings = (
        await db.execute(
            select(Booking)
            .where(Booking.user_id == user.id)
            .order_by(Booking.created_at.desc())
        )
    ).scalars().all()
    return [await build_booking_out(db, b.id) for b in bookings]


@router.get("/bookings/{booking_id}", response_model=BookingOut)
async def get_booking(
    booking_id: str,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    booking = (
        await db.execute(select(Booking).where(Booking.id == booking_id))
    ).scalar_one_or_none()
    if booking is None:
        raise HTTPException(status_code=404, detail="Booking not found")
    if booking.user_id != user.id and user.role == UserRole.passenger:
        raise HTTPException(status_code=403, detail="Not authorized")
    return await build_booking_out(db, booking.id)


@router.post("/bookings/{booking_id}/cancel", response_model=BookingOut)
async def cancel_booking(
    booking_id: str,
    payload: CancelBookingRequest,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    return await cancel_booking_with_refund(
        db, booking_id=booking_id, user_id=user.id, reason=payload.reason
    )


@router.patch("/bookings/{booking_id}/alerts", response_model=BookingOut)
async def update_booking_alerts(
    booking_id: str,
    payload: BookingAlertUpdateRequest,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    booking = (
        await db.execute(select(Booking).where(Booking.id == booking_id))
    ).scalar_one_or_none()
    if booking is None or booking.user_id != user.id:
        raise HTTPException(status_code=404, detail="Booking not found")

    if payload.whatsapp_opt_in is not None:
        booking.whatsapp_opt_in = payload.whatsapp_opt_in
    if payload.whatsapp_phone is not None:
        booking.whatsapp_phone = payload.whatsapp_phone
    if payload.alarm_enabled is not None:
        booking.alarm_enabled = payload.alarm_enabled
        if payload.alarm_enabled:
            booking.dropoff_alarm_triggered_at = None
    if payload.alarm_radius_km is not None:
        booking.alarm_radius_km = payload.alarm_radius_km
    if payload.alarm_area_name is not None:
        booking.alarm_area_name = payload.alarm_area_name
    if payload.alarm_latitude is not None:
        booking.alarm_latitude = payload.alarm_latitude
    if payload.alarm_longitude is not None:
        booking.alarm_longitude = payload.alarm_longitude

    await db.commit()
    return await build_booking_out(db, booking.id)


@router.post("/payments/intents", response_model=PaymentIntentOut, status_code=201)
async def create_payment_intent(
    payload: PaymentIntentRequest,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    payment, challenge = await initiate_payment_intent(
        db, booking_id=payload.booking_id, user_id=user.id, provider=payload.provider
    )
    return PaymentIntentOut(
        id=payment.id,
        booking_id=payment.booking_id,
        provider=payment.provider,
        provider_intent_id=payment.provider_intent_id,
        amount=float(payment.amount),
        currency=payment.currency,
        status=payment.status.value,
        client_challenge_token=challenge,
    )


@router.post("/payments/{payment_id}/confirm", response_model=BookingOut)
async def confirm_payment(
    payment_id: str,
    payload: PaymentConfirmRequest,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    return await confirm_payment_server_side(
        db,
        payment_id=payment_id,
        user_id=user.id,
        verification_token=payload.verification_token,
        signature=payload.signature,
    )


@router.get("/refunds", response_model=list[RefundOut])
async def list_refunds(
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    if user.role == UserRole.admin:
        rows = (
            await db.execute(select(Refund).order_by(Refund.created_at.desc()))
        ).scalars().all()
    else:
        rows = (
            await db.execute(
                select(Refund)
                .join(Booking, Refund.booking_id == Booking.id)
                .where(Booking.user_id == user.id)
                .order_by(Refund.created_at.desc())
            )
        ).scalars().all()
    return [RefundOut.model_validate(r) for r in rows]


@router.post("/tracking/trips/{trip_id}", response_model=GpsTelemetryOut, status_code=201)
async def push_gps_telemetry(
    trip_id: str,
    payload: GpsTelemetryIn,
    user: Annotated[
        User, Depends(require_roles(UserRole.operator, UserRole.driver, UserRole.admin))
    ],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    trip = (await db.execute(select(Trip).where(Trip.id == trip_id))).scalar_one_or_none()
    if trip is None:
        raise HTTPException(status_code=404, detail="Trip not found")
    if user.role == UserRole.driver:
        if user.operator_id != trip.operator_id:
            raise HTTPException(status_code=403, detail="Not authorized for this trip")
    elif user.role == UserRole.operator:
        op = (
            await db.execute(select(Operator).where(Operator.owner_user_id == user.id))
        ).scalar_one_or_none()
        if op is None or op.id != trip.operator_id:
            raise HTTPException(status_code=403, detail="Not authorized for this trip")

    tel = GpsTelemetry(
        trip_id=trip_id,
        latitude=payload.latitude,
        longitude=payload.longitude,
        geo_wkt=f"POINT({payload.longitude} {payload.latitude})",
        speed_kmh=payload.speed_kmh,
        heading=payload.heading,
    )
    db.add(tel)
    await db.commit()
    await db.refresh(tel)

    out = GpsTelemetryOut.model_validate(tel)
    await realtime_hub.publish(
        f"trip:{trip_id}:tracking",
        out.model_dump(mode="json"),
    )
    await evaluate_trip_geofence_alerts(
        db,
        trip_id=trip_id,
        latitude=payload.latitude,
        longitude=payload.longitude,
    )
    return out


@router.get("/tracking/trips/{trip_id}", response_model=GpsTelemetryOut)
async def get_latest_tracking(
    trip_id: str,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    tel = (
        await db.execute(
            select(GpsTelemetry)
            .where(GpsTelemetry.trip_id == trip_id)
            .order_by(GpsTelemetry.recorded_at.desc())
            .limit(1)
        )
    ).scalar_one_or_none()
    if tel is None:
        raise HTTPException(status_code=404, detail="No GPS telemetry recorded yet")
    return GpsTelemetryOut.model_validate(tel)


@router.get("/notifications")
async def list_notifications(
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    rows = (
        await db.execute(
            select(Notification)
            .where(Notification.user_id == user.id)
            .order_by(Notification.created_at.desc())
        )
    ).scalars().all()
    return [
        {
            "id": n.id,
            "title": n.title,
            "body": n.body,
            "status": n.status,
            "created_at": n.created_at,
        }
        for n in rows
    ]


@router.post("/notifications/{notification_id}/read")
async def mark_notification_read(
    notification_id: str,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    n = (
        await db.execute(
            select(Notification).where(
                Notification.id == notification_id, Notification.user_id == user.id
            )
        )
    ).scalar_one_or_none()
    if n is None:
        raise HTTPException(status_code=404, detail="Notification not found")
    n.status = "read"
    await db.commit()
    return {"status": "read"}


@router.post("/reviews", status_code=201)
async def create_review(
    payload: ReviewCreateRequest,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    booking = (
        await db.execute(select(Booking).where(Booking.id == payload.booking_id))
    ).scalar_one_or_none()
    if booking is None or booking.user_id != user.id:
        raise HTTPException(status_code=404, detail="Booking not found")
    trip = (await db.execute(select(Trip).where(Trip.id == booking.trip_id))).scalar_one()
    existing = (
        await db.execute(select(Review).where(Review.booking_id == booking.id))
    ).scalar_one_or_none()
    if existing is not None:
        raise HTTPException(status_code=409, detail="Review already submitted")

    rev = Review(
        trip_id=trip.id,
        booking_id=booking.id,
        operator_id=trip.operator_id,
        user_id=user.id,
        rating=payload.rating,
        comment=payload.comment,
    )
    db.add(rev)
    await db.commit()
    return {"id": rev.id, "rating": rev.rating}


@router.post("/support/tickets", response_model=SupportTicketOut, status_code=201)
async def create_ticket(
    payload: SupportTicketCreateRequest,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    t = SupportTicket(
        user_id=user.id,
        booking_id=payload.booking_id,
        category=payload.category,
        subject=payload.subject,
        description=payload.description,
    )
    db.add(t)
    await db.commit()
    await db.refresh(t)
    return SupportTicketOut.model_validate(t)


@router.get("/support/tickets", response_model=list[SupportTicketOut])
async def list_tickets(
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    stmt = select(SupportTicket).order_by(SupportTicket.created_at.desc())
    if user.role != UserRole.admin:
        stmt = stmt.where(SupportTicket.user_id == user.id)
    rows = (await db.execute(stmt)).scalars().all()
    return [SupportTicketOut.model_validate(r) for r in rows]
