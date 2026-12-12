# RideSeat — Deployment & Operations Guide

## 1. Local Development with Docker Compose
1. Copy `.env.example` to `.env` and replace `SECRET_KEY` and `PAYMENT_WEBHOOK_SECRET`.
2. Start PostgreSQL (PostGIS), Redis, FastAPI API, Celery Worker, and Celery Beat:
   ```bash
   docker compose up --build
   ```
3. Optional demo dataset seed (never used as live data unless explicitly seeded in dev):
   ```bash
   docker compose exec api python -m app.seed
   ```
4. OpenAPI documentation is served at `http://localhost:8000/docs` and `/openapi.json`.

## 2. Running the Three Flutter Mobile Applications
Each app runs independently on Android or iOS (no web target):
```bash
# Passenger App
cd apps/passenger_app && flutter pub get && flutter run --dart-define=RIDESEAT_API_URL=http://10.0.2.2:8000

# Operator App
cd apps/operator_app && flutter pub get && flutter run --dart-define=RIDESEAT_API_URL=http://10.0.2.2:8000

# Admin App
cd apps/admin_app && flutter pub get && flutter run --dart-define=RIDESEAT_API_URL=http://10.0.2.2:8000
```

## 3. Production Hardening Checklist
- Terminate TLS (HTTPS + WSS) behind an ingress/load balancer (e.g., AWS ALB, Cloudflare, or NGINX).
- Set strong 256-bit `SECRET_KEY` and `PAYMENT_WEBHOOK_SECRET` in secret manager.
- Run `alembic upgrade head` in a pre-deploy migration job before rolling API replicas.
- Enable PostgreSQL `pg_stat_statements` and automated daily snapshots.
- Configure Redis persistence (`appendonly yes`) and Celery worker autoscaling.
- Build signed Android App Bundles (`flutter build appbundle`) and iOS IPAs (`flutter build ipa`).
