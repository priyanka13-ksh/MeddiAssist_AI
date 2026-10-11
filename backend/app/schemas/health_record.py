import datetime

from pydantic import BaseModel, ConfigDict, Field


class HealthRecordCreate(BaseModel):
    profile_id: int | None = None
    metric_type: str = Field(pattern="^(weight|temperature|blood_pressure|heart_rate)$")
    value: str
    unit: str | None = None


class HealthRecordOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    metric_type: str
    value: str
    unit: str | None
    manually_entered: bool
    recorded_at: datetime.datetime
