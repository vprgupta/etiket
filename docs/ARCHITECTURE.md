# RideSeat — System Architecture

## 1. High-Level Topology
RideSeat uses a **mobile-only client tier** (3 Flutter applications sharing 4 internal Dart packages) communicating exclusively over HTTPS REST and WSS WebSockets with a **Python FastAPI modular monolith**.

```
+-------------------+   +-------------------+   +-------------------+
|   Passenger App   |   |   Operator App    |   |    Admin App      |
|  (Flutter / Dart) |   |  (Flutter / Dart) |   |  (Flutter / Dart) |
+---------+---------+   +---------+---------+   +---------+---------+
          |                       |                       |
          +-----------------------+-----------------------+
                                  |
         Shared Packages: shared_ui | shared_models | shared_api | shared_utils
                                  |
                     HTTPS REST + WSS WebSockets
                                  |
          +-----------------------v-----------------------+
          |          FastAPI Modular Monolith             |
          |  auth | users | operators | vehicles | photos |
          |  amenities | layouts | routes | stops | trips |
          |  inventory | holds | bookings | payments |    |
          |  refunds | notifications | tracking | reviews |
          |  admin | audit_logs                           |
          +---+-------------------+-------------------+---+
              |                   |                   |
              v                   v                   v
   +----------+-------+   +-------+--------+   +------+-----------+
   | PostgreSQL +     |   |     Redis      |   |  Celery Workers  |
   | PostGIS (Source  |   | Holds / Cache /|   | Hold Expiry /    |
   | of Truth)        |   | PubSub / Queue |   | Notify / Reconcil|
   +------------------+   +----------------+   +------------------+
```

---

## 2. Shared Flutter Package Architecture
Keeping three standalone app entrypoints (`apps/passenger_app`, `apps/operator_app`, `apps/admin_app`) prevents privilege leakage and keeps bundle sizes focused, while four shared packages eliminate duplication:

| Package | Responsibility |
|---|---|
| `packages/shared_ui` | RideSeat Material 3 theme, design tokens (`RsColors`, `RsSpacing`, `RsTypography`, `RsRadii`), reusable components (`RsButton`, `RsCard`, `RsBadge`, `RsTextField`, `RsSeatMap`, `RsPhotoGallery`, `RsAsyncView`, `RsBottomNav`) |
| `packages/shared_models` | Immutable domain models (`User`, `Operator`, `Vehicle`, `VehiclePhoto`, `SeatLayout`, `RouteInfo`, `Stop`, `Trip`, `TripSeat`, `SeatHold`, `Booking`, `Payment`, `Refund`, `Review`, `AuditLog`, `GpsTelemetry`) with strict JSON parsing |
| `packages/shared_api` | Typed HTTP client (`http` / `dio`-free or `http` + retry/auth interceptor), secure token storage abstraction, role-aware auth session manager, WebSocket live stream client for seat updates & GPS tracking |
| `packages/shared_utils` | Currency/date/duration formatters, input validators (phone, email, license plate, ID), seat coordinate helpers |

---

## 3. Backend Modular Monolith (`backend/app/`)
The backend is structured into cleanly separated layers:
- `app/api/v1/`: FastAPI routers per domain + WebSocket endpoints (`/ws/trips/{trip_id}/seats`, `/ws/trips/{trip_id}/tracking`).
- `app/core/`: Settings (`pydantic-settings`), database engine/session (`SQLAlchemy 2.x`), Redis client, JWT/password security, RBAC dependencies, exception handlers.
- `app/models/`: SQLAlchemy 2.0 `DeclarativeBase` models across all 20 domain modules, including PostGIS `Geometry(POINT, 4326)` support with portable spatial helpers.
- `app/schemas/`: Pydantic v2 request/response DTOs with strict validation.
- `app/repositories/`: Data access & atomic PostgreSQL locking primitives (`SELECT ... FOR UPDATE`).
- `app/services/`: Business rules (hold acquisition, booking confirmation, server-side payment verification, refund workflow, analytics, audit emission).
- `app/workers/`: Celery application & periodic/async tasks (`expire_stale_holds`, `send_notification`, `reconcile_pending_payments`).
- `app/integrations/`: Payment gateway adapter (verifying HMAC/provider signatures), SMS/Push notification dispatcher, object storage adapter for vehicle photos.

---

## 4. Concurrency & Consistency Model
1. **Seat Ownership Authority**: `trip_seats` in PostgreSQL holds `status` (`AVAILABLE`, `HELD`, `BOOKED`, `BLOCKED`), `held_by_hold_id`, `hold_expires_at`, `booking_id`, and `version`.
2. **Hold Acquisition**:
   - Transaction opens in PostgreSQL.
   - `SELECT ... FROM trip_seats WHERE trip_id = :trip_id AND seat_code = ANY(:codes) ORDER BY id FOR UPDATE`.
   - Expired holds (`status = 'HELD' AND hold_expires_at <= NOW()`) are eligible to be reclaimed atomically inside the same transaction.
   - If all requested seats are available/reclaimable, a `seat_holds` row is inserted (TTL 10 minutes), `trip_seats` rows are updated atomically, and an audit/event is emitted.
   - Redis stores a mirror key `hold:{trip_id}:{seat_code}` (TTL 600s) for fast cache/UX hints and publishes a `seat_delta` event to Redis Pub/Sub `trip:{trip_id}:seats`.
3. **Booking Confirmation**:
   - Payment confirmation triggers a PostgreSQL transaction locking both `seat_holds` and `trip_seats` `FOR UPDATE`.
   - Verifies hold is `ACTIVE` and not expired, payment is `VERIFIED` by server-side gateway validation, and transitions seats `HELD -> BOOKED` and booking `PENDING_PAYMENT -> CONFIRMED`.
   - If the hold expired prior to payment verification, payment is flagged for automatic refund/reconciliation without corrupting seat inventory.
4. **Celery Hold Expiration**:
   - Periodic beat task (every 30s) scans PostgreSQL for `seat_holds` where `status = 'ACTIVE' AND expires_at <= NOW()`, marks them `EXPIRED`, resets `trip_seats` back to `AVAILABLE`, and broadcasts updates over Redis Pub/Sub.
