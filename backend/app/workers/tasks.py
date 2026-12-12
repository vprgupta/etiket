import asyncio
from datetime import datetime, timedelta, timezone

from sqlalchemy import select
from app.core.database import get_session_factory
from app.core.redis_client import realtime_hub
from app.integrations.whatsapp_client import WhatsAppClient
from app.models.entities import (
    Booking,
    BookingStatus,
    HoldStatus,
    Notification,
    Payment,
    PaymentStatus,
    SeatHold,
    SeatStatus,
    TripSeat,
)
from app.workers.celery_app import celery_app


async def _expire_holds_async() -> int:
    factory = get_session_factory()
    now = datetime.now(timezone.utc)
    released_events: list[tuple[str, list[str]]] = []

    async with factory() as db:
        holds = (
            await db.execute(
                select(SeatHold)
                .where(SeatHold.status == HoldStatus.active, SeatHold.expires_at <= now)
                .with_for_update()
            )
        ).scalars().all()

        for hold in holds:
            seats = (
                await db.execute(
                    select(TripSeat)
                    .where(
                        TripSeat.trip_id == hold.trip_id,
                        TripSeat.held_by_hold_id == hold.id,
                        TripSeat.status == SeatStatus.held,
                    )
                    .with_for_update()
                )
            ).scalars().all()
            for s in seats:
                s.status = SeatStatus.available
                s.held_by_hold_id = None
                s.hold_expires_at = None
                s.version += 1
            hold.status = HoldStatus.expired
            if seats:
                released_events.append((hold.trip_id, [s.seat_code for s in seats]))

        await db.commit()

    for trip_id, codes in released_events:
        await realtime_hub.clear_hold_hint(trip_id, codes)
        await realtime_hub.publish(
            f"trip:{trip_id}:seats",
            {
                "event": "seat_released",
                "trip_id": trip_id,
                "seat_codes": codes,
                "status": "available",
            },
        )
    return len(released_events)


async def _reconcile_payments_async() -> int:
    factory = get_session_factory()
    cutoff = datetime.now(timezone.utc) - timedelta(minutes=20)
    count = 0
    async with factory() as db:
        stale = (
            await db.execute(
                select(Payment).where(
                    Payment.status == PaymentStatus.initiated,
                    Payment.created_at <= cutoff,
                )
            )
        ).scalars().all()
        for p in stale:
            p.status = PaymentStatus.failed
            booking = (
                await db.execute(select(Booking).where(Booking.id == p.booking_id))
            ).scalar_one_or_none()
            if booking and booking.status == BookingStatus.pending_payment:
                booking.status = BookingStatus.expired
            count += 1
        await db.commit()
    return count


async def _deliver_notification_async(notification_id: str) -> str:
    factory = get_session_factory()
    async with factory() as db:
        notif = (
            await db.execute(
                select(Notification).where(Notification.id == notification_id)
            )
        ).scalar_one_or_none()
        if notif is None:
            return "missing"
        notif.status = "sent"
        await db.commit()
        return "sent"


@celery_app.task(name="app.workers.tasks.expire_stale_holds")
def expire_stale_holds() -> int:
    return asyncio.run(_expire_holds_async())


@celery_app.task(name="app.workers.tasks.reconcile_pending_payments")
def reconcile_pending_payments() -> int:
    return asyncio.run(_reconcile_payments_async())


@celery_app.task(name="app.workers.tasks.send_notification")
def send_notification(notification_id: str) -> str:
    return asyncio.run(_deliver_notification_async(notification_id))


@celery_app.task(name="app.workers.tasks.send_whatsapp_alert")
def send_whatsapp_alert(to_phone: str, body: str) -> str:
    res = asyncio.run(WhatsAppClient.send_message(to_phone=to_phone, body=body))
    return f"{res.provider}:{res.detail}"
