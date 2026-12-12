# RideSeat — API Specification (v1)

Base URL: `/api/v1`  
OpenAPI JSON: `/openapi.json`  
Swagger UI (API docs only, not an app): `/docs`

All authenticated endpoints require `Authorization: Bearer <access_token>`.

---

## 1. Authentication & Users (`/auth`, `/users`)
| Method | Path | Roles | Description |
|---|---|---|---|
| POST | `/auth/register` | Public | Register passenger or operator applicant account |
| POST | `/auth/login` | Public | Authenticate with email/phone + password; returns access & refresh tokens |
| POST | `/auth/refresh` | Public | Rotate refresh token and issue new access token |
| POST | `/auth/logout` | Any | Revoke current refresh token |
| GET | `/users/me` | Any | Get current user profile |
| PATCH | `/users/me` | Any | Update current user name, phone, preferences |

## 2. Search, Routes, Stops & Trips (`/trips`, `/routes`)
| Method | Path | Roles | Description |
|---|---|---|---|
| GET | `/routes/cities` | Public | List supported origin/destination cities and stops |
| GET | `/trips/search` | Public | Search scheduled trips (`origin`, `destination`, `date`, `passengers`, `bus_class`, `amenities`) |
| GET | `/trips/{trip_id}` | Public | Full trip detail, operator summary, vehicle info, photos, amenities, stops, and seat summary |
| GET | `/trips/{trip_id}/seats` | Public | Real-time seat map (`layout` + `trip_seats` state + active hold countdowns) |
| GET | `/trips/{trip_id}/reviews` | Public | Verified passenger reviews for the trip/operator/vehicle |

## 3. Seat Holds, Bookings, Payments & Refunds (`/holds`, `/bookings`, `/payments`, `/refunds`)
| Method | Path | Roles | Description |
|---|---|---|---|
| POST | `/holds` | Passenger | Atomically lock 1..6 seats on a trip for 10 minutes (`trip_id`, `seat_codes`) |
| DELETE | `/holds/{hold_id}` | Passenger | Release an active hold early |
| POST | `/bookings` | Passenger | Create `PENDING_PAYMENT` booking from active `hold_id`, boarding/drop-off stops, and passenger manifest |
| GET | `/bookings` | Passenger | List current passenger's trips (upcoming, past, cancelled) |
| GET | `/bookings/{booking_id}` | Passenger/Op/Admin | Get booking details, QR ticket payload, and payment status |
| POST | `/bookings/{booking_id}/cancel` | Passenger | Cancel confirmed booking and initiate eligible refund |
| POST | `/payments/intents` | Passenger | Create server-side payment intent for a `PENDING_PAYMENT` booking |
| POST | `/payments/{payment_id}/confirm` | Passenger/Webhook | Server-side verification with payment gateway adapter (signature/provider token check); transitions booking to `CONFIRMED` |
| GET | `/refunds` | Passenger/Admin | List refunds for user or platform |

## 4. Tracking, Notifications, Reviews & Support (`/tracking`, `/notifications`, `/reviews`, `/support`)
| Method | Path | Roles | Description |
|---|---|---|---|
| POST | `/tracking/trips/{trip_id}` | Operator | Push GPS telemetry (`lat`, `lng`, `speed_kmh`, `heading`, `next_stop_id`) |
| GET | `/tracking/trips/{trip_id}` | Passenger/Op/Admin | Get latest trip telemetry & ETA |
| GET | `/notifications` | Any | List user notifications |
| POST | `/notifications/{id}/read` | Any | Mark notification read |
| POST | `/reviews` | Passenger | Submit verified trip rating & review |
| POST | `/support/tickets` | Passenger/Op | Open support/dispute ticket |
| GET | `/support/tickets` | Any | View own tickets (or all for Admin) |

## 5. Operator Endpoints (`/operator`)
All require `role == "operator"` (or `admin`) and ownership verification against `operator_id`.
| Method | Path | Description |
|---|---|---|
| GET | `/operator/dashboard` | Occupancy, active trips, revenue metrics |
| GET / PATCH | `/operator/profile` | View or update company profile |
| POST / GET | `/operator/vehicles` | Register vehicle / list fleet |
| POST / DELETE | `/operator/vehicles/{vehicle_id}/photos` | Upload/attach or remove vehicle photographs |
| POST / GET | `/operator/seat-layouts` | Create or list reusable seat layout templates |
| POST / GET | `/operator/routes` | Create route with ordered stops & coordinates |
| POST / GET / PATCH | `/operator/trips` | Schedule trip, generate `trip_seats`, update fares/status |
| GET | `/operator/trips/{trip_id}/manifest` | Passenger list & boarding check-in status |
| POST | `/operator/bookings/{booking_id}/check-in` | Mark passenger boarded via QR/ticket code |
| GET | `/operator/analytics/revenue` | Revenue & payout breakdown |

## 6. Administrator Endpoints (`/admin`)
All require `role == "admin"`. Every write emits an immutable `audit_logs` record.
| Method | Path | Description |
|---|---|---|
| GET | `/admin/dashboard` | Platform KPIs (GMV, active holds, bookings, pending verifications, open disputes) |
| GET | `/admin/operators` | List operators filtered by `verification_status` |
| POST | `/admin/operators/{operator_id}/verify` | Approve, reject, or suspend an operator |
| GET | `/admin/vehicles` | List vehicles pending or completed verification |
| POST | `/admin/vehicles/{vehicle_id}/verify` | Approve or reject vehicle & photography quality |
| GET / PATCH | `/admin/users` | List users / toggle `is_active` or role |
| GET | `/admin/bookings` | Monitor platform bookings & payment states |
| POST | `/admin/refunds/{refund_id}/process` | Approve/execute refund override |
| GET / PATCH | `/admin/disputes` | View and resolve support/dispute tickets |
| GET | `/admin/audit-logs` | Paginated immutable audit log stream |

## 7. WebSockets (`/ws`)
- `WS /ws/trips/{trip_id}/seats`: Streams real-time `seat_held`, `seat_released`, `seat_booked` JSON events from Redis Pub/Sub.
- `WS /ws/trips/{trip_id}/tracking`: Streams real-time `gps_update` JSON coordinates and ETA updates.
