from datetime import datetime, timezone
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.models.entities import (
    Review,
    Route,
    SeatLayout,
    SeatStatus,
    Trip,
    TripSeat,
    User,
    Vehicle,
)
from app.schemas.dto import (
    ReviewOut,
    TripDetailOut,
    TripSeatMapOut,
    TripSeatOut,
    TripSummaryOut,
)
from app.services.trip_service import build_trip_detail, build_trip_summary

router = APIRouter(tags=["trips", "routes"])


@router.get("/routes/cities", response_model=list[str])
async def list_supported_cities(db: Annotated[AsyncSession, Depends(get_db)]):
    routes = (await db.execute(select(Route).where(Route.is_active.is_(True)))).scalars().all()
    cities = sorted({c for r in routes for c in (r.origin_city, r.destination_city)})
    return cities


@router.get("/trips/search", response_model=list[TripSummaryOut])
async def search_trips(
    db: Annotated[AsyncSession, Depends(get_db)],
    origin: str | None = Query(default=None),
    destination: str | None = Query(default=None),
    date: str | None = Query(default=None),
    coach_class: str | None = Query(default=None),
):
    stmt = (
        select(Trip)
        .join(Route, Trip.route_id == Route.id)
        .join(Vehicle, Trip.vehicle_id == Vehicle.id)
    )
    if origin:
        stmt = stmt.where(Route.origin_city.ilike(f"%{origin}%"))
    if destination:
        stmt = stmt.where(Route.destination_city.ilike(f"%{destination}%"))
    if coach_class:
        stmt = stmt.where(Vehicle.coach_class.ilike(coach_class))

    trips = (await db.execute(stmt.order_by(Trip.departure_time))).scalars().all()
    if date:
        trips = [
            t for t in trips if t.departure_time.date().isoformat() == date
        ]
    return [await build_trip_summary(db, t) for t in trips]


@router.get("/trips/{trip_id}", response_model=TripDetailOut)
async def get_trip_detail(
    trip_id: str,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    trip = (await db.execute(select(Trip).where(Trip.id == trip_id))).scalar_one_or_none()
    if trip is None:
        raise HTTPException(status_code=404, detail="Trip not found")
    return await build_trip_detail(db, trip)


@router.get("/trips/{trip_id}/seats", response_model=TripSeatMapOut)
async def get_trip_seats(
    trip_id: str,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    trip = (await db.execute(select(Trip).where(Trip.id == trip_id))).scalar_one_or_none()
    if trip is None:
        raise HTTPException(status_code=404, detail="Trip not found")
    vehicle = (
        await db.execute(select(Vehicle).where(Vehicle.id == trip.vehicle_id))
    ).scalar_one()
    layout = (
        await db.execute(
            select(SeatLayout).where(SeatLayout.id == vehicle.seat_layout_id)
        )
    ).scalar_one()

    seats = (
        await db.execute(
            select(TripSeat)
            .where(TripSeat.trip_id == trip.id)
            .order_by(TripSeat.deck, TripSeat.row_idx, TripSeat.col_idx)
        )
    ).scalars().all()

    now = datetime.now(timezone.utc)
    seat_outs: list[TripSeatOut] = []
    for s in seats:
        effective_status = s.status
        exp = s.hold_expires_at
        if effective_status == SeatStatus.held and exp is not None:
            exp_utc = exp if exp.tzinfo else exp.replace(tzinfo=timezone.utc)
            if exp_utc <= now:
                effective_status = SeatStatus.available
                exp = None
        seat_outs.append(
            TripSeatOut(
                id=s.id,
                seat_code=s.seat_code,
                deck=s.deck,
                row_idx=s.row_idx,
                col_idx=s.col_idx,
                seat_type=s.seat_type,
                fare=float(s.fare),
                status=effective_status.value,
                hold_expires_at=exp,
                is_held_by_current_user=False,
            )
        )

    return TripSeatMapOut(
        trip_id=trip.id,
        total_decks=layout.total_decks,
        rows=layout.rows,
        columns=layout.columns,
        currency=trip.currency,
        seats=seat_outs,
    )


@router.get("/trips/{trip_id}/reviews", response_model=list[ReviewOut])
async def get_trip_reviews(
    trip_id: str,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    rows = (
        await db.execute(
            select(Review, User)
            .join(User, Review.user_id == User.id)
            .where(Review.trip_id == trip_id)
            .order_by(Review.created_at.desc())
        )
    ).all()
    return [
        ReviewOut(
            id=r.id,
            author_name=u.full_name,
            rating=r.rating,
            comment=r.comment,
            created_at=r.created_at,
        )
        for r, u in rows
    ]
