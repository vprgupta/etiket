import asyncio
import json
from collections import defaultdict
from typing import Any

from fastapi import WebSocket
from redis.asyncio import Redis
from app.core.config import get_settings


class RealtimeHub:
    """Coordinates Redis Pub/Sub & local WebSocket fan-out for seat maps and GPS tracking."""

    def __init__(self) -> None:
        self._redis: Redis | None = None
        self._connections: dict[str, set[WebSocket]] = defaultdict(set)
        self._lock = asyncio.Lock()

    async def get_redis(self) -> Redis | None:
        if self._redis is not None:
            return self._redis
        settings = get_settings()
        try:
            client = Redis.from_url(settings.REDIS_URL, decode_responses=True)
            await client.ping()
            self._redis = client
            return self._redis
        except Exception:
            return None

    def set_redis_client(self, client: Redis) -> None:
        self._redis = client

    async def cache_hold_hint(
        self, trip_id: str, seat_codes: list[str], hold_id: str, ttl_seconds: int
    ) -> None:
        redis = await self.get_redis()
        if redis is None:
            return
        try:
            pipe = redis.pipeline()
            for code in seat_codes:
                pipe.setex(f"hold:{trip_id}:{code}", ttl_seconds, hold_id)
            await pipe.execute()
        except Exception:
            pass

    async def clear_hold_hint(self, trip_id: str, seat_codes: list[str]) -> None:
        redis = await self.get_redis()
        if redis is None:
            return
        try:
            keys = [f"hold:{trip_id}:{code}" for code in seat_codes]
            if keys:
                await redis.delete(*keys)
        except Exception:
            pass

    async def connect(self, channel: str, websocket: WebSocket) -> None:
        await websocket.accept()
        async with self._lock:
            self._connections[channel].add(websocket)

    async def disconnect(self, channel: str, websocket: WebSocket) -> None:
        async with self._lock:
            self._connections[channel].discard(websocket)

    async def publish(self, channel: str, payload: dict[str, Any]) -> None:
        message = json.dumps(payload)
        redis = await self.get_redis()
        if redis is not None:
            try:
                await redis.publish(channel, message)
            except Exception:
                pass

        async with self._lock:
            sockets = list(self._connections.get(channel, ()))
        for ws in sockets:
            try:
                await ws.send_text(message)
            except Exception:
                await self.disconnect(channel, ws)


realtime_hub = RealtimeHub()
