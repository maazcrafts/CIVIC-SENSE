import secrets
import string
from datetime import datetime, timezone
from pathlib import Path
from uuid import uuid4

from fastapi import APIRouter, Depends, File, Form, UploadFile, status
from fastapi.responses import FileResponse
from sqlalchemy import select
from pydantic import ValidationError
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.exceptions import APIError
from app.db.session import get_db
from app.models.complaint import Complaint, ComplaintStatus
from app.schemas.complaint import ComplaintCreate, ComplaintRead
from app.security.supabase_auth import AuthenticatedUser, get_current_user

router = APIRouter(tags=["complaints"])

DEPARTMENT_BY_CATEGORY = {
    "roads and potholes": "Roads & Traffic Engineering Department",
    "garbage and sanitation": "Solid Waste & Sanitation Department",
    "water supply": "Municipal Water Works Division",
    "drainage": "Stormwater & Drainage Department",
    "streetlights": "Street Lighting & Electrical Department",
    "public infrastructure": "Public Works Department",
    "other": "General Municipal Grievance Cell",
}
ALLOWED_PHOTO_TYPES = {"image/jpeg": ".jpg", "image/png": ".png", "image/webp": ".webp"}
PHOTO_SIGNATURES = {
    "image/jpeg": lambda data: data.startswith(b"\xff\xd8\xff"),
    "image/png": lambda data: data.startswith(b"\x89PNG\r\n\x1a\n"),
    "image/webp": lambda data: len(data) >= 12 and data[:4] == b"RIFF" and data[8:12] == b"WEBP",
}


def new_tracking_code() -> str:
    alphabet = string.ascii_uppercase + string.digits
    suffix = "".join(secrets.choice(alphabet) for _ in range(8))
    return f"CIV-{datetime.now(timezone.utc).year}-{suffix}"


def department_for(category: str) -> str:
    return DEPARTMENT_BY_CATEGORY.get(category.strip().lower(), DEPARTMENT_BY_CATEGORY["other"])


async def _save_photo(photo: UploadFile | None) -> tuple[str | None, str | None, str | None]:
    if photo is None:
        return None, None, None
    content_type = (photo.content_type or "").lower()
    extension = ALLOWED_PHOTO_TYPES.get(content_type)
    if extension is None:
        raise APIError(415, "UNSUPPORTED_PHOTO_TYPE", "Upload a JPEG, PNG, or WebP photograph.")
    data = await photo.read(settings.max_photo_size_mb * 1024 * 1024 + 1)
    if not data:
        raise APIError(400, "EMPTY_PHOTO", "The selected photograph is empty.")
    if len(data) > settings.max_photo_size_mb * 1024 * 1024:
        raise APIError(413, "PHOTO_TOO_LARGE", f"Photographs must be {settings.max_photo_size_mb} MB or smaller.")
    if not PHOTO_SIGNATURES[content_type](data):
        raise APIError(415, "INVALID_PHOTO_CONTENT", "The uploaded file does not match its image type.")
    key = f"{uuid4().hex}{extension}"
    directory = Path(settings.upload_dir).resolve()
    directory.mkdir(parents=True, exist_ok=True)
    (directory / key).write_bytes(data)
    safe_name = Path(photo.filename or f"evidence{extension}").name[:180]
    return key, safe_name, content_type


def _photo_path(key: str) -> Path:
    directory = Path(settings.upload_dir).resolve()
    if Path(key).name != key or key in {".", ".."}:
        raise APIError(404, "PHOTO_NOT_FOUND", "The requested photograph was not found.")
    path = (directory / key).resolve()
    if path.parent != directory:
        raise APIError(404, "PHOTO_NOT_FOUND", "The requested photograph was not found.")
    return path


@router.post("/complaints", response_model=ComplaintRead, status_code=status.HTTP_201_CREATED)
async def create_complaint(
    title: str = Form(..., min_length=5, max_length=160),
    description: str = Form(..., min_length=15, max_length=10000),
    category: str = Form(..., min_length=2, max_length=64),
    priority: str = Form("medium", pattern="^(low|medium|high|critical)$"),
    address: str = Form(..., min_length=5, max_length=500),
    landmark: str | None = Form(None, max_length=240),
    latitude: float = Form(..., ge=-90, le=90),
    longitude: float = Form(..., ge=-180, le=180),
    photo: UploadFile | None = File(None),
    user: AuthenticatedUser = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    try:
        payload = ComplaintCreate(
            title=title.strip(), description=description.strip(), category=category.strip(),
            priority=priority, address=address.strip(),
            landmark=landmark.strip() if landmark else None, latitude=latitude, longitude=longitude,
        )
    except ValidationError as exc:
        details = [
            {"field": ".".join(str(part) for part in item.get("loc", ())), "message": item.get("msg", "Invalid value.")}
            for item in exc.errors()
        ]
        raise APIError(422, "VALIDATION_ERROR", "Please check the complaint details and try again.", details) from exc
    photo_key = photo_name = photo_content_type = None
    try:
        photo_key, photo_name, photo_content_type = await _save_photo(photo)
        complaint = Complaint(
            tracking_code=new_tracking_code(), reporter_id=str(user.id),
            title=payload.title, description=payload.description, category=payload.category,
            priority=payload.priority, status=ComplaintStatus.submitted,
            address=payload.address, landmark=payload.landmark,
            latitude=payload.latitude, longitude=payload.longitude,
            department=department_for(payload.category), photo_key=photo_key,
            photo_name=photo_name, photo_content_type=photo_content_type,
        )
        db.add(complaint)
        await db.commit()
        await db.refresh(complaint)
        return complaint
    except IntegrityError:
        await db.rollback()
        if photo_key:
            _photo_path(photo_key).unlink(missing_ok=True)
        raise APIError(409, "TRACKING_CODE_CONFLICT", "Could not reserve a tracking ID. Please submit again.")
    except Exception:
        await db.rollback()
        if photo_key:
            _photo_path(photo_key).unlink(missing_ok=True)
        raise
    finally:
        if photo is not None:
            await photo.close()


@router.get("/complaints", response_model=list[ComplaintRead])
async def list_my_complaints(
    user: AuthenticatedUser = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(select(Complaint).where(
        Complaint.reporter_id == str(user.id)
    ).order_by(Complaint.created_at.desc()).limit(100))
    return list(result.scalars().all())


@router.get("/complaints/{tracking_code}", response_model=ComplaintRead)
async def get_complaint(
    tracking_code: str,
    user: AuthenticatedUser = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(select(Complaint).where(
        Complaint.tracking_code == tracking_code,
        Complaint.reporter_id == str(user.id),
    ))
    complaint = result.scalar_one_or_none()
    if complaint is None:
        raise APIError(404, "COMPLAINT_NOT_FOUND", "No complaint was found for the supplied tracking code.")
    return complaint


@router.get("/complaints/{tracking_code}/photo")
async def get_complaint_photo(
    tracking_code: str,
    user: AuthenticatedUser = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(select(Complaint).where(
        Complaint.tracking_code == tracking_code,
        Complaint.reporter_id == str(user.id),
    ))
    complaint = result.scalar_one_or_none()
    if complaint is None or not complaint.photo_key:
        raise APIError(404, "PHOTO_NOT_FOUND", "No photograph is available for this complaint.")
    path = _photo_path(complaint.photo_key)
    if not path.is_file():
        raise APIError(404, "PHOTO_NOT_FOUND", "The stored photograph is unavailable.")
    return FileResponse(path, media_type=complaint.photo_content_type, filename=complaint.photo_name)
