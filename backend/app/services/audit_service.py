from typing import Any
from sqlalchemy.ext.asyncio import AsyncSession
from app.models.entities import AuditLog


async def record_audit_log(
    db: AsyncSession,
    *,
    actor_user_id: str | None,
    actor_role: str,
    action: str,
    resource_type: str,
    resource_id: str,
    details: dict[str, Any] | None = None,
) -> AuditLog:
    entry = AuditLog(
        actor_user_id=actor_user_id,
        actor_role=actor_role,
        action=action,
        resource_type=resource_type,
        resource_id=resource_id,
        details_json=details or {},
    )
    db.add(entry)
    return entry
