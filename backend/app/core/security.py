import hashlib
import hmac
import secrets
from datetime import datetime, timedelta, timezone
from typing import Any

import bcrypt
import jwt
from app.core.config import get_settings


def hash_password(password: str) -> str:
    salt = bcrypt.gensalt()
    return bcrypt.hashpw(password.encode("utf-8"), salt).decode("utf-8")


def verify_password(password: str, password_hash: str) -> bool:
    return bcrypt.checkpw(password.encode("utf-8"), password_hash.encode("utf-8"))


def hash_token(raw_token: str) -> str:
    return hashlib.sha256(raw_token.encode("utf-8")).hexdigest()


def create_access_token(subject: str, role: str) -> str:
    settings = get_settings()
    now = datetime.now(timezone.utc)
    payload: dict[str, Any] = {
        "sub": subject,
        "role": role,
        "type": "access",
        "iat": int(now.timestamp()),
        "exp": int(
            (now + timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)).timestamp()
        ),
    }
    return jwt.encode(payload, settings.SECRET_KEY, algorithm="HS256")


def create_refresh_token() -> str:
    return secrets.token_urlsafe(48)


def decode_access_token(token: str) -> dict[str, Any]:
    settings = get_settings()
    return jwt.decode(token, settings.SECRET_KEY, algorithms=["HS256"])


def sign_payment_challenge(payment_id: str, provider_intent_id: str, amount: str) -> str:
    settings = get_settings()
    msg = f"{payment_id}:{provider_intent_id}:{amount}".encode("utf-8")
    return hmac.new(
        settings.PAYMENT_WEBHOOK_SECRET.encode("utf-8"),
        msg,
        hashlib.sha256,
    ).hexdigest()


def verify_payment_signature(
    payment_id: str, provider_intent_id: str, amount: str, signature: str
) -> bool:
    expected = sign_payment_challenge(payment_id, provider_intent_id, amount)
    return hmac.compare_digest(expected, signature)


def generate_qr_token(booking_ref: str, trip_id: str) -> str:
    settings = get_settings()
    raw = f"{booking_ref}:{trip_id}".encode("utf-8")
    sig = hmac.new(
        settings.SECRET_KEY.encode("utf-8"), raw, hashlib.sha256
    ).hexdigest()[:16]
    return f"RS-{booking_ref}-{sig.upper()}"
