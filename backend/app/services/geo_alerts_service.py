import math
from datetime import datetime, timezone

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.redis_client import realtime_hub
from app.integrations.whatsapp_client import WhatsAppClient
from app.models.entities import (
    Booking,
    BookingStatus,
    Notification,
    Stop,
    User,
)


def haversine_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Great-circle distance in kilometers between two WGS84 coordinates."""
    r = 6371.0
    phi1, phi2 = math.radians(lat1), math.radians(lat2)
    d_phi = math.radians(lat2 - lat1)
    d_lambda = math.radians(lon2 - lon1)
    a = (
        math.sin(d_phi / 2) ** 2
        + math.cos(phi1) * math.cos(phi2) * math.sin(d_lambda / 2) ** 2
    )
    return 2 * r * math.atan2(math.sqrt(a), math.sqrt(1 - a))


async def evaluate_trip_geofence_alerts(
    db: AsyncSession,
    *,
    trip_id: str,
    latitude: float,
    longitude: float,
) -> dict:
    """Evaluate approaching-pickup WhatsApp alerts & selected-area arrival alarms."""
    settings = get_settings()
    now = datetime.now(timezone.utc)

    bookings = (
        await db.execute(
            select(Booking).where(
                Booking.trip_id == trip_id,
                Booking.status.in_([BookingStatus.confirmed, BookingStatus.checked_in]),
            )
        )
    ).scalars().all()

    whatsapp_triggered: list[str] = []
    alarms_triggered: list[dict] = []

    for b in bookings:
        boarding_stop = (
            await db.execute(select(Stop).where(Stop.id == b.boarding_stop_id))
        ).scalar_one_or_none()
        dropoff_stop = (
            await db.execute(select(Stop).where(Stop.id == b.dropoff_stop_id))
        ).scalar_one_or_none()

        # 1. Approaching pickup point -> WhatsApp message
        if (
            b.whatsapp_opt_in
            and b.pickup_whatsapp_sent_at is None
            and boarding_stop is not None
        ):
            dist_pickup = haversine_km(
                latitude, longitude, boarding_stop.latitude, boarding_stop.longitude
            )
            if dist_pickup <= settings.PICKUP_WHATSAPP_RADIUS_KM:
                user = (
                    await db.execute(select(User).where(User.id == b.user_id))
                ).scalar_one()
                phone = b.whatsapp_phone or user.phone
                msg = (
                    f"RideSeat Update: Your bus for booking {b.booking_reference} "
                    f"is approaching your pickup stop '{boarding_stop.name}' "
                    f"({dist_pickup:.1f} km away). Please be ready to board."
                )
                dispatch_status = "queued"
                if phone:
                    res = await WhatsAppClient.send_message(to_phone=phone, body=msg)
                    dispatch_status = "sent" if res.delivered else "recorded_local"

                b.pickup_whatsapp_sent_at = now
                db.add(
                    Notification(
                        user_id=b.user_id,
                        title="Bus Approaching Pickup Stop",
                        body=msg,
                        channel="whatsapp",
                        status=dispatch_status,
                        metadata_json={
                            "booking_id": b.id,
                            "phone": phone,
                            "distance_km": round(dist_pickup, 2),
                        },
                    )
                )
                whatsapp_triggered.append(b.id)
                await realtime_hub.publish(
                    f"trip:{trip_id}:tracking",
                    {
                        "event": "pickup_approaching",
                        "trip_id": trip_id,
                        "booking_id": b.id,
                        "user_id": b.user_id,
                        "stop_name": boarding_stop.name,
                        "distance_km": round(dist_pickup, 2),
                        "whatsapp_status": dispatch_status,
                    },
                )

        # 2. Reaching selected route area / drop-off zone -> Passenger Alarm
        target_lat = b.alarm_latitude if b.alarm_latitude is not None else (
            dropoff_stop.latitude if dropoff_stop is not None else None
        )
        target_lng = b.alarm_longitude if b.alarm_longitude is not None else (
            dropoff_stop.longitude if dropoff_stop is not None else None
        )
        area_name = b.alarm_area_name or (
            dropoff_stop.name if dropoff_stop is not None else "Selected Area"
        )

        if (
            b.alarm_enabled
            and b.dropoff_alarm_triggered_at is None
            and target_lat is not None
            and target_lng is not None
        ):
            dist_area = haversine_km(latitude, longitude, target_lat, target_lng)
            if dist_area <= b.alarm_radius_km:
                b.dropoff_alarm_triggered_at = now
                alarm_msg = (
                    f"Wake-up Alarm: Your bus has reached '{area_name}' "
                    f"({dist_area:.1f} km from your selected stop)."
                )
                db.add(
                    Notification(
                        user_id=b.user_id,
                        title="Arrival Zone Alarm",
                        body=alarm_msg,
                        channel="alarm",
                        status="triggered",
                        metadata_json={
                            "booking_id": b.id,
                            "area_name": area_name,
                            "distance_km": round(dist_area, 2),
                        },
                    )
                )
                alarm_payload = {
                    "event": "area_alarm",
                    "trip_id": trip_id,
                    "booking_id": b.id,
                    "user_id": b.user_id,
                    "area_name": area_name,
                    "distance_km": round(dist_area, 2),
                    "message": alarm_msg,
                }
                alarms_triggered.append(alarm_payload)
                await realtime_hub.publish(f"trip:{trip_id}:tracking", alarm_payload)

    await db.commit()
    return {
        "whatsapp_triggered_bookings": whatsapp_triggered,
        "alarms_triggered": alarms_triggered,
    }
