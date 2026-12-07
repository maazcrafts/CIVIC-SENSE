from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class ComplaintCreate(BaseModel):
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
