import os
import pytest
import pytest_asyncio
from fakeredis import aioredis as fakeredis_aioredis
from httpx import ASGITransport, AsyncClient

os.environ["DATABASE_URL"] = "sqlite+aiosqlite:///./test_rideseat.db"
os.environ["SECRET_KEY"] = "test-secret-key-for-rideseat-32-chars-min"
os.environ["PAYMENT_WEBHOOK_SECRET"] = "test-payment-hmac-secret-rideseat"

from app.core.config import get_settings  # noqa: E402
from app.core.database import Base, get_engine, reset_engine  # noqa: E402
from app.core.redis_client import realtime_hub  # noqa: E402
from app.main import create_app  # noqa: E402


@pytest_asyncio.fixture(scope="function")
async def test_app():
    get_settings.cache_clear()
    reset_engine()
    if os.path.exists("test_rideseat.db"):
        os.remove("test_rideseat.db")

    fake_redis = fakeredis_aioredis.FakeRedis(decode_responses=True)
    realtime_hub.set_redis_client(fake_redis)

    engine = get_engine()
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    app = create_app()
    yield app

    await engine.dispose()
    reset_engine()
    if os.path.exists("test_rideseat.db"):
        os.remove("test_rideseat.db")


@pytest_asyncio.fixture
async def client(test_app):
    transport = ASGITransport(app=test_app)
    async with AsyncClient(transport=transport, base_url="http://testserver") as ac:
        yield ac
