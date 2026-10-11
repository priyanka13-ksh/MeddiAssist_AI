import datetime

from pydantic import BaseModel, ConfigDict


class MedicationCreate(BaseModel):
    profile_id: int | None = None
    name: str
    dose: str | None = None
    time: str | None = None
    frequency: str | None = None
    start_date: datetime.datetime | None = None
    end_date: datetime.datetime | None = None


class MedicationUpdate(BaseModel):
    name: str | None = None
    dose: str | None = None
    time: str | None = None
    frequency: str | None = None
    start_date: datetime.datetime | None = None
    end_date: datetime.datetime | None = None


class MedicationOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    dose: str | None
    time: str | None
    frequency: str | None
    start_date: datetime.datetime | None
    end_date: datetime.datetime | None
    created_at: datetime.datetime
