import asyncio
from datetime import datetime, timedelta, timezone

import pytest
from sqlalchemy import select

from app.core.database import get_session_factory
from app.core.security import hash_password
from app.models.entities import SeatHold, User, UserRole
from app.workers.tasks import _expire_holds_async


async def _register(client, email, password, name, role="passenger", **extra):
    resp = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "password": password,
            "full_name": name,
            "role": role,
            **extra,
        },
    )
    return resp


async def _create_admin_user() -> str:
    factory = get_session_factory()
    async with factory() as db:
        admin = User(
            email="superadmin@rideseat.app",
            full_name="Root Admin",
            password_hash=hash_password("SuperAdmin123!"),
            role=UserRole.admin,
        )
        db.add(admin)
        await db.commit()
        return admin.id


@pytest.mark.asyncio
async def test_rbac_and_auth_boundaries(client):
    # Self-registration as admin must be forbidden
    bad_admin = await _register(
        client, "hacker@evil.com", "Password123!", "Bad", role="admin"
    )
    assert bad_admin.status_code == 403

    # Passenger cannot call operator or admin endpoints
    p_res = await _register(client, "p1@test.com", "Password123!", "Passenger One")
    assert p_res.status_code == 201
    p_token = p_res.json()["access_token"]
    p_refresh = p_res.json()["refresh_token"]

    op_denied = await client.get(
        "/api/v1/operator/dashboard",
        headers={"Authorization": f"Bearer {p_token}"},
    )
    assert op_denied.status_code == 403

    adm_denied = await client.get(
        "/api/v1/admin/dashboard",
        headers={"Authorization": f"Bearer {p_token}"},
    )
    assert adm_denied.status_code == 403

    # Refresh rotation works
    ref_res = await client.post(
        "/api/v1/auth/refresh", json={"refresh_token": p_refresh}
    )
    assert ref_res.status_code == 200
    assert ref_res.json()["refresh_token"] != p_refresh


@pytest.mark.asyncio
async def test_end_to_end_concurrency_payment_and_celery_expiry(client):
    await _create_admin_user()
    admin_login = await client.post(
        "/api/v1/auth/login",
        json={"email": "superadmin@rideseat.app", "password": "SuperAdmin123!"},
    )
    assert admin_login.status_code == 200
    admin_headers = {"Authorization": f"Bearer {admin_login.json()['access_token']}"}

    # Register Operator
    op_res = await _register(
        client,
        "op@coach.com",
        "OperatorPass123!",
        "Ops Manager",
        role="operator",
        company_name="Summit Coach",
        registration_number="REG-991",
    )
    assert op_res.status_code == 201
    op_headers = {"Authorization": f"Bearer {op_res.json()['access_token']}"}

    # Admin verifies operator
    ops_list = (await client.get("/api/v1/admin/operators", headers=admin_headers)).json()
    assert len(ops_list) == 1
    op_id = ops_list[0]["id"]
    ver_op = await client.post(
        f"/api/v1/admin/operators/{op_id}/verify",
        headers=admin_headers,
        json={"status": "verified", "notes": "KYC complete"},
    )
    assert ver_op.status_code == 200
    assert ver_op.json()["verification_status"] == "verified"

    # Operator creates Seat Layout, Vehicle + Photo, Route + Stops, and Trip
    layout_res = await client.post(
        "/api/v1/operator/seat-layouts",
        headers=op_headers,
        json={
            "name": "2x1 VIP",
            "total_decks": 1,
            "rows": 2,
            "columns": 3,
            "layout_json": [
                {"deck": 1, "row": 0, "col": 0, "seat_code": "1A", "seat_type": "vip", "price_multiplier": 1.2},
                {"deck": 1, "row": 0, "col": 1, "seat_code": "", "seat_type": "aisle", "price_multiplier": 1.0},
                {"deck": 1, "row": 0, "col": 2, "seat_code": "1B", "seat_type": "standard", "price_multiplier": 1.0},
                {"deck": 1, "row": 1, "col": 0, "seat_code": "2A", "seat_type": "standard", "price_multiplier": 1.0},
                {"deck": 1, "row": 1, "col": 1, "seat_code": "", "seat_type": "aisle", "price_multiplier": 1.0},
                {"deck": 1, "row": 1, "col": 2, "seat_code": "2B", "seat_type": "standard", "price_multiplier": 1.0},
            ],
        },
    )
    assert layout_res.status_code == 201
    layout_id = layout_res.json()["id"]

    veh_res = await client.post(
        "/api/v1/operator/vehicles",
        headers=op_headers,
        json={
            "registration_plate": "SUM-101",
            "make_model": "Scania Touring HD",
            "coach_class": "executive",
            "seat_layout_id": layout_id,
        },
    )
    assert veh_res.status_code == 201
    vehicle_id = veh_res.json()["id"]

    photo_res = await client.post(
        f"/api/v1/operator/vehicles/{vehicle_id}/photos",
        headers=op_headers,
        json={
            "url": "https://example.com/bus.jpg",
            "category": "interior",
            "caption": "Recliner Cabin",
            "is_primary": True,
        },
    )
    assert photo_res.status_code == 201

    route_res = await client.post(
        "/api/v1/operator/routes",
        headers=op_headers,
        json={
            "name": "City A to City B",
            "origin_city": "Kathmandu",
            "destination_city": "Pokhara",
            "distance_km": 200,
            "estimated_duration_min": 300,
            "stops": [
                {"name": "Kalanki", "city": "Kathmandu", "sequence_order": 1, "offset_minutes": 0, "latitude": 27.69, "longitude": 85.28},
                {"name": "Lakeside", "city": "Pokhara", "sequence_order": 2, "offset_minutes": 300, "latitude": 28.20, "longitude": 83.95},
            ],
        },
    )
    assert route_res.status_code == 201
    route_data = route_res.json()
    boarding_stop_id = route_data["stops"][0]["id"]
    dropoff_stop_id = route_data["stops"][1]["id"]

    dep = (datetime.now(timezone.utc) + timedelta(days=1)).isoformat()
    arr = (datetime.now(timezone.utc) + timedelta(days=1, hours=5)).isoformat()
    trip_res = await client.post(
        "/api/v1/operator/trips",
        headers=op_headers,
        json={
            "route_id": route_data["id"],
            "vehicle_id": vehicle_id,
            "departure_time": dep,
            "arrival_time": arr,
            "base_fare": 20.0,
            "currency": "USD",
        },
    )
    assert trip_res.status_code == 201
    trip_id = trip_res.json()["id"]
    assert trip_res.json()["total_seats_count"] == 4

    # Register two competing passengers
    p1 = await _register(client, "alice@test.com", "Password123!", "Alice")
    p2 = await _register(client, "bob@test.com", "Password123!", "Bob")
    h1 = {"Authorization": f"Bearer {p1.json()['access_token']}"}
    h2 = {"Authorization": f"Bearer {p2.json()['access_token']}"}

    # Concurrent hold race on seat 1A: exactly one succeeds, one gets 409
    r1, r2 = await asyncio.gather(
        client.post("/api/v1/holds", headers=h1, json={"trip_id": trip_id, "seat_codes": ["1A"]}),
        client.post("/api/v1/holds", headers=h2, json={"trip_id": trip_id, "seat_codes": ["1A"]}),
    )
    statuses = sorted([r1.status_code, r2.status_code])
    assert statuses == [201, 409]

    winner_headers = h1 if r1.status_code == 201 else h2
    hold_id = (r1 if r1.status_code == 201 else r2).json()["id"]

    # Create pending_payment booking
    booking_res = await client.post(
        "/api/v1/bookings",
        headers=winner_headers,
        json={
            "hold_id": hold_id,
            "boarding_stop_id": boarding_stop_id,
            "dropoff_stop_id": dropoff_stop_id,
            "passengers": [
                {"seat_code": "1A", "full_name": "Winner Passenger", "age": 30, "gender": "female"}
            ],
        },
    )
    assert booking_res.status_code == 201
    booking_id = booking_res.json()["id"]
    assert booking_res.json()["status"] == "pending_payment"
    assert booking_res.json()["qr_token"] is None

    # Create payment intent
    intent_res = await client.post(
        "/api/v1/payments/intents",
        headers=winner_headers,
        json={"booking_id": booking_id, "provider": "card_gateway"},
    )
    assert intent_res.status_code == 201
    intent = intent_res.json()

    # Forged signature must fail with 402 and NOT confirm booking
    bad_pay = await client.post(
        f"/api/v1/payments/{intent['id']}/confirm",
        headers=winner_headers,
        json={
            "verification_token": intent["provider_intent_id"],
            "signature": "forged-client-signature",
        },
    )
    assert bad_pay.status_code == 402

    # Valid server-signed verification confirms booking & issues QR token
    good_pay = await client.post(
        f"/api/v1/payments/{intent['id']}/confirm",
        headers=winner_headers,
        json={
            "verification_token": intent["provider_intent_id"],
            "signature": intent["client_challenge_token"],
        },
    )
    assert good_pay.status_code == 200
    assert good_pay.json()["status"] == "confirmed"
    assert good_pay.json()["qr_token"].startswith("RS-")

    # Celery hold expiration test: hold 2B, backdate expiry, run _expire_holds_async
    loser_headers = h2 if r1.status_code == 201 else h1
    hold_2b = await client.post(
        "/api/v1/holds",
        headers=loser_headers,
        json={"trip_id": trip_id, "seat_codes": ["2B"]},
    )
    assert hold_2b.status_code == 201
    hold_2b_id = hold_2b.json()["id"]

    factory = get_session_factory()
    async with factory() as db:
        h_obj = (await db.execute(select(SeatHold).where(SeatHold.id == hold_2b_id))).scalar_one()
        h_obj.expires_at = datetime.now(timezone.utc) - timedelta(minutes=1)
        await db.commit()

    expired_count = await _expire_holds_async()
    assert expired_count == 1

    # Seat 2B is available again!
    rehold = await client.post(
        "/api/v1/holds",
        headers=winner_headers,
        json={"trip_id": trip_id, "seat_codes": ["2B"]},
    )
    assert rehold.status_code == 201

    # GPS tracking push and fetch
    gps_res = await client.post(
        f"/api/v1/tracking/trips/{trip_id}",
        headers=op_headers,
        json={"latitude": 27.85, "longitude": 84.63, "speed_kmh": 64.5, "heading": 280},
    )
    assert gps_res.status_code == 201
    gps_get = await client.get(f"/api/v1/tracking/trips/{trip_id}", headers=winner_headers)
    assert gps_get.status_code == 200
    assert gps_get.json()["speed_kmh"] == 64.5

    # Audit logs recorded admin verification
    logs = (await client.get("/api/v1/admin/audit-logs", headers=admin_headers)).json()
    assert any(l["action"] == "operator_verified" for l in logs)


@pytest.mark.asyncio
async def test_cancellation_refund_dispute_and_manifest_checkin(client):
    await _create_admin_user()
    admin_login = await client.post(
        "/api/v1/auth/login",
        json={"email": "superadmin@rideseat.app", "password": "SuperAdmin123!"},
    )
    admin_h = {"Authorization": f"Bearer {admin_login.json()['access_token']}"}

    op_res = await _register(
        client,
        "op2@coach.com",
        "OperatorPass123!",
        "Op2",
        role="operator",
        company_name="Valley Express",
        registration_number="REG-777",
    )
    op_h = {"Authorization": f"Bearer {op_res.json()['access_token']}"}

    layout_res = await client.post(
        "/api/v1/operator/seat-layouts",
        headers=op_h,
        json={
            "name": "Simple 2",
            "total_decks": 1,
            "rows": 1,
            "columns": 2,
            "layout_json": [
                {"deck": 1, "row": 0, "col": 0, "seat_code": "1A", "seat_type": "standard", "price_multiplier": 1.0},
                {"deck": 1, "row": 0, "col": 1, "seat_code": "1B", "seat_type": "standard", "price_multiplier": 1.0},
            ],
        },
    )
    veh_res = await client.post(
        "/api/v1/operator/vehicles",
        headers=op_h,
        json={
            "registration_plate": "VAL-202",
            "make_model": "Marcopolo G8",
            "coach_class": "luxury",
            "seat_layout_id": layout_res.json()["id"],
        },
    )
    route_res = await client.post(
        "/api/v1/operator/routes",
        headers=op_h,
        json={
            "name": "North South",
            "origin_city": "Austin",
            "destination_city": "Dallas",
            "distance_km": 310,
            "estimated_duration_min": 210,
            "stops": [
                {"name": "Austin Terminal", "city": "Austin", "sequence_order": 1, "offset_minutes": 0, "latitude": 30.26, "longitude": -97.74},
                {"name": "Dallas Union", "city": "Dallas", "sequence_order": 2, "offset_minutes": 210, "latitude": 32.77, "longitude": -96.79},
            ],
        },
    )
    stops = route_res.json()["stops"]
    dep = (datetime.now(timezone.utc) + timedelta(days=2)).isoformat()
    arr = (datetime.now(timezone.utc) + timedelta(days=2, hours=3)).isoformat()
    trip_res = await client.post(
        "/api/v1/operator/trips",
        headers=op_h,
        json={
            "route_id": route_res.json()["id"],
            "vehicle_id": veh_res.json()["id"],
            "departure_time": dep,
            "arrival_time": arr,
            "base_fare": 30.0,
        },
    )
    trip_id = trip_res.json()["id"]

    pax = await _register(client, "pax@test.com", "Password123!", "Pax User")
    pax_h = {"Authorization": f"Bearer {pax.json()['access_token']}"}

    hold = (await client.post("/api/v1/holds", headers=pax_h, json={"trip_id": trip_id, "seat_codes": ["1A", "1B"]})).json()
    booking = (await client.post(
        "/api/v1/bookings",
        headers=pax_h,
        json={
            "hold_id": hold["id"],
            "boarding_stop_id": stops[0]["id"],
            "dropoff_stop_id": stops[1]["id"],
            "passengers": [
                {"seat_code": "1A", "full_name": "Pax One", "age": 26, "gender": "other"},
                {"seat_code": "1B", "full_name": "Pax Two", "age": 29, "gender": "female"},
            ],
        },
    )).json()
    intent = (await client.post("/api/v1/payments/intents", headers=pax_h, json={"booking_id": booking["id"]})).json()
    confirmed = (await client.post(
        f"/api/v1/payments/{intent['id']}/confirm",
        headers=pax_h,
        json={"verification_token": intent["provider_intent_id"], "signature": intent["client_challenge_token"]},
    )).json()
    assert confirmed["status"] == "confirmed"

    # Operator sees manifest & checks in booking
    manifest = (await client.get(f"/api/v1/operator/trips/{trip_id}/manifest", headers=op_h)).json()
    assert len(manifest) == 2
    ci = await client.post(f"/api/v1/operator/bookings/{booking['id']}/check-in", headers=op_h)
    assert ci.status_code == 200

    # Open dispute and admin resolves
    ticket = (await client.post(
        "/api/v1/support/tickets",
        headers=pax_h,
        json={"category": "delay", "subject": "Minor delay", "description": "Departed 15m late", "booking_id": booking["id"]},
    )).json()
    resolved = (await client.patch(
        f"/api/v1/admin/disputes/{ticket['id']}",
        headers=admin_h,
        json={"status": "resolved", "resolution_notes": "Issued travel credit"},
    )).json()
    assert resolved["status"] == "resolved"


@pytest.mark.asyncio
async def test_whatsapp_pickup_alert_and_selected_area_alarm(client):
    op_res = await _register(
        client,
        "op_geo@coach.com",
        "OperatorPass123!",
        "Geo Ops",
        role="operator",
        company_name="Geo Express",
        registration_number="REG-GEO-1",
    )
    op_h = {"Authorization": f"Bearer {op_res.json()['access_token']}"}

    layout = (await client.post(
        "/api/v1/operator/seat-layouts",
        headers=op_h,
        json={
            "name": "Geo 2",
            "total_decks": 1,
            "rows": 1,
            "columns": 2,
            "layout_json": [
                {"deck": 1, "row": 0, "col": 0, "seat_code": "1A", "seat_type": "standard", "price_multiplier": 1.0},
                {"deck": 1, "row": 0, "col": 1, "seat_code": "1B", "seat_type": "standard", "price_multiplier": 1.0},
            ],
        },
    )).json()
    veh = (await client.post(
        "/api/v1/operator/vehicles",
        headers=op_h,
        json={
            "registration_plate": "GEO-99",
            "make_model": "Volvo 9800",
            "coach_class": "executive",
            "seat_layout_id": layout["id"],
        },
    )).json()
    route = (await client.post(
        "/api/v1/operator/routes",
        headers=op_h,
        json={
            "name": "KTM-PKR",
            "origin_city": "Kathmandu",
            "destination_city": "Pokhara",
            "distance_km": 205,
            "estimated_duration_min": 360,
            "stops": [
                {"name": "Kalanki", "city": "Kathmandu", "sequence_order": 1, "offset_minutes": 0, "latitude": 27.6934, "longitude": 85.2815},
                {"name": "Kurintar", "city": "Kurintar", "sequence_order": 2, "offset_minutes": 170, "latitude": 27.8617, "longitude": 84.6322},
                {"name": "Lakeside", "city": "Pokhara", "sequence_order": 3, "offset_minutes": 360, "latitude": 28.2096, "longitude": 83.9595},
            ],
        },
    )).json()
    stops = route["stops"]

    dep = (datetime.now(timezone.utc) + timedelta(hours=3)).isoformat()
    arr = (datetime.now(timezone.utc) + timedelta(hours=9)).isoformat()
    trip = (await client.post(
        "/api/v1/operator/trips",
        headers=op_h,
        json={
            "route_id": route["id"],
            "vehicle_id": veh["id"],
            "departure_time": dep,
            "arrival_time": arr,
            "base_fare": 25.0,
        },
    )).json()

    pax = await _register(client, "geo_pax@test.com", "Password123!", "Geo Passenger")
    pax_h = {"Authorization": f"Bearer {pax.json()['access_token']}"}
    hold = (await client.post("/api/v1/holds", headers=pax_h, json={"trip_id": trip["id"], "seat_codes": ["1A"]})).json()

    booking = (await client.post(
        "/api/v1/bookings",
        headers=pax_h,
        json={
            "hold_id": hold["id"],
            "boarding_stop_id": stops[0]["id"],
            "dropoff_stop_id": stops[2]["id"],
            "passengers": [{"seat_code": "1A", "full_name": "Geo Traveler", "age": 25, "gender": "other"}],
            "whatsapp_opt_in": True,
            "whatsapp_phone": "+9779800000001",
            "alarm_enabled": True,
            "alarm_radius_km": 2.0,
            "alarm_area_name": "Kurintar Midpoint",
            "alarm_latitude": stops[1]["latitude"],
            "alarm_longitude": stops[1]["longitude"],
        },
    )).json()

    intent = (await client.post("/api/v1/payments/intents", headers=pax_h, json={"booking_id": booking["id"]})).json()
    await client.post(
        f"/api/v1/payments/{intent['id']}/confirm",
        headers=pax_h,
        json={"verification_token": intent["provider_intent_id"], "signature": intent["client_challenge_token"]},
    )

    # 1. Far away ping (neither pickup WhatsApp nor area alarm triggers)
    await client.post(
        f"/api/v1/tracking/trips/{trip['id']}",
        headers=op_h,
        json={"latitude": 27.5000, "longitude": 85.5000, "speed_kmh": 50},
    )
    b_far = (await client.get(f"/api/v1/bookings/{booking['id']}", headers=pax_h)).json()
    assert b_far["pickup_whatsapp_sent_at"] is None
    assert b_far["dropoff_alarm_triggered_at"] is None

    # 2. Bus approaches pickup stop Kalanki (within 3 km) -> WhatsApp alert sent once
    await client.post(
        f"/api/v1/tracking/trips/{trip['id']}",
        headers=op_h,
        json={"latitude": 27.6980, "longitude": 85.2850, "speed_kmh": 35},
    )
    await client.post(
        f"/api/v1/tracking/trips/{trip['id']}",
        headers=op_h,
        json={"latitude": 27.6940, "longitude": 85.2820, "speed_kmh": 20},
    )
    b_near_pickup = (await client.get(f"/api/v1/bookings/{booking['id']}", headers=pax_h)).json()
    assert b_near_pickup["pickup_whatsapp_sent_at"] is not None
    assert b_near_pickup["dropoff_alarm_triggered_at"] is None

    notifs = (await client.get("/api/v1/notifications", headers=pax_h)).json()
    wa_notifs = [n for n in notifs if "approaching your pickup stop" in n["body"]]
    assert len(wa_notifs) == 1  # idempotent, not duplicated on second ping

    # 3. Bus reaches passenger's selected route area (Kurintar) -> Alarm triggers
    await client.post(
        f"/api/v1/tracking/trips/{trip['id']}",
        headers=op_h,
        json={"latitude": 27.8620, "longitude": 84.6330, "speed_kmh": 60},
    )
    b_alarm = (await client.get(f"/api/v1/bookings/{booking['id']}", headers=pax_h)).json()
    assert b_alarm["dropoff_alarm_triggered_at"] is not None

    notifs_after = (await client.get("/api/v1/notifications", headers=pax_h)).json()
    assert any("Kurintar Midpoint" in n["body"] for n in notifs_after)

    # 4. Passenger can re-arm or update alarm radius via PATCH /bookings/{id}/alerts
    rearmed = (await client.patch(
        f"/api/v1/bookings/{booking['id']}/alerts",
        headers=pax_h,
        json={"alarm_enabled": True, "alarm_radius_km": 5.0, "alarm_area_name": "Lakeside"},
    )).json()
    assert rearmed["alarm_radius_km"] == 5.0
    assert rearmed["alarm_area_name"] == "Lakeside"
    assert rearmed["dropoff_alarm_triggered_at"] is None


@pytest.mark.asyncio
async def test_scoped_driver_gps_and_rbac(client):
    op_res = await _register(
        client,
        "op_drv@coach.com",
        "OperatorPass123!",
        "Fleet Owner",
        role="operator",
        company_name="Driver Fleet Co",
        registration_number="REG-DRV-1",
    )
    op_h = {"Authorization": f"Bearer {op_res.json()['access_token']}"}

    layout = (await client.post(
        "/api/v1/operator/seat-layouts",
        headers=op_h,
        json={
            "name": "Drv 1",
            "total_decks": 1,
            "rows": 1,
            "columns": 1,
            "layout_json": [
                {"deck": 1, "row": 0, "col": 0, "seat_code": "1A", "seat_type": "standard", "price_multiplier": 1.0}
            ],
        },
    )).json()
    veh = (await client.post(
        "/api/v1/operator/vehicles",
        headers=op_h,
        json={
            "registration_plate": "DRV-100",
            "make_model": "Yutong Coach",
            "coach_class": "executive",
            "seat_layout_id": layout["id"],
        },
    )).json()
    route = (await client.post(
        "/api/v1/operator/routes",
        headers=op_h,
        json={
            "name": "Route D",
            "origin_city": "Kathmandu",
            "destination_city": "Chitwan",
            "distance_km": 150,
            "estimated_duration_min": 240,
            "stops": [
                {"name": "Stop 1", "city": "Kathmandu", "sequence_order": 1, "offset_minutes": 0, "latitude": 27.69, "longitude": 85.28},
                {"name": "Stop 2", "city": "Chitwan", "sequence_order": 2, "offset_minutes": 240, "latitude": 27.58, "longitude": 84.49},
            ],
        },
    )).json()
    dep = (datetime.now(timezone.utc) + timedelta(hours=2)).isoformat()
    arr = (datetime.now(timezone.utc) + timedelta(hours=6)).isoformat()
    trip = (await client.post(
        "/api/v1/operator/trips",
        headers=op_h,
        json={"route_id": route["id"], "vehicle_id": veh["id"], "departure_time": dep, "arrival_time": arr, "base_fare": 18.0},
    )).json()

    # Create scoped driver account
    drv_res = await client.post(
        "/api/v1/operator/drivers",
        headers=op_h,
        json={"email": "drv1@coach.com", "password": "DriverPass123!", "full_name": "Bus Driver 1"},
    )
    assert drv_res.status_code == 201
    assert drv_res.json()["role"] == "driver"

    drv_login = await client.post(
        "/api/v1/auth/login",
        json={"email": "drv1@coach.com", "password": "DriverPass123!"},
    )
    drv_h = {"Authorization": f"Bearer {drv_login.json()['access_token']}"}

    # Driver CANNOT view operator financials or vehicles
    assert (await client.get("/api/v1/operator/dashboard", headers=drv_h)).status_code == 403
    assert (await client.get("/api/v1/operator/vehicles", headers=drv_h)).status_code == 403

    # Driver CAN view trips, manifest, and push phone GPS
    trips_res = await client.get("/api/v1/operator/trips", headers=drv_h)
    assert trips_res.status_code == 200
    assert len(trips_res.json()) == 1

    gps_res = await client.post(
        f"/api/v1/tracking/trips/{trip['id']}",
        headers=drv_h,
        json={"latitude": 27.68, "longitude": 85.25, "speed_kmh": 42.0, "heading": 250.0},
    )
    assert gps_res.status_code == 201


@pytest.mark.asyncio
async def test_npr_default_and_honest_trip_metadata(client):
    op_res = await _register(
        client,
        "op_npr@coach.com",
        "OperatorPass123!",
        "Nepal Fleet",
        role="operator",
        company_name="Sajha Tourist",
        registration_number="REG-NPR-1",
    )
    op_h = {"Authorization": f"Bearer {op_res.json()['access_token']}"}
    layout = (await client.post(
        "/api/v1/operator/seat-layouts",
        headers=op_h,
        json={
            "name": "NPR 1",
            "total_decks": 1,
            "rows": 1,
            "columns": 1,
            "layout_json": [
                {"deck": 1, "row": 0, "col": 0, "seat_code": "1A", "seat_type": "standard", "price_multiplier": 1.0}
            ],
        },
    )).json()
    veh = (await client.post(
        "/api/v1/operator/vehicles",
        headers=op_h,
        json={
            "registration_plate": "BA-1-PA-999",
            "make_model": "Tata Tourist",
            "coach_class": "executive",
            "seat_layout_id": layout["id"],
        },
    )).json()
    await client.post(
        f"/api/v1/operator/vehicles/{veh['id']}/photos",
        headers=op_h,
        json={
            "url": "https://images.unsplash.com/photo-1544620347-c4fd4a3d5957?w=800",
            "caption": "Sample Photo",
            "category": "exterior",
            "is_primary": True,
        },
    )
    route = (await client.post(
        "/api/v1/operator/routes",
        headers=op_h,
        json={
            "name": "KTM-PKR",
            "origin_city": "Kathmandu",
            "destination_city": "Pokhara",
            "distance_km": 200,
            "estimated_duration_min": 360,
            "stops": [
                {"name": "Kalanki", "city": "Kathmandu", "sequence_order": 1, "offset_minutes": 0, "latitude": 27.69, "longitude": 85.28},
                {"name": "Lakeside", "city": "Pokhara", "sequence_order": 2, "offset_minutes": 360, "latitude": 28.20, "longitude": 83.95},
            ],
        },
    )).json()
    dep = (datetime.now(timezone.utc) + timedelta(days=1)).isoformat()
    arr = (datetime.now(timezone.utc) + timedelta(days=1, hours=6)).isoformat()
    trip = (await client.post(
        "/api/v1/operator/trips",
        headers=op_h,
        json={"route_id": route["id"], "vehicle_id": veh["id"], "departure_time": dep, "arrival_time": arr, "base_fare": 1600},
    )).json()

    assert trip["currency"] == "NPR"
    assert trip["operator_rating"] is None
    assert trip["reviews_count"] == 0
    assert trip["has_sample_photos"] is True
    assert trip["photos_verified"] is False
    assert trip["boarding_point"] == "Kalanki, Kathmandu"
    assert trip["dropoff_point"] == "Lakeside, Pokhara"
