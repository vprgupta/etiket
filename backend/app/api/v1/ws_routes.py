from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from app.core.redis_client import realtime_hub

router = APIRouter(tags=["websockets"])


@router.websocket("/ws/trips/{trip_id}/seats")
async def ws_trip_seats(websocket: WebSocket, trip_id: str):
    channel = f"trip:{trip_id}:seats"
    await realtime_hub.connect(channel, websocket)
    try:
        while True:
            await websocket.receive_text()
    except WebSocketDisconnect:
        await realtime_hub.disconnect(channel, websocket)


@router.websocket("/ws/trips/{trip_id}/tracking")
async def ws_trip_tracking(websocket: WebSocket, trip_id: str):
    channel = f"trip:{trip_id}:tracking"
    await realtime_hub.connect(channel, websocket)
    try:
        while True:
            await websocket.receive_text()
    except WebSocketDisconnect:
        await realtime_hub.disconnect(channel, websocket)
