from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    APP_NAME: str = "RideSeat API"
    APP_ENV: str = "development"
    DEBUG: bool = True
    API_V1_PREFIX: str = "/api/v1"

    SECRET_KEY: str = "rideseat-dev-secret-key-change-in-production-32chars"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    REFRESH_TOKEN_EXPIRE_DAYS: int = 14
    PAYMENT_WEBHOOK_SECRET: str = "rideseat-payment-hmac-secret-dev"

    DATABASE_URL: str = (
        "postgresql+asyncpg://rideseat:rideseat_pass@localhost:5432/rideseat"
    )
    SYNC_DATABASE_URL: str = (
        "postgresql+psycopg2://rideseat:rideseat_pass@localhost:5432/rideseat"
    )

    REDIS_URL: str = "redis://localhost:6379/0"
    CELERY_BROKER_URL: str = "redis://localhost:6379/1"
    CELERY_RESULT_BACKEND: str = "redis://localhost:6379/2"

    SEAT_HOLD_TTL_SECONDS: int = 600
    MAX_SEATS_PER_HOLD: int = 6

    # Geofence & WhatsApp Alerts
    PICKUP_WHATSAPP_RADIUS_KM: float = 3.0
    DEFAULT_DROPOFF_ALARM_RADIUS_KM: float = 2.0
    WHATSAPP_PROVIDER: str = "log"  # "twilio" | "meta_cloud" | "log"
    TWILIO_ACCOUNT_SID: str = ""
    TWILIO_AUTH_TOKEN: str = ""
    TWILIO_WHATSAPP_FROM: str = ""
    META_WHATSAPP_TOKEN: str = ""
    META_WHATSAPP_PHONE_NUMBER_ID: str = ""


@lru_cache
def get_settings() -> Settings:
    return Settings()
