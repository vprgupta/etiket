from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1 import (
    admin_routes,
    auth_routes,
    booking_routes,
    operator_routes,
    public_trips_routes,
    ws_routes,
)
from app.core.config import get_settings
from app.core.database import Base, get_engine


@asynccontextmanager
async def lifespan(_: FastAPI):
    engine = get_engine()
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    yield


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(
        title=settings.APP_NAME,
        version="1.0.0",
        description="API-only Python + FastAPI backend for RideSeat mobile applications.",
        lifespan=lifespan,
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    @app.get("/health", tags=["health"])
    async def health():
        return {"status": "ok", "service": "rideseat-api"}

    app.include_router(auth_routes.router, prefix=settings.API_V1_PREFIX)
    app.include_router(public_trips_routes.router, prefix=settings.API_V1_PREFIX)
    app.include_router(booking_routes.router, prefix=settings.API_V1_PREFIX)
    app.include_router(operator_routes.router, prefix=settings.API_V1_PREFIX)
    app.include_router(admin_routes.router, prefix=settings.API_V1_PREFIX)
    app.include_router(ws_routes.router)
    return app


app = create_app()
