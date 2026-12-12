from datetime import datetime, timezone
from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.entities import (
    Operator,
    Review,
    Route,
    SeatLayout,
    SeatStatus,
    Stop,
    Trip,
    TripSeat,
    Vehicle,
    VerificationStatus,
)
from app.schemas.dto import (
    AmenityOut,
    StopOut,
    TripDetailOut,
    TripSummaryOut,
    VehiclePhotoOut,
)


async def build_trip_summary(db: AsyncSession, trip: Trip) -> TripSummaryOut:
    op = (await db.execute(select(Operator).where(Operator.id == trip.operator_id))).scalar_one()
    vehicle = (await db.execute(select(Vehicle).where(Vehicle.id == trip.vehicle_id))).scalar_one()
    route = (await db.execute(select(Route).where(Route.id == trip.route_id))).scalar_one()
    stops = (
        await db.execute(
            select(Stop)
            .where(Stop.route_id == trip.route_id)
            .order_by(Stop.sequence_order)
        )
    ).scalars().all()

    rev_row = (
        await db.execute(
            select(func.count(Review.id), func.avg(Review.rating)).where(
                Review.operator_id == op.id
            )
        )
    ).one()
    reviews_count = int(rev_row[0] or 0)
    operator_rating = round(float(rev_row[1]), 1) if reviews_count > 0 and rev_row[1] is not None else None

    now = datetime.now(timezone.utc)
    seats = (
        await db.execute(select(TripSeat).where(TripSeat.trip_id == trip.id))
    ).scalars().all()
    bookable = [s for s in seats if s.seat_type not in ("aisle", "empty", "driver")]
    available_count = 0
    for s in bookable:
        if s.status == SeatStatus.available:
            available_count += 1
        elif s.status == SeatStatus.held and s.hold_expires_at is not None:
            exp = (
                s.hold_expires_at
                if s.hold_expires_at.tzinfo
                else s.hold_expires_at.replace(tzinfo=timezone.utc)
            )
            if exp <= now:
                available_count += 1

    photos = [VehiclePhotoOut.model_validate(p) for p in vehicle.photos]
    primary_url = next((p.url for p in photos if p.is_primary), None)
    if primary_url is None and photos:
        primary_url = photos[0].url

    has_sample_photos = any(
        "unsplash.com" in p.url.lower()
        or "sample" in (p.caption or "").lower()
        for p in photos
    )
    photos_verified = (
        bool(photos)
        and vehicle.verification_status == VerificationStatus.verified
        and not has_sample_photos
    )

    boarding_point = f"{stops[0].name}, {stops[0].city}" if stops else route.origin_city
    dropoff_point = f"{stops[-1].name}, {stops[-1].city}" if stops else route.destination_city
    dur = max(1, int((trip.arrival_time - trip.departure_time).total_seconds() // 60))

    return TripSummaryOut(
        id=trip.id,
        operator_id=op.id,
        operator_name=op.company_name,
        operator_rating=operator_rating,
        reviews_count=reviews_count,
        operator_verified=op.verification_status == VerificationStatus.verified,
        photos_verified=photos_verified,
        has_sample_photos=has_sample_photos,
        vehicle_id=vehicle.id,
        vehicle_model=vehicle.make_model,
        coach_class=vehicle.coach_class,
        primary_photo_url=primary_url,
        photos=photos,
        amenities=[AmenityOut.model_validate(a) for a in vehicle.amenities],
        route_name=route.name,
        origin_city=route.origin_city,
        destination_city=route.destination_city,
        boarding_point=boarding_point,
        dropoff_point=dropoff_point,
        cancellation_policy="90% refund up to 4 hrs before departure",
        departure_time=trip.departure_time,
        arrival_time=trip.arrival_time,
        duration_minutes=dur,
        base_fare=float(trip.base_fare),
        currency=trip.currency,
        available_seats_count=available_count,
        total_seats_count=len(bookable),
        status=trip.status.value,
    )


async def build_trip_detail(db: AsyncSession, trip: Trip) -> TripDetailOut:
    summary = await build_trip_summary(db, trip)
    stops = (
        await db.execute(
            select(Stop)
            .where(Stop.route_id == trip.route_id)
            .order_by(Stop.sequence_order)
        )
    ).scalars().all()
    return TripDetailOut(
        **summary.model_dump(),
        stops=[StopOut.model_validate(s) for s in stops],
    )


async def generate_trip_seats(
    db: AsyncSession, *, trip: Trip, layout: SeatLayout
) -> list[TripSeat]:
    created: list[TripSeat] = []
    base = Decimal(str(trip.base_fare))
    for cell in layout.layout_json:
        seat_type = str(cell.get("seat_type", "standard"))
        seat_code = str(cell.get("seat_code", ""))
        if seat_type in ("aisle", "empty", "driver") or not seat_code:
            continue
        mult = Decimal(str(cell.get("price_multiplier", 1.0)))
        fare = (base * mult).quantize(Decimal("0.01"))
        ts = TripSeat(
            trip_id=trip.id,
            seat_code=seat_code.upper(),
            deck=int(cell.get("deck", 1)),
            row_idx=int(cell.get("row", 0)),
            col_idx=int(cell.get("col", 0)),
            seat_type=seat_type,
            fare=float(fare),
            status=SeatStatus.available,
        )
        db.add(ts)
        created.append(ts)
    return created
