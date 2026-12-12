from datetime import datetime, timezone
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.deps import require_roles
from app.models.entities import (
    AuditLog,
    Booking,
    BookingStatus,
    Operator,
    Refund,
    RefundStatus,
    SupportTicket,
    TicketStatus,
    Trip,
    User,
    UserRole,
    Vehicle,
    VerificationStatus,
)
from app.schemas.dto import (
    AdminDashboardOut,
    AdminUserUpdateRequest,
    AuditLogOut,
    BookingOut,
    DisputeResolveRequest,
    OperatorProfileOut,
    RefundOut,
    SupportTicketOut,
    UserOut,
    VehicleOut,
    VerifyDecisionRequest,
)
from app.services.audit_service import record_audit_log
from app.services.booking_service import build_booking_out

router = APIRouter(prefix="/admin", tags=["admin"])
AdminUser = Annotated[User, Depends(require_roles(UserRole.admin))]


@router.get("/dashboard", response_model=AdminDashboardOut)
async def admin_dashboard(
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    confirmed_bookings = (
        await db.execute(
            select(Booking).where(
                Booking.status.in_(
                    [BookingStatus.confirmed, BookingStatus.checked_in, BookingStatus.completed]
                )
            )
        )
    ).scalars().all()
    gmv = sum(float(b.total_amount) for b in confirmed_bookings)
    total_bookings = (await db.execute(select(func.count(Booking.id)))).scalar_one()
    active_trips = (await db.execute(select(func.count(Trip.id)))).scalar_one()
    pending_ops = (
        await db.execute(
            select(func.count(Operator.id)).where(
                Operator.verification_status == VerificationStatus.pending
            )
        )
    ).scalar_one()
    pending_vehicles = (
        await db.execute(
            select(func.count(Vehicle.id)).where(
                Vehicle.verification_status == VerificationStatus.pending
            )
        )
    ).scalar_one()
    open_disputes = (
        await db.execute(
            select(func.count(SupportTicket.id)).where(
                SupportTicket.status.in_([TicketStatus.open, TicketStatus.in_review])
            )
        )
    ).scalar_one()
    pending_refunds = (
        await db.execute(
            select(func.count(Refund.id)).where(Refund.status == RefundStatus.pending)
        )
    ).scalar_one()

    return AdminDashboardOut(
        total_gmv=round(gmv, 2),
        total_bookings=total_bookings,
        active_trips=active_trips,
        pending_operator_verifications=pending_ops,
        pending_vehicle_verifications=pending_vehicles,
        open_disputes=open_disputes,
        pending_refunds=pending_refunds,
    )


@router.get("/operators", response_model=list[OperatorProfileOut])
async def list_operators(
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
    status: str | None = Query(default=None),
):
    stmt = select(Operator).order_by(Operator.created_at.desc())
    if status:
        stmt = stmt.where(Operator.verification_status == VerificationStatus(status))
    rows = (await db.execute(stmt)).scalars().all()
    return [OperatorProfileOut.model_validate(o) for o in rows]


@router.post("/operators/{operator_id}/verify", response_model=OperatorProfileOut)
async def verify_operator(
    operator_id: str,
    payload: VerifyDecisionRequest,
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    op = (
        await db.execute(select(Operator).where(Operator.id == operator_id))
    ).scalar_one_or_none()
    if op is None:
        raise HTTPException(status_code=404, detail="Operator not found")
    op.verification_status = VerificationStatus(payload.status)
    op.verification_notes = payload.notes
    if op.verification_status == VerificationStatus.verified:
        op.verified_at = datetime.now(timezone.utc)

    await record_audit_log(
        db,
        actor_user_id=admin.id,
        actor_role="admin",
        action=f"operator_{payload.status}",
        resource_type="operator",
        resource_id=op.id,
        details={"notes": payload.notes},
    )
    await db.commit()
    await db.refresh(op)
    return OperatorProfileOut.model_validate(op)


@router.get("/vehicles", response_model=list[VehicleOut])
async def list_vehicles(
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
    status: str | None = Query(default=None),
):
    stmt = select(Vehicle).order_by(Vehicle.created_at.desc())
    if status:
        stmt = stmt.where(Vehicle.verification_status == VerificationStatus(status))
    rows = (await db.execute(stmt)).scalars().all()
    return [VehicleOut.model_validate(v) for v in rows]


@router.post("/vehicles/{vehicle_id}/verify", response_model=VehicleOut)
async def verify_vehicle(
    vehicle_id: str,
    payload: VerifyDecisionRequest,
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    vehicle = (
        await db.execute(select(Vehicle).where(Vehicle.id == vehicle_id))
    ).scalar_one_or_none()
    if vehicle is None:
        raise HTTPException(status_code=404, detail="Vehicle not found")
    vehicle.verification_status = VerificationStatus(payload.status)

    await record_audit_log(
        db,
        actor_user_id=admin.id,
        actor_role="admin",
        action=f"vehicle_{payload.status}",
        resource_type="vehicle",
        resource_id=vehicle.id,
    )
    await db.commit()
    await db.refresh(vehicle)
    return VehicleOut.model_validate(vehicle)


@router.get("/users", response_model=list[UserOut])
async def list_users(
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    rows = (
        await db.execute(select(User).order_by(User.created_at.desc()))
    ).scalars().all()
    return [
        UserOut(
            id=u.id,
            email=u.email,
            full_name=u.full_name,
            phone=u.phone,
            role=u.role.value,
            is_active=u.is_active,
            created_at=u.created_at,
        )
        for u in rows
    ]


@router.patch("/users/{user_id}", response_model=UserOut)
async def update_user_status(
    user_id: str,
    payload: AdminUserUpdateRequest,
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    user = (await db.execute(select(User).where(User.id == user_id))).scalar_one_or_none()
    if user is None:
        raise HTTPException(status_code=404, detail="User not found")
    user.is_active = payload.is_active
    await record_audit_log(
        db,
        actor_user_id=admin.id,
        actor_role="admin",
        action="user_status_changed",
        resource_type="user",
        resource_id=user.id,
        details={"is_active": payload.is_active},
    )
    await db.commit()
    return UserOut(
        id=user.id,
        email=user.email,
        full_name=user.full_name,
        phone=user.phone,
        role=user.role.value,
        is_active=user.is_active,
        created_at=user.created_at,
    )


@router.get("/bookings", response_model=list[BookingOut])
async def list_bookings(
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    rows = (
        await db.execute(select(Booking).order_by(Booking.created_at.desc()).limit(50))
    ).scalars().all()
    return [await build_booking_out(db, b.id) for b in rows]


@router.post("/refunds/{refund_id}/process", response_model=RefundOut)
async def process_refund(
    refund_id: str,
    payload: VerifyDecisionRequest,
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    refund = (
        await db.execute(select(Refund).where(Refund.id == refund_id))
    ).scalar_one_or_none()
    if refund is None:
        raise HTTPException(status_code=404, detail="Refund not found")
    refund.status = RefundStatus(payload.status)
    refund.processed_by_admin_id = admin.id
    refund.processed_at = datetime.now(timezone.utc)
    await record_audit_log(
        db,
        actor_user_id=admin.id,
        actor_role="admin",
        action=f"refund_{payload.status}",
        resource_type="refund",
        resource_id=refund.id,
    )
    await db.commit()
    await db.refresh(refund)
    return RefundOut.model_validate(refund)


@router.get("/disputes", response_model=list[SupportTicketOut])
async def list_disputes(
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    rows = (
        await db.execute(select(SupportTicket).order_by(SupportTicket.created_at.desc()))
    ).scalars().all()
    return [SupportTicketOut.model_validate(r) for r in rows]


@router.patch("/disputes/{ticket_id}", response_model=SupportTicketOut)
async def resolve_dispute(
    ticket_id: str,
    payload: DisputeResolveRequest,
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    ticket = (
        await db.execute(select(SupportTicket).where(SupportTicket.id == ticket_id))
    ).scalar_one_or_none()
    if ticket is None:
        raise HTTPException(status_code=404, detail="Ticket not found")
    ticket.status = TicketStatus(payload.status)
    ticket.resolution_notes = payload.resolution_notes
    ticket.assigned_admin_id = admin.id
    await record_audit_log(
        db,
        actor_user_id=admin.id,
        actor_role="admin",
        action="dispute_updated",
        resource_type="support_ticket",
        resource_id=ticket.id,
        details={"status": payload.status},
    )
    await db.commit()
    await db.refresh(ticket)
    return SupportTicketOut.model_validate(ticket)


@router.get("/audit-logs", response_model=list[AuditLogOut])
async def list_audit_logs(
    admin: AdminUser,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    rows = (
        await db.execute(select(AuditLog).order_by(AuditLog.created_at.desc()).limit(100))
    ).scalars().all()
    return [AuditLogOut.model_validate(r) for r in rows]
