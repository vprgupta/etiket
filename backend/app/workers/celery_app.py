from celery import Celery
from app.core.config import get_settings

settings = get_settings()

celery_app = Celery(
    "rideseat",
    broker=settings.CELERY_BROKER_URL,
    backend=settings.CELERY_RESULT_BACKEND,
    include=["app.workers.tasks"],
)

celery_app.conf.update(
    timezone="UTC",
    enable_utc=True,
    task_serializer="json",
    result_serializer="json",
    accept_content=["json"],
    beat_schedule={
        "expire-stale-seat-holds": {
            "task": "app.workers.tasks.expire_stale_holds",
            "schedule": 30.0,
        },
        "reconcile-pending-payments": {
            "task": "app.workers.tasks.reconcile_pending_payments",
            "schedule": 120.0,
        },
    },
)
