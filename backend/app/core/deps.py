from typing import Annotated

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.security import decode_access_token
from app.models.entities import Operator, User, UserRole

bearer_scheme = HTTPBearer(auto_error=False)


async def get_current_user(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer_scheme)],
    db: Annotated[AsyncSession, Depends(get_db)],
) -> User:
    if credentials is None or not credentials.credentials:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication credentials required",
        )
    try:
        payload = decode_access_token(credentials.credentials)
    except jwt.PyJWTError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired access token",
        ) from exc

    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token payload",
        )
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    if user is None or not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User account is inactive or missing",
        )
    return user


def require_roles(*roles: UserRole):
    async def _guard(user: Annotated[User, Depends(get_current_user)]) -> User:
        if user.role not in roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Role '{user.role.value}' is not authorized for this resource",
            )
        return user

    return _guard


async def get_current_operator(
    user: Annotated[User, Depends(require_roles(UserRole.operator, UserRole.admin))],
    db: Annotated[AsyncSession, Depends(get_db)],
) -> Operator:
    result = await db.execute(
        select(Operator).where(Operator.owner_user_id == user.id)
    )
    op = result.scalar_one_or_none()
    if op is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Operator profile not found for current user",
        )
    return op


async def get_operator_or_driver_operator(
    user: Annotated[
        User, Depends(require_roles(UserRole.operator, UserRole.driver, UserRole.admin))
    ],
    db: Annotated[AsyncSession, Depends(get_db)],
) -> Operator:
    if user.role == UserRole.driver:
        if not user.operator_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Driver is not assigned to an operator",
            )
        op = (
            await db.execute(select(Operator).where(Operator.id == user.operator_id))
        ).scalar_one_or_none()
    else:
        op = (
            await db.execute(select(Operator).where(Operator.owner_user_id == user.id))
        ).scalar_one_or_none()
    if op is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Operator profile not found for current user",
        )
    return op
