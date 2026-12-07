from datetime import datetime
from uuid import UUID
from typing import ClassVar

from pydantic import BaseModel, ConfigDict, Field, field_validator


class ComplaintCreate(BaseModel):
    ALLOWED_CATEGORIES: ClassVar[set[str]] = {
        "roads and potholes", "garbage and sanitation", "water supply",
        "drainage", "streetlights", "public infrastructure", "other",
    }

    @field_validator("title", "description", "address")
    @classmethod
    def strip_required_text(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("This field cannot be blank.")
        return cleaned

    @field_validator("category")
    @classmethod
    def validate_category(cls, value: str) -> str:
        cleaned = value.strip()
        if cleaned.lower() not in cls.ALLOWED_CATEGORIES:
            raise ValueError("Select a supported civic issue category.")
        return cleaned

    title: str = Field(min_length=5, max_length=160)
    description: str = Field(min_length=15, max_length=10000)
    category: str = Field(min_length=2, max_length=64)
    priority: str = Field(default="medium", pattern="^(low|medium|high|critical)$")
    address: str = Field(min_length=5, max_length=500)
    landmark: str | None = Field(default=None, max_length=240)
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)


class ComplaintRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    tracking_code: str
    title: str
    description: str
    category: str
    priority: str
    status: str
    address: str
    landmark: str | None
    latitude: float
    longitude: float
    department: str
    photo_url: str | None
    created_at: datetime
