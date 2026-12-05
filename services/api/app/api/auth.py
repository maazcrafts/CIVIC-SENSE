import logging
import re

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.db.session import get_db
from app.models.profile import Profile, UserRole
from app.schemas.auth import ProfileRead, ProfileSyncRequest
from app.security.supabase_auth import AuthenticatedUser, get_current_user

logger = logging.getLogger(__name__)
router = APIRouter(tags=["authentication"])
_E164_PATTERN = re.compile(r"^\+[1-9][0-9]{7,14}$")


async def _profile_response(db: AsyncSession, user_id) -> ProfileRead:
    result = await db.execute(
        select(Profile, UserRole.role)
        .join(UserRole, UserRole.user_id == Profile.id)
        .where(Profile.id == user_id)
    )
    row = result.one_or_none()
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Profile is not initialized. Complete account verification first.",
        )
    profile, role = row
    return ProfileRead(
        id=profile.id,
        email=profile.email,
        full_name=profile.full_name,
        mobile_number=profile.mobile_number,
        avatar_key=profile.avatar_key,
        role=role,
        created_at=profile.created_at,
    )


@router.get("/me", response_model=ProfileRead)
async def get_my_profile(
    user: AuthenticatedUser = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await _profile_response(db, user.id)


@router.post("/me/sync", response_model=ProfileRead)
async def sync_my_profile(
    payload: ProfileSyncRequest | None = None,
    user: AuthenticatedUser = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Idempotently materialize the verified Supabase identity in the app database.

    Profile attributes are read from the signed Supabase user_metadata claim;
    role information is never accepted from client metadata.
    """
    metadata = user.claims.get("user_metadata")
    if not isinstance(metadata, dict):
        metadata = {}

    existing = await db.get(Profile, user.id)
    if existing is not None and existing.email != user.email:
        # Supabase Auth is the source of truth for the verified email.
        existing.email = user.email

    if existing is None:
        full_name = metadata.get("full_name") or (payload.full_name if payload else None)
        mobile_number = metadata.get("mobile_number") or (payload.mobile_number if payload else None)

        if not isinstance(full_name, str) or not full_name.strip():
            logger.warning("Profile sync rejected for user_id=%s: missing full_name", user.id)
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Registration details are missing. Restart account creation.",
            )
        if not isinstance(mobile_number, str) or not _E164_PATTERN.fullmatch(mobile_number):
            logger.warning("Profile sync rejected for user_id=%s: missing or invalid mobile_number", user.id)
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="A valid mobile number is missing from the verified account.",
            )

        await db.execute(
            pg_insert(Profile)
            .values(
                id=user.id,
                email=user.email,
                full_name=full_name.strip()[:120],
                mobile_number=mobile_number,
            )
            .on_conflict_do_nothing(index_elements=[Profile.id])
        )

    await db.execute(
        pg_insert(UserRole)
        .values(user_id=user.id, role="citizen")
        .on_conflict_do_nothing(index_elements=[UserRole.user_id])
    )
    await db.commit()
    return await _profile_response(db, user.id)
