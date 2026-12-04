from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict


class ProfileRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: UUID
    email: str
    full_name: str
    mobile_number: str
    avatar_key: str | None
    role: str
    created_at: datetime
