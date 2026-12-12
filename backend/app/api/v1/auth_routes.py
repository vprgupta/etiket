from datetime import datetime, timedelta, timezone
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.database import get_db
from app.core.deps import get_current_user
from app.core.security import (
    create_access_token,
    create_refresh_token,
    hash_password,
    hash_token,
    verify_password,
)
from app.models.entities import Operator, RefreshToken, User, UserRole, VerificationStatus
from app.schemas.dto import (
    AuthSessionOut,
    LoginRequest,
    RefreshRequest,
    RegisterRequest,
    UserOut,
    UserUpdateRequest,
)
from app.services.audit_service import record_audit_log

router = APIRouter(tags=["auth", "users"])


async def _issue_session(db: AsyncSession, user: User) -> AuthSessionOut:
    settings = get_settings()
    access = create_access_token(user.id, user.role.value)
    raw_refresh = create_refresh_token()
    rt = RefreshToken(
        user_id=user.id,
        token_hash=hash_token(raw_refresh),
        expires_at=datetime.now(timezone.utc)
        + timedelta(days=settings.REFRESH_TOKEN_EXPIRE_DAYS),
    )
    db.add(rt)
    await db.commit()
    return AuthSessionOut(
        access_token=access,
        refresh_token=raw_refresh,
        user=UserOut(
            id=user.id,
            email=user.email,
            full_name=user.full_name,
            phone=user.phone,
            role=user.role.value,
            is_active=user.is_active,
            created_at=user.created_at,
        ),
    )


@router.post("/auth/register", response_model=AuthSessionOut, status_code=201)
async def register(
    payload: RegisterRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    existing = (
        await db.execute(select(User).where(User.email == payload.email.lower()))
    ).scalar_one_or_none()
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists",
        )

    requested_role = payload.role.lower()
    if requested_role not in ("passenger", "operator"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Self-registration is restricted to passenger or operator accounts",
        )

    role = UserRole(requested_role)
    user = User(
        email=payload.email.lower(),
        phone=payload.phone,
        full_name=payload.full_name,
        password_hash=hash_password(payload.password),
        role=role,
        is_active=True,
    )
    db.add(user)
    await db.flush()

    if role == UserRole.operator:
        if not payload.company_name or not payload.registration_number:
            raise HTTPException(
                status_code=400,
                detail="Operator registration requires company_name and registration_number",
            )
        op = Operator(
            owner_user_id=user.id,
            company_name=payload.company_name,
            registration_number=payload.registration_number,
            contact_email=user.email,
            contact_phone=user.phone or "N/A",
            verification_status=VerificationStatus.pending,
        )
        db.add(op)

    await record_audit_log(
        db,
        actor_user_id=user.id,
        actor_role=role.value,
        action="user_registered",
        resource_type="user",
        resource_id=user.id,
    )
    return await _issue_session(db, user)


@router.post("/auth/login", response_model=AuthSessionOut)
async def login(
    payload: LoginRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    user = (
        await db.execute(select(User).where(User.email == payload.email.lower()))
    ).scalar_one_or_none()
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
        )
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Account is deactivated",
        )
    return await _issue_session(db, user)


@router.post("/auth/refresh", response_model=AuthSessionOut)
async def refresh_token(
    payload: RefreshRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    token_hash = hash_token(payload.refresh_token)
    rt = (
        await db.execute(
            select(RefreshToken).where(RefreshToken.token_hash == token_hash)
        )
    ).scalar_one_or_none()
    if rt is None or rt.revoked_at is not None:
        raise HTTPException(status_code=401, detail="Invalid refresh token")
    exp = (
        rt.expires_at
        if rt.expires_at.tzinfo
        else rt.expires_at.replace(tzinfo=timezone.utc)
    )
    if exp <= datetime.now(timezone.utc):
        raise HTTPException(status_code=401, detail="Refresh token expired")

    rt.revoked_at = datetime.now(timezone.utc)
    user = (await db.execute(select(User).where(User.id == rt.user_id))).scalar_one()
    return await _issue_session(db, user)


@router.post("/auth/logout")
async def logout(
    payload: RefreshRequest,
    db: Annotated[AsyncSession, Depends(get_db)],
):
    rt = (
        await db.execute(
            select(RefreshToken).where(
                RefreshToken.token_hash == hash_token(payload.refresh_token)
            )
        )
    ).scalar_one_or_none()
    if rt is not None:
        rt.revoked_at = datetime.now(timezone.utc)
        await db.commit()
    return {"status": "logged_out"}


@router.get("/users/me", response_model=UserOut)
async def get_me(user: Annotated[User, Depends(get_current_user)]):
    return UserOut(
        id=user.id,
        email=user.email,
        full_name=user.full_name,
        phone=user.phone,
        role=user.role.value,
        is_active=user.is_active,
        created_at=user.created_at,
    )


@router.patch("/users/me", response_model=UserOut)
async def update_me(
    payload: UserUpdateRequest,
    user: Annotated[User, Depends(get_current_user)],
    db: Annotated[AsyncSession, Depends(get_db)],
):
    if payload.full_name is not None:
        user.full_name = payload.full_name
    if payload.phone is not None:
        user.phone = payload.phone
    await db.commit()
    await db.refresh(user)
    return UserOut(
        id=user.id,
        email=user.email,
        full_name=user.full_name,
        phone=user.phone,
        role=user.role.value,
        is_active=user.is_active,
        created_at=user.created_at,
    )
