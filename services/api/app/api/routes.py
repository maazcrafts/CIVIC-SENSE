import secrets
import string

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import APIError
from app.db.session import get_db
from app.models.complaint import Complaint
from app.schemas.complaint import ComplaintCreate, ComplaintRead
from app.security.supabase_auth import AuthenticatedUser, get_current_user

router = APIRouter()


def new_tracking_code() -> str:
    alphabet = string.ascii_uppercase + string.digits
    return "CS-" + "".join(secrets.choice(alphabet) for _ in range(8))


@router.post("/complaints", response_model=ComplaintRead, status_code=201)
async def create_complaint(
    payload: ComplaintCreate,
    user: AuthenticatedUser = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    complaint = Complaint(
        tracking_code=new_tracking_code(),
        reporter_id=str(user.id),
        **payload.model_dump(),
    )
    db.add(complaint)
    try:
        await db.commit()
        await db.refresh(complaint)
    except Exception:
        await db.rollback()
        raise
    return complaint


@router.get("/complaints/{tracking_code}", response_model=ComplaintRead)
async def get_complaint(
    tracking_code: str,
    user: AuthenticatedUser = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(Complaint).where(
            Complaint.tracking_code == tracking_code,
            Complaint.reporter_id == str(user.id),
        )
    )
    complaint = result.scalar_one_or_none()
    if complaint is None:
        raise APIError(
            status_code=404,
            code="COMPLAINT_NOT_FOUND",
            message="No complaint was found for the supplied tracking code.",
        )
    return complaint
