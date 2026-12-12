# RideSeat — Product Requirements Document (PRD)

## 1. Executive Summary
**RideSeat** is a mobile-first intercity and charter bus reservation, fleet management, and platform governance product. It replaces legacy web portals with three purpose-built native mobile applications powered by **Flutter** and a **Python + FastAPI** modular monolith backend backed by **PostgreSQL + PostGIS**, **Redis**, and **Celery**.

### Strict Platform & Stack Boundaries
- **Mobile-Only Client Surface**: Three Flutter apps (`passenger_app`, `operator_app`, `admin_app`) targeting Android and iOS. No Next.js, React, Vue, Angular, or standalone browser dashboards.
- **API-Only Backend**: Python 3.12 + FastAPI exposing REST (`/api/v1/*`), WebSocket (`/ws/*`), and OpenAPI (`/openapi.json`, `/docs`) endpoints.
- **Data Authority**: PostgreSQL 16 + PostGIS is the single source of truth for seat ownership, bookings, and financial state. Redis handles ephemeral seat-hold coordination, pub/sub broadcasting, and Celery task brokering.

---

## 2. Target Personas & Applications

### 2.1 Passenger Application (`apps/passenger_app`)
Designed for travelers booking intercity/executive coaches with visual transparency into actual bus interiors and exact seat locations.
- **Home**: Personalized quick search, recent routes, featured verified coaches, active upcoming ticket banner.
- **Search & Results**: Origin/destination city & stop autocomplete, date selector, seat class & amenity filters (Wi-Fi, AC, Sleeper, Recliner, Power Outlets), live seat counts and base fares.
- **Bus Details & Interior Gallery**: Authentic bus photographs (exterior, cabin aisle, legroom, berth/recliner close-ups, luggage bay) with swipeable full-screen zoom gallery and verified operator badge.
- **Interactive Seat Selection**: Coach-accurate deck map (Single / Upper + Lower deck) showing Available, Held (with live countdown), Booked, Wheelchair/Priority, Ladies/Restricted, and Selected states synced via WebSocket.
- **Passenger Information & Boarding/Drop-off**: Multi-passenger details, ID/contact validation, boarding point and drop-off stop selection with map/coordinates and pickup times.
- **Checkout & Payments**: Transparent fare breakdown (base fare, seat premium, service fee, taxes, promo), server-initiated payment intent, strict server-verified confirmation before issuing ticket.
- **Digital Tickets & My Trips**: QR/barcode boarding pass, trip status timeline, cancellation/refund initiation, trip history.
- **Live GPS Tracking**: Real-time bus position stream over WebSocket, ETA to boarding/drop-off stop.
- **Profile & Support**: Saved travelers, notification preferences, in-app support tickets & FAQ.

### 2.2 Operator Application (`apps/operator_app`)
Role-restricted Flutter mobile app (`operator` / `staff` roles) for bus companies managing fleets on the move.
- **Dashboard**: Today's departures, occupancy %, live revenue summary, active holds, pending check-ins.
- **Company Profile**: Legal entity info, license/insurance documents, verification status, payout summary.
- **Vehicle Registration & Photography**: Register coaches (plate, VIN, model, class, amenities) and upload/manage verified interior & exterior photographs.
- **Seat Layout Editor**: Visual grid builder (rows × columns, decks, aisle gaps, driver seat, sleeper/recliner types, seat pricing tiers).
- **Route, Schedule & Fare Management**: Define routes with ordered PostGIS-geolocated stops, publish recurring/one-off trips, configure per-segment or per-seat-type fares.
- **Bookings & Passenger Lists**: Manifest view per trip, check-in status, seat swaps/overrides (audited), boarding verification.
- **Revenue Analytics**: Daily/weekly occupancy, route yield, refund deductions, payout ledger.

### 2.3 Administrator Application (`apps/admin_app`)
Role-restricted Flutter mobile app (`admin` / `super_admin` roles) for platform trust, safety, financial oversight, and auditing.
- **Platform Dashboard**: Gross booking volume (GMV), active trips, conversion rate, hold-to-book ratio, open disputes.
- **Operator & Vehicle Verification**: Review KYC documents, fleet photos, approve/suspend/reject operators and vehicles with reason codes.
- **User Management**: Search accounts, inspect role assignments, lock/unlock compromised accounts.
- **Booking Monitoring, Payments & Refunds**: Real-time ledger inspection, manual/override refund approvals, payment reconciliation status.
- **Reports, Disputes & Audit Logs**: Passenger-operator dispute resolution workflow, immutable audit trail of all privileged mutations.

---

## 3. Non-Functional Requirements
- **Zero Double-Booking Guarantee**: Enforced via PostgreSQL transactional row-level locking (`SELECT ... FOR UPDATE`) and conditional `UPDATE` on `trip_seats`, never relying solely on Redis.
- **Payment Integrity**: A booking transitions to `CONFIRMED` only after verified server-side payment confirmation (webhook signature / provider verification). Clients never self-assert payment success.
- **Real-Time Responsiveness**: Seat hold/release events propagate to connected mobile clients within < 500 ms via Redis Pub/Sub -> FastAPI WebSockets.
- **Security**: Argon2/bcrypt password hashing, short-lived JWT access tokens + rotating refresh tokens, strict RBAC (`passenger`, `operator`, `admin`), Pydantic schema validation, rate limiting, and audit logging.
