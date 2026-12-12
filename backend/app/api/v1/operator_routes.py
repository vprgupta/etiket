from datetime import datetime, timezone
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import (
    get_current_operator,
    get_current_user,
    get_operator_or_driver_operator,
)
from app.core.security import hash_password
from app.models.entities import (
    Amenity,
    Booking,
    BookingPassenger,
    BookingStatus,
    Operator,
    Route,
    SeatLayout,
    SeatStatus,
    Stop,
    Trip,
    TripSeat,
    User,
    UserRole,
    Vehicle,
    VehicleAmenity,
    VehiclePhoto,
)
from app.schemas.dto import (
    DriverCreateRequest,
    ManifestPassengerOut,
    OperatorDashboardOut,
    OperatorProfileOut,
    OperatorProfileUpdate,
    RouteCreateRequest,
    RouteOut,
    SeatLayoutCreateRequest,
    SeatLayoutOut,
    TripCreateRequest,
    TripSummaryOut,
    UserOut,
    VehicleCreateRequest,
    VehicleOut,
    VehiclePhotoIn,
    VehiclePhotoOut,
)
from app.services.audit_service import record_audit_log
from app.services.trip_service import build_trip_summary, generate_trip_seats

router = APIRouter(prefix="/operator", tags=["operator"])


@router.get("/dashboard", response_model=OperatorDashboardOut)
async def get_dashboard(
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    trips = (
        await db.execute(select(Trip).where(Trip.operator_id == op.id))
    ).scalars().all()
    trip_ids = [t.id for t in trips]

    total_seats = 0
    booked_seats = 0
    if trip_ids:
        seats = (
            await db.execute(
                select(TripSeat).where(TripSeat.trip_id.in_(trip_ids))
            )
        ).scalars().all()
        total_seats = len(seats)
        booked_seats = sum(1 for s in seats if s.status == SeatStatus.booked)

    bookings = []
    if trip_ids:
        bookings = (
            await db.execute(
                select(Booking).where(
                    Booking.trip_id.in_(trip_ids),
                    Booking.status.in_(
                        [BookingStatus.confirmed, BookingStatus.checked_in, BookingStatus.completed]
                    ),
                )
            )
        ).scalars().all()

    rev_total = sum(float(b.total_amount) for b in bookings)
    pending_check_ins = sum(
        1 for b in bookings if b.status == BookingStatus.confirmed
    )
    occupancy = (booked_seats / total_seats * 100.0) if total_seats else 0.0

    return OperatorDashboardOut(
        active_trips_today=len(trips),
        total_bookings_today=len(bookings),
        occupancy_percent=round(occupancy, 1),
        revenue_today=round(rev_total, 2),
        revenue_month=round(rev_total, 2),
        pending_check_ins=pending_check_ins,
        verification_status=op.verification_status.value,
    )


@router.get("/profile", response_model=OperatorProfileOut)
async def get_profile(op: Annotated[Operator, Depends(get_current_operator)]):
    return OperatorProfileOut.model_validate(op)


@router.patch("/profile", response_model=OperatorProfileOut)
async def update_profile(
    payload: OperatorProfileUpdate,
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    if payload.company_name is not None:
        op.company_name = payload.company_name
    if payload.contact_phone is not None:
        op.contact_phone = payload.contact_phone
    if payload.description is not None:
        op.description = payload.description
    await db.commit()
    await db.refresh(op)
    return OperatorProfileOut.model_validate(op)


@router.get("/seat-layouts", response_model=list[SeatLayoutOut])
async def list_seat_layouts(
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    rows = (
        await db.execute(select(SeatLayout).where(SeatLayout.operator_id == op.id))
    ).scalars().all()
    return [SeatLayoutOut.model_validate(r) for r in rows]


@router.post("/seat-layouts", response_model=SeatLayoutOut, status_code=201)
async def create_seat_layout(
    payload: SeatLayoutCreateRequest,
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    layout = SeatLayout(
        operator_id=op.id,
        name=payload.name,
        total_decks=payload.total_decks,
        rows=payload.rows,
        columns=payload.columns,
        layout_json=payload.layout_json,
    )
    db.add(layout)
    await db.commit()
    await db.refresh(layout)
    return SeatLayoutOut.model_validate(layout)


@router.get("/vehicles", response_model=list[VehicleOut])
async def list_vehicles(
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    rows = (
        await db.execute(select(Vehicle).where(Vehicle.operator_id == op.id))
    ).scalars().all()
    return [VehicleOut.model_validate(v) for v in rows]


@router.post("/vehicles", response_model=VehicleOut, status_code=201)
async def create_vehicle(
    payload: VehicleCreateRequest,
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    layout = (
        await db.execute(
            select(SeatLayout).where(
                SeatLayout.id == payload.seat_layout_id,
                SeatLayout.operator_id == op.id,
            )
        )
    ).scalar_one_or_none()
    if layout is None:
        raise HTTPException(status_code=404, detail="Seat layout not found")

    total_seats = sum(
        1
        for cell in layout.layout_json
        if str(cell.get("seat_type", "standard")) not in ("aisle", "empty", "driver")
        and cell.get("seat_code")
    )

    vehicle = Vehicle(
        operator_id=op.id,
        seat_layout_id=layout.id,
        registration_plate=payload.registration_plate.upper(),
        make_model=payload.make_model,
        coach_class=payload.coach_class,
        total_seats=total_seats,
    )
    db.add(vehicle)
    await db.flush()

    if payload.amenity_codes:
        amenities = (
            await db.execute(
                select(Amenity).where(Amenity.code.in_(payload.amenity_codes))
            )
        ).scalars().all()
        for a in amenities:
            db.add(VehicleAmenity(vehicle_id=vehicle.id, amenity_id=a.id))

    await db.commit()
    await db.refresh(vehicle, ["photos"])
    return VehicleOut.model_validate(vehicle)


@router.post("/vehicles/{vehicle_id}/photos", response_model=VehiclePhotoOut, status_code=201)
async def add_vehicle_photo(
    vehicle_id: str,
    payload: VehiclePhotoIn,
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    vehicle = (
        await db.execute(
            select(Vehicle).where(
                Vehicle.id == vehicle_id, Vehicle.operator_id == op.id
            )
        )
    ).scalar_one_or_none()
    if vehicle is None:
        raise HTTPException(status_code=404, detail="Vehicle not found")

    photo = VehiclePhoto(
        vehicle_id=vehicle.id,
        url=payload.url,
        caption=payload.caption,
        category=payload.category,
        sort_order=payload.sort_order,
        is_primary=payload.is_primary,
    )
    db.add(photo)
    await db.commit()
    await db.refresh(photo)
    return VehiclePhotoOut.model_validate(photo)


@router.get("/routes", response_model=list[RouteOut])
async def list_routes(
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    rows = (
        await db.execute(select(Route).where(Route.operator_id == op.id))
    ).scalars().all()
    for r in rows:
        await db.refresh(r, ["stops"])
    return [RouteOut.model_validate(r) for r in rows]


@router.post("/routes", response_model=RouteOut, status_code=201)
async def create_route(
    payload: RouteCreateRequest,
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    route = Route(
        operator_id=op.id,
        name=payload.name,
        origin_city=payload.origin_city,
        destination_city=payload.destination_city,
        distance_km=payload.distance_km,
        estimated_duration_min=payload.estimated_duration_min,
    )
    db.add(route)
    await db.flush()

    for s in payload.stops:
        db.add(
            Stop(
                route_id=route.id,
                name=s.name,
                city=s.city,
                address=s.address,
                sequence_order=s.sequence_order,
                offset_minutes=s.offset_minutes,
                latitude=s.latitude,
                longitude=s.longitude,
                geo_wkt=f"POINT({s.longitude} {s.latitude})",
            )
        )

    await db.commit()
    await db.refresh(route, ["stops"])
    return RouteOut.model_validate(route)


@router.post("/drivers", response_model=UserOut, status_code=201)
async def create_driver(
    payload: DriverCreateRequest,
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    existing = (
        await db.execute(select(User).where(User.email == payload.email.lower()))
    ).scalar_one_or_none()
    if existing is not None:
        raise HTTPException(status_code=409, detail="Email already registered")
    driver = User(
        email=payload.email.lower(),
        phone=payload.phone,
        full_name=payload.full_name,
        password_hash=hash_password(payload.password),
        role=UserRole.driver,
        operator_id=op.id,
        is_active=True,
    )
    db.add(driver)
    await db.commit()
    await db.refresh(driver)
    return UserOut(
        id=driver.id,
        email=driver.email,
        full_name=driver.full_name,
        phone=driver.phone,
        role=driver.role.value,
        is_active=driver.is_active,
        created_at=driver.created_at,
    )


@router.get("/trips", response_model=list[TripSummaryOut])
async def list_operator_trips(
    op: Annotated[Operator, Depends(get_operator_or_driver_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    trips = (
        await db.execute(
            select(Trip)
            .where(Trip.operator_id == op.id)
            .order_by(Trip.departure_time.desc())
        )
    ).scalars().all()
    return [await build_trip_summary(db, t) for t in trips]


@router.post("/trips", response_model=TripSummaryOut, status_code=201)
async def create_trip(
    payload: TripCreateRequest,
    op: Annotated[Operator, Depends(get_current_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    route = (
        await db.execute(
            select(Route).where(Route.id == payload.route_id, Route.operator_id == op.id)
        )
    ).scalar_one_or_none()
    vehicle = (
        await db.execute(
            select(Vehicle).where(
                Vehicle.id == payload.vehicle_id, Vehicle.operator_id == op.id
            )
        )
    ).scalar_one_or_none()
    if route is None or vehicle is None:
        raise HTTPException(status_code=404, detail="Route or vehicle not found")

    layout = (
        await db.execute(
            select(SeatLayout).where(SeatLayout.id == vehicle.seat_layout_id)
        )
    ).scalar_one()

    trip = Trip(
        route_id=route.id,
        vehicle_id=vehicle.id,
        operator_id=op.id,
        departure_time=payload.departure_time,
        arrival_time=payload.arrival_time,
        base_fare=payload.base_fare,
        currency=payload.currency,
    )
    db.add(trip)
    await db.flush()
    await generate_trip_seats(db, trip=trip, layout=layout)
    await db.commit()
    return await build_trip_summary(db, trip)


@router.get("/trips/{trip_id}/manifest", response_model=list[ManifestPassengerOut])
async def get_trip_manifest(
    trip_id: str,
    op: Annotated[Operator, Depends(get_operator_or_driver_operator)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    trip = (
        await db.execute(
            select(Trip).where(Trip.id == trip_id, Trip.operator_id == op.id)
        )
    ).scalar_one_or_none()
    if trip is None:
        raise HTTPException(status_code=404, detail="Trip not found")

    bookings = (
        await db.execute(
            select(Booking).where(
                Booking.trip_id == trip.id,
                Booking.status.in_(
                    [BookingStatus.confirmed, BookingStatus.checked_in]
                ),
            )
        )
    ).scalars().all()

    stops = {
        s.id: s.name
        for s in (
            await db.execute(select(Stop).where(Stop.route_id == trip.route_id))
        ).scalars().all()
    }

    manifest: list[ManifestPassengerOut] = []
    for b in bookings:
        passengers = (
            await db.execute(
                select(BookingPassenger).where(BookingPassenger.booking_id == b.id)
            )
        ).scalars().all()
        for p in passengers:
            manifest.append(
                ManifestPassengerOut(
                    booking_id=b.id,
                    booking_reference=b.booking_reference,
                    seat_code=p.seat_code,
                    passenger_name=p.full_name,
                    booking_status=b.status.value,
                    boarding_stop=stops.get(b.boarding_stop_id, ""),
                    dropoff_stop=stops.get(b.dropoff_stop_id, ""),
                )
            )
    return manifest


@router.post("/bookings/{booking_id}/check-in")
async def check_in_booking(
    booking_id: str,
    op: Annotated[Operator, Depends(get_operator_or_driver_operator)],
    actor: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    booking = (
        await db.execute(select(Booking).where(Booking.id == booking_id))
    ).scalar_one_or_none()
    if booking is None:
        raise HTTPException(status_code=404, detail="Booking not found")
    trip = (
        await db.execute(
            select(Trip).where(Trip.id == booking.trip_id, Trip.operator_id == op.id)
        )
    ).scalar_one_or_none()
    if trip is None:
        raise HTTPException(status_code=403, detail="Not authorized for this booking")
    if booking.status != BookingStatus.confirmed:
        raise HTTPException(status_code=409, detail="Only confirmed bookings can check in")

    booking.status = BookingStatus.checked_in
    await record_audit_log(
        db,
        actor_user_id=actor.id,
        actor_role=actor.role.value,
        action="passenger_checked_in",
        resource_type="booking",
        resource_id=booking.id,
    )
    await db.commit()
    return {"status": "checked_in", "booking_id": booking.id}
