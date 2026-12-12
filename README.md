# ETIKET — Travel All Nepal (RideSeat Suite)

**ETIKET** is a mobile-first intercity bus reservation, fleet operations, and platform administration suite built for Nepal's highway travel network (`Kathmandu`, `Pokhara`, `Chitwan`, `Lumbini`).

---

## Architecture & Monorepo Structure

```text
rideseat/
├── apps/
│   ├── passenger_app/       # Flutter Passenger App (ETIKET)
│   ├── operator_app/        # Flutter Fleet & Operator App
│   └── admin_app/           # Flutter Platform Admin App
├── packages/
│   ├── shared_api/          # HTTP + WebSocket API client, Demo API & SessionController
│   ├── shared_models/       # Dart models (Auth, Trip, Booking, Operator, Admin)
│   ├── shared_ui/           # Design tokens, ThemeData, RsSeatMap, QR cards, buttons
│   └── shared_utils/        # Validators & currency/date formatters
├── backend/                 # Python 3.12 + FastAPI modular monolith
│   ├── app/
│   │   ├── api/v1/          # Auth, Public Trips, Bookings, Operator, Admin, WebSockets
│   │   ├── core/            # Config, async DB, JWT security, Redis client
│   │   ├── integrations/    # Payment gateway & WhatsApp notification clients
│   │   ├── models/          # SQLAlchemy 2.x async ORM entities
│   │   ├── schemas/         # Pydantic v2 DTOs
│   │   ├── services/        # Booking locks, trip seat generation, geo alerts, audit
│   │   ├── workers/         # Celery background tasks
│   │   └── seed.py          # Multi-operator Nepal fleet & schedule seeder
│   ├── migrations/          # Alembic database migrations
│   └── tests/               # Pytest async test suite
├── docs/                    # Architecture, PRD, API spec, DB schema & booking flow
└── infrastructure/          # Dockerfiles & deployment guides
```

---

## Visual Guidelines & Live App Preview

<p align="center">
  <img src="docs/images/home_screen.png" alt="ETIKET Home Screen — Warm Beige & Soft Coral UI" width="320" />
</p>

- **Hero & Live Coach Lane:** Animated **ALPINE** and **HIMALAYAN** coaches with real-time `From ↔ To` LED & milestone sync (`CHT ↔ LMB`), passenger boarding, and weightless road wash.
- **Search Card & Departures:** Cream White `#FFFCF8` surfaces with `#E6DDD4` borders, Pale Aqua `#E4F3F0` swap/selection states, and compact `ExploreCoachCard` previews.

---

## Passenger App (`apps/passenger_app` — ETIKET)

### Design System & Color Palette
All screens share a unified **Warm Beige & Soft Coral** theme defined in `packages/shared_ui/lib/src/tokens.dart` and `theme.dart`, with full-screen warm gradients (`RsGradientBackground`):

| Role | HEX | Usage |
| :--- | :--- | :--- |
| **Primary CTA** | `#FF896F` | Soft Coral action buttons (`Explore journeys`, `Select Seat →`, `Confirm & Pay`) |
| **Secondary / Active** | `#A9D8D5` / `#E4F3F0` | Muted Teal & Pale Aqua selected dates, swap button, active nav pill |
| **Hero Header** | `#E8C5A2` → `#F5E9DC` | Warm Sandstone top header & full-screen gradient start |
| **Main Background** | `#F8F1E9` | Warm Beige screen canvas |
| **Cards & Surfaces** | `#FFFCF8` | Cream White search card, coach cards, and info panels |
| **Borders** | `#E6DDD4` | Subtle 1dp borders on inputs and cards |
| **Typography** | `#172F36` / `#718087` | Deep Navy headings & Muted Grey secondary text |
| **Status** | `#438B72` / `#D9A441` / `#C96B58` | Success, Warning, and Error states |

### Key Passenger Screens & Custom Animations
1. **App Icon (`android/app/src/main/res/`)**: Vector adaptive icon (`ic_launcher_foreground.xml`) + mipmap PNGs featuring a front-view **Modern Yutong / Tourismo** luxury coach with an illuminated **ETIKET** destination badge.
2. **Splash Screen (`features/splash/splash_screen.dart`)**: 10-second animated launch sequence on the Warm Sandstone sky with an editorial `ETIKET • TRAVEL ALL NEPAL` wordmark.
3. **Home (`features/home/home_screen.dart` & `widgets/coach_onboarding_lane.dart`)**:
   - Animated 2-coach highway scene (**ALPINE** Left → Right & **HIMALAYAN** Right → Left) with standard bus stop shelters, air-suspension kneel, body-matched bi-fold doors, luggage bay loading, walking-stride passenger boarding, driver micro-animation, rotating alloy spokes, and live **From/To** destination LEDs (`KTM→PKR`).
   - Frosted search card with city autocomplete, animated swap button, date chips, vehicle class filter, passenger counter, and `Explore journeys` CTA.
   - Upcoming scheduled departures list + interactive offline **Try Demo** mode toggle.
4. **Explore Journey (`features/search/results_screen.dart` & `widgets/explore_coach_card.dart`)**:
   - Interactive 5-day date strip, coach class filter chips (`All Coaches`, `VIP 2+1 Sofa`, `Deluxe A/C`, `Night Sleeper`), and sorting (`Earliest`, `Cheapest`, `Top Rated`).
   - Compact `ExploreCoachCard` with a `104px` Warm Sandstone coach illustration banner, timeline, seat availability progress bar, amenities, **`Bus Info`**, and **`Select Seat →`**.
5. **Seat Selection (`features/seat_selection/seat_selection_screen.dart` & `RsSeatMap`)**:
   - Live inventory indicator, one-tap seat filters (`All Seats`, `Window`, `VIP Sofa`, `Pairs Together`), seat inspector card with `+ Pair` quick-add, and multi-deck `RsSeatMap`.
6. **Checkout & Boarding Pass (`features/checkout/passenger_stops_checkout_screen.dart`)**:
   - Boarding/drop-off stop selection, self-passenger profile auto-fill, hold countdown timer, fare breakdown, and server-verified QR boarding pass (`RsTicketQrCard`).
7. **Trips, Tracking, Detail, Support, Auth & Profile**:
   - `features/tickets/my_trips_screen.dart` (Upcoming/Cancelled tickets & cancellation)
   - `features/tracking/live_tracking_screen.dart` (Live GPS coordinates & arrival alarm)
   - `features/trip_detail/bus_detail_screen.dart` (Operator & vehicle specs, photos, reviews)
   - `features/support/support_screen.dart`, `features/auth/auth_screen.dart`, `features/profile/profile_screen.dart`

---

## Backend API (`backend/`)

- **Framework:** FastAPI + Uvicorn (async SQLAlchemy 2.x, Pydantic v2, Alembic, Redis, Celery, WebSockets).
- **Core Endpoints:**
  - `GET /health` — Service health check
  - `POST /api/v1/auth/login`, `POST /api/v1/auth/register`, `POST /api/v1/auth/refresh`
  - `GET /api/v1/routes/cities` — Supported Nepal cities (`Chitwan`, `Kathmandu`, `Lumbini`, `Pokhara`)
  - `GET /api/v1/trips/search` — Filterable departures by `origin`, `destination`, `date`, `coach_class`
  - `GET /api/v1/trips/{trip_id}`, `GET /api/v1/trips/{trip_id}/seats`, `GET /api/v1/trips/{trip_id}/reviews`
  - `POST /api/v1/bookings/hold`, `POST /api/v1/bookings/confirm`
  - `/api/v1/operator/*`, `/api/v1/admin/*`, and `/api/v1/ws/*`

---

## Local Development Setup

### 1. Start the FastAPI Backend
```powershell
cd rideseat\backend
$env:DATABASE_URL="sqlite+aiosqlite:///./rideseat_dev.db"
.venv\Scripts\python.exe -m app.seed
.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

### 2. Run on a Physical Android Phone (USB `adb reverse`)
> **Note:** `ApiConfig` in `packages/shared_api/lib/src/api_config.dart` reads `--dart-define=RIDESEAT_API_URL=...` (defaulting to `http://10.0.2.2:8000` on Android if omitted).

```powershell
# Forward phone localhost:8000 to PC port 8000 over USB
adb reverse tcp:8000 tcp:8000

# Build and install passenger_app
cd rideseat\apps\passenger_app
flutter build apk --debug --dart-define=RIDESEAT_API_URL=http://127.0.0.1:8000
adb install -r build\app\outputs\flutter-apk\app-debug.apk
```
*(To connect over Wi-Fi instead of USB, pass `--dart-define=RIDESEAT_API_URL=http://<YOUR_PC_LAN_IP>:8000` and ensure Windows Firewall allows TCP port `8000` on your network profile.)*

### 3. Seeded Demo Credentials (`backend/app/seed.py`)
| Role | Email | Password |
| :--- | :--- | :--- |
| **Passenger** | `passenger@rideseat.app` | `PassengerPass123!` |
| **Operator** | `operator@rideseat.app` | `OperatorPass123!` |
| **Driver** | `driver@rideseat.app` | `DriverPass123!` |
| **Admin** | `admin@rideseat.app` | `AdminPass123!` |

---

## Additional Documentation
- [Product Requirements (PRD)](docs/PRD.md)
- [System Architecture](docs/ARCHITECTURE.md)
- [API Specification](docs/API_SPECIFICATION.md)
- [Database Schema](docs/DATABASE_SCHEMA.md)
- [Booking Flow](docs/BOOKING_FLOW.md)
- [Deployment Guide](infrastructure/deployment/DEPLOYMENT.md)
