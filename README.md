# RideSeat

Mobile-first intercity bus reservation, fleet operations, and platform administration suite.

## Architecture
- **Mobile Clients (Flutter + Dart, Android & iOS only)**:
  - `apps/passenger_app` — Discovery, authentic bus interior photo galleries, live WebSocket seat selection, boarding/drop-off stops, server-verified checkout, QR tickets, GPS tracking, support.
  - `apps/operator_app` — Fleet dashboard, vehicle registration & photography, visual seat layout editor, routes/schedules/fares, boarding manifests.
  - `apps/admin_app` — Platform KPIs, operator & vehicle verification, user management, refunds, dispute resolution, immutable audit logs.
  - `packages/shared_ui`, `packages/shared_models`, `packages/shared_api`, `packages/shared_utils`
- **Backend API (Python 3.12 + FastAPI)**:
  - `backend/` — Modular monolith with SQLAlchemy 2.x, Alembic, PostgreSQL + PostGIS, Redis Pub/Sub & hold cache, Celery background workers, WebSockets, and OpenAPI.
- **No Web Frontend & No Java**.

## Documentation
- [PRD](docs/PRD.md)
- [Architecture](docs/ARCHITECTURE.md)
- [API Specification](docs/API_SPECIFICATION.md)
- [Database Schema](docs/DATABASE_SCHEMA.md)
- [Booking Flow](docs/BOOKING_FLOW.md)
- [Deployment Guide](infrastructure/deployment/DEPLOYMENT.md)
