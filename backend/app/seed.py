import asyncio
from datetime import datetime, timedelta, timezone

from sqlalchemy import select
from app.core.database import Base, get_engine, get_session_factory
from app.core.security import hash_password
from app.models.entities import (
    Amenity,
    Operator,
    Route,
    SeatLayout,
    Stop,
    Trip,
    User,
    UserRole,
    Vehicle,
    VehicleAmenity,
    VehiclePhoto,
    VerificationStatus,
)
from app.services.trip_service import generate_trip_seats


def build_executive_layout() -> list[dict]:
    cells: list[dict] = []
    # 8 rows x 5 cols (2 seats | aisle | 2 seats)
    for r in range(8):
        row_num = r + 1
        is_vip = r < 2
        seat_type = "vip" if is_vip else "recliner"
        mult = 1.25 if is_vip else 1.0
        cells.append({"deck": 1, "row": r, "col": 0, "seat_code": f"{row_num}A", "seat_type": seat_type, "price_multiplier": mult})
        cells.append({"deck": 1, "row": r, "col": 1, "seat_code": f"{row_num}B", "seat_type": seat_type, "price_multiplier": mult})
        cells.append({"deck": 1, "row": r, "col": 2, "seat_code": "", "seat_type": "aisle", "price_multiplier": 1.0})
        cells.append({"deck": 1, "row": r, "col": 3, "seat_code": f"{row_num}C", "seat_type": seat_type, "price_multiplier": mult})
        cells.append({"deck": 1, "row": r, "col": 4, "seat_code": f"{row_num}D", "seat_type": seat_type, "price_multiplier": mult})
    return cells


def build_vip_2plus1_layout() -> list[dict]:
    cells: list[dict] = []
    # 7 rows x 4 cols (1 single sofa | aisle | 2 seats)
    for r in range(7):
        row_num = r + 1
        is_front = r < 2
        seat_type = "vip" if is_front else "recliner"
        mult = 1.15 if is_front else 1.0
        cells.append({"deck": 1, "row": r, "col": 0, "seat_code": f"{row_num}A", "seat_type": seat_type, "price_multiplier": mult})
        cells.append({"deck": 1, "row": r, "col": 1, "seat_code": "", "seat_type": "aisle", "price_multiplier": 1.0})
        cells.append({"deck": 1, "row": r, "col": 2, "seat_code": f"{row_num}B", "seat_type": seat_type, "price_multiplier": mult})
        cells.append({"deck": 1, "row": r, "col": 3, "seat_code": f"{row_num}C", "seat_type": seat_type, "price_multiplier": mult})
    return cells


def build_sleeper_layout() -> list[dict]:
    cells: list[dict] = []
    # 6 rows x 4 cols (1 single berth | aisle | 2 berths)
    for r in range(6):
        row_num = r + 1
        cells.append({"deck": 1, "row": r, "col": 0, "seat_code": f"{row_num}A", "seat_type": "sleeper", "price_multiplier": 1.1})
        cells.append({"deck": 1, "row": r, "col": 1, "seat_code": "", "seat_type": "aisle", "price_multiplier": 1.0})
        cells.append({"deck": 1, "row": r, "col": 2, "seat_code": f"{row_num}B", "seat_type": "sleeper", "price_multiplier": 1.0})
        cells.append({"deck": 1, "row": r, "col": 3, "seat_code": f"{row_num}C", "seat_type": "sleeper", "price_multiplier": 1.0})
    return cells


async def seed_database() -> None:
    engine = get_engine()
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    factory = get_session_factory()
    async with factory() as db:
        existing = (
            await db.execute(select(User).where(User.email == "admin@rideseat.app"))
        ).scalar_one_or_none()
        if existing is not None:
            await seed_extra_nepal_fleet()
            return

        admin = User(
            email="admin@rideseat.app",
            full_name="Platform Admin",
            phone="+15550100",
            password_hash=hash_password("AdminPass123!"),
            role=UserRole.admin,
        )
        op_user = User(
            email="operator@rideseat.app",
            full_name="Alpine Coach Lines",
            phone="+15550101",
            password_hash=hash_password("OperatorPass123!"),
            role=UserRole.operator,
        )
        passenger = User(
            email="passenger@rideseat.app",
            full_name="Aarav Sharma",
            phone="+15550102",
            password_hash=hash_password("PassengerPass123!"),
            role=UserRole.passenger,
        )
        db.add_all([admin, op_user, passenger])
        await db.flush()

        op = Operator(
            owner_user_id=op_user.id,
            company_name="Alpine Executive Coaches",
            registration_number="OP-REG-2026-01",
            contact_email="dispatch@alpinecoach.example",
            contact_phone="+15550101",
            description="Premium intercity executive & sleeper motorcoaches.",
            verification_status=VerificationStatus.verified,
            verified_at=datetime.now(timezone.utc),
            rating_avg=0.0,
            total_reviews=0,
        )
        db.add(op)
        await db.flush()

        driver_user = User(
            email="driver@rideseat.app",
            full_name="Summit Coach Driver",
            phone="+15550103",
            password_hash=hash_password("DriverPass123!"),
            role=UserRole.driver,
            operator_id=op.id,
        )
        db.add(driver_user)

        amenities = [
            Amenity(code="wifi", label="Starlink Wi-Fi", icon_name="wifi"),
            Amenity(code="ac", label="Climate Control", icon_name="ac_unit"),
            Amenity(code="usb", label="USB-C Power", icon_name="power"),
            Amenity(code="recliner", label="150° Recliner", icon_name="airline_seat_recline_extra"),
        ]
        db.add_all(amenities)
        await db.flush()

        layout = SeatLayout(
            operator_id=op.id,
            name="Executive 2x2 (32 Seats)",
            total_decks=1,
            rows=8,
            columns=5,
            layout_json=build_executive_layout(),
        )
        db.add(layout)
        await db.flush()

        vehicle = Vehicle(
            operator_id=op.id,
            seat_layout_id=layout.id,
            registration_plate="ALP-9042",
            make_model="Volvo 9800 Executive",
            coach_class="executive",
            total_seats=32,
            verification_status=VerificationStatus.verified,
        )
        db.add(vehicle)
        await db.flush()

        for a in amenities:
            db.add(VehicleAmenity(vehicle_id=vehicle.id, amenity_id=a.id))

        db.add_all(
            [
                VehiclePhoto(
                    vehicle_id=vehicle.id,
                    url="https://images.unsplash.com/photo-1544620347-c4fd4a3d5957?w=1200",
                    caption="Sample Exterior Reference (Not Live Fleet Photo)",
                    category="exterior",
                    sort_order=1,
                    is_primary=True,
                ),
                VehiclePhoto(
                    vehicle_id=vehicle.id,
                    url="https://images.unsplash.com/photo-1570125909232-eb263c188f7e?w=1200",
                    caption="Sample Recliner Cabin Reference (Not Live Fleet Photo)",
                    category="interior",
                    sort_order=2,
                    is_primary=False,
                ),
            ]
        )

        route = Route(
            operator_id=op.id,
            name="Kathmandu - Pokhara Scenic Express",
            origin_city="Kathmandu",
            destination_city="Pokhara",
            distance_km=205.0,
            estimated_duration_min=360,
        )
        db.add(route)
        await db.flush()

        db.add_all(
            [
                Stop(
                    route_id=route.id,
                    name="Kalanki Tourist Bay",
                    city="Kathmandu",
                    address="Ring Road, Kalanki",
                    sequence_order=1,
                    offset_minutes=0,
                    latitude=27.6934,
                    longitude=85.2815,
                    geo_wkt="POINT(85.2815 27.6934)",
                ),
                Stop(
                    route_id=route.id,
                    name="Kurintar Riverside Hub",
                    city="Kurintar",
                    address="Prithvi Highway",
                    sequence_order=2,
                    offset_minutes=170,
                    latitude=27.8617,
                    longitude=84.6322,
                    geo_wkt="POINT(84.6322 27.8617)",
                ),
                Stop(
                    route_id=route.id,
                    name="Lakeside Tourist Park",
                    city="Pokhara",
                    address="Lakeside Rd, Ward 6",
                    sequence_order=3,
                    offset_minutes=360,
                    latitude=28.2096,
                    longitude=83.9595,
                    geo_wkt="POINT(83.9595 28.2096)",
                ),
            ]
        )

        dep = datetime.now(timezone.utc) + timedelta(days=1)
        trip = Trip(
            route_id=route.id,
            vehicle_id=vehicle.id,
            operator_id=op.id,
            departure_time=dep,
            arrival_time=dep + timedelta(hours=6),
            base_fare=1600.00,
            currency="NPR",
        )
        db.add(trip)
        await db.flush()
        await generate_trip_seats(db, trip=trip, layout=layout)
        await db.commit()

    await seed_extra_nepal_fleet()


async def seed_extra_nepal_fleet() -> None:
    """Idempotently seed additional Nepal operators, routes, and multi-day trips."""
    factory = get_session_factory()
    async with factory() as db:
        has_greenline = (
            await db.execute(
                select(Operator).where(Operator.company_name == "Greenline Tourist Express")
            )
        ).scalar_one_or_none()
        if has_greenline is not None:
            return

        # Fetch existing amenities and Alpine operator
        all_amenities = (await db.execute(select(Amenity))).scalars().all()
        alpine_op = (
            await db.execute(
                select(Operator).where(Operator.company_name == "Alpine Executive Coaches")
            )
        ).scalar_one_or_none()

        if alpine_op is not None and alpine_op.rating_avg == 0.0:
            alpine_op.rating_avg = 4.9
            alpine_op.total_reviews = 412

        # Extra operator owner users
        op_specs = [
            ("greenline@rideseat.app", "Greenline Tourist Express", "OP-REG-2026-02", "+9779801000201", 4.8, 328, "VIP Sofa", "Yutong ZK6128 VIP 2+1", "GL-4021", build_vip_2plus1_layout(), "VIP 2+1 (21 Seats)", 7, 4),
            ("himalayan@rideseat.app", "Himalayan Swift Deluxe", "OP-REG-2026-03", "+9779801000202", 4.6, 195, "Deluxe A/C", "Scania Touring HD", "HM-7710", build_executive_layout(), "Deluxe 2+2 (32 Seats)", 8, 5),
            ("rainbow@rideseat.app", "Rainbow Night Sleeper", "OP-REG-2026-04", "+9779801000203", 4.7, 264, "Sleeper", "Golden Dragon Sleeper", "RB-8890", build_sleeper_layout(), "Night Sleeper 2+1 (18 Berths)", 6, 4),
        ]

        created_fleet: list[tuple[Operator, Vehicle, SeatLayout]] = []
        for email, company, reg, phone, rating, reviews, coach_cls, model, plate, cells, layout_name, rows, cols in op_specs:
            user = User(
                email=email,
                full_name=company,
                phone=phone,
                password_hash=hash_password("OperatorPass123!"),
                role=UserRole.operator,
            )
            db.add(user)
            await db.flush()

            op = Operator(
                owner_user_id=user.id,
                company_name=company,
                registration_number=reg,
                contact_email=email,
                contact_phone=phone,
                description=f"{company} — Verified Nepal intercity tourist coach.",
                verification_status=VerificationStatus.verified,
                verified_at=datetime.now(timezone.utc),
                rating_avg=rating,
                total_reviews=reviews,
            )
            db.add(op)
            await db.flush()

            layout = SeatLayout(
                operator_id=op.id,
                name=layout_name,
                total_decks=1,
                rows=rows,
                columns=cols,
                layout_json=cells,
            )
            db.add(layout)
            await db.flush()

            vehicle = Vehicle(
                operator_id=op.id,
                seat_layout_id=layout.id,
                registration_plate=plate,
                make_model=model,
                coach_class=coach_cls,
                total_seats=sum(1 for c in cells if c["seat_type"] != "aisle"),
                verification_status=VerificationStatus.verified,
            )
            db.add(vehicle)
            await db.flush()

            for a in all_amenities:
                db.add(VehicleAmenity(vehicle_id=vehicle.id, amenity_id=a.id))

            created_fleet.append((op, vehicle, layout))

        # Routes across Nepal
        now_day = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
        route_specs = [
            ("Kathmandu - Pokhara Tourist Express", "Kathmandu", "Pokhara", 205.0, 390, "Kalanki Chowk", "Pokhara Tourist Park", 27.6934, 85.2815, 28.2096, 83.9595),
            ("Pokhara - Kathmandu Return Express", "Pokhara", "Kathmandu", 205.0, 390, "Pokhara Tourist Park", "Kalanki Chowk", 28.2096, 83.9595, 27.6934, 85.2815),
            ("Kathmandu - Chitwan Safari Coach", "Kathmandu", "Chitwan", 165.0, 300, "Kalanki Chowk", "Sauraha Bus Park", 27.6934, 85.2815, 27.5833, 84.4950),
            ("Kathmandu - Lumbini Heritage Coach", "Kathmandu", "Lumbini", 280.0, 480, "Gongabu New Buspark", "Maya Devi Gate", 27.7356, 85.3080, 27.4698, 83.2757),
        ]

        routes_by_key: dict[tuple[str, str], Route] = {}
        for idx, (r_name, orig, dest, dist, dur, b_stop, d_stop, b_lat, b_lng, d_lat, d_lng) in enumerate(route_specs):
            owner_op = created_fleet[idx % len(created_fleet)][0]
            r = Route(
                operator_id=owner_op.id,
                name=r_name,
                origin_city=orig,
                destination_city=dest,
                distance_km=dist,
                estimated_duration_min=dur,
            )
            db.add(r)
            await db.flush()
            db.add_all([
                Stop(route_id=r.id, name=b_stop, city=orig, address=orig, sequence_order=1, offset_minutes=0, latitude=b_lat, longitude=b_lng, geo_wkt=f"POINT({b_lng} {b_lat})"),
                Stop(route_id=r.id, name=d_stop, city=dest, address=dest, sequence_order=2, offset_minutes=dur, latitude=d_lat, longitude=d_lng, geo_wkt=f"POINT({d_lng} {d_lat})"),
            ])
            routes_by_key[(orig, dest)] = r

        # Schedule departures across Today (day 0) through +3 days
        fares = [1450.0, 1150.0, 1850.0]
        hours = [7, 8, 19]
        for day_offset in range(0, 4):
            for idx, (op, vehicle, layout) in enumerate(created_fleet):
                # Kathmandu -> Pokhara
                ktm_pkr = routes_by_key[("Kathmandu", "Pokhara")]
                dep = now_day + timedelta(days=day_offset, hours=hours[idx], minutes=15 * idx)
                t1 = Trip(
                    route_id=ktm_pkr.id,
                    vehicle_id=vehicle.id,
                    operator_id=op.id,
                    departure_time=dep,
                    arrival_time=dep + timedelta(minutes=390),
                    base_fare=fares[idx],
                    currency="NPR",
                )
                db.add(t1)
                await db.flush()
                await generate_trip_seats(db, trip=t1, layout=layout)

                # Additional Nepal routes on days 1 & 2
                if day_offset in (1, 2):
                    extra_key = [("Pokhara", "Kathmandu"), ("Kathmandu", "Chitwan"), ("Kathmandu", "Lumbini")][idx]
                    r_extra = routes_by_key[extra_key]
                    dep2 = now_day + timedelta(days=day_offset, hours=9 + idx, minutes=30)
                    t2 = Trip(
                        route_id=r_extra.id,
                        vehicle_id=vehicle.id,
                        operator_id=op.id,
                        departure_time=dep2,
                        arrival_time=dep2 + timedelta(minutes=r_extra.estimated_duration_min),
                        base_fare=fares[idx] + (250.0 if extra_key[1] == "Lumbini" else 0.0),
                        currency="NPR",
                    )
                    db.add(t2)
                    await db.flush()
                    await generate_trip_seats(db, trip=t2, layout=layout)

        await db.commit()


if __name__ == "__main__":
    asyncio.run(seed_database())
    print("RideSeat demo data seeded.")
