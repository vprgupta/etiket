# RideSeat — Booking & Seat Coordination Flow

## Sequence Overview
1. **Discovery & Inspection**:
   - Passenger queries `GET /api/v1/trips/search`.
   - Selects a coach -> `GET /api/v1/trips/{trip_id}` returns vehicle specs, verified amenities, and real interior/exterior photographs.
   - Passenger opens seat map -> `GET /api/v1/trips/{trip_id}/seats` + connects to `WS /ws/trips/{trip_id}/seats`.

2. **Atomic Seat Hold**:
   - Passenger picks up to 6 seats and taps **Continue** -> `POST /api/v1/holds`.
   - Backend opens a PostgreSQL transaction and locks the target `trip_seats` rows in deterministic ID order (`SELECT ... FOR UPDATE`) to prevent deadlocks.
   - Any seat that is `booked` or `blocked`, or `held` with `hold_expires_at > NOW()`, causes a `409 Conflict` listing unavailable seats.
   - Otherwise, PostgreSQL inserts a 10-minute `seat_holds` record, marks `trip_seats.status = 'held'`, sets `held_by_hold_id` and `hold_expires_at`, and commits.
   - Backend writes Redis mirror keys and publishes `seat_held` to `trip:{trip_id}:seats`.

3. **Passenger Manifest & Boarding Stops**:
   - Passenger selects boarding & drop-off stops and enters passenger details.
   - `POST /api/v1/bookings` validates the `hold_id` belongs to the authenticated user and is still active, calculates authoritative server-side fares (`base + seat premium + service_fee + tax`), and creates a `PENDING_PAYMENT` booking.

4. **Server-Verified Payment & Ticket Issuance**:
   - `POST /api/v1/payments/intents` creates a payment intent bound to `booking_id` and `total_amount`.
   - Client completes payment flow with provider token/challenge and calls `POST /api/v1/payments/{id}/confirm` (or provider webhook hits `/payments/webhook`).
   - Backend verifies provider signature/receipt server-side, locks `seat_holds` + `trip_seats` + `bookings` `FOR UPDATE` in PostgreSQL:
     - If hold is still active: transitions `trip_seats` -> `booked`, `seat_holds` -> `converted`, `payments` -> `verified`, `bookings` -> `confirmed`, generates signed `qr_token`, enqueues Celery confirmation notification, and publishes `seat_booked` over WebSocket.
     - Client **never** renders a confirmed digital ticket unless `booking.status == "confirmed"` from the server response.

5. **Hold Expiration & Reconciliation (Celery)**:
   - Every 30 seconds, Celery beat runs `expire_stale_holds`: releases expired `seat_holds` in PostgreSQL, resets `trip_seats` to `available`, and broadcasts `seat_released` to active seat-map viewers.
   - Periodic reconciliation checks stale `initiated` payments against the gateway and triggers refunds if a payment settled after hold expiry.
