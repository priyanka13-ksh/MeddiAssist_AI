import datetime

from pydantic import BaseModel, ConfigDict, Field


class DoctorOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    specialty: str
    rating: float
    bio: str | None
    available_slots: list[str]
    is_demo: bool

    @classmethod
    def from_orm_obj(cls, obj) -> "DoctorOut":
        return cls(
            id=obj.id,
            name=obj.name,
            specialty=obj.specialty,
            rating=obj.rating,
            bio=obj.bio,
            available_slots=[s for s in (obj.available_slots or "").split(",") if s],
            is_demo=obj.is_demo,
        )


class AppointmentCreate(BaseModel):
    profile_id: int | None = None
    doctor_id: int
    scheduled_at: datetime.datetime


class AppointmentUpdate(BaseModel):
    scheduled_at: datetime.datetime | None = None
    status: str | None = Field(default=None, pattern="^(Upcoming|Completed|Cancelled)$")


class AppointmentOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    doctor_id: int
    doctor_name: str
    doctor_specialty: str
    scheduled_at: datetime.datetime
    status: str
    created_at: datetime.datetime
