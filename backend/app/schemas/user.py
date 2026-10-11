import datetime

from pydantic import BaseModel, ConfigDict


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    firebase_uid: str
    email: str
    name: str | None = None
    email_verified: bool
    created_at: datetime.datetime


class ProfileOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    relation: str
    created_at: datetime.datetime


class ProfileCreate(BaseModel):
    name: str
    relation: str = "Other"  # Self is reserved for the auto-created default profile


class AuthVerifyResponse(BaseModel):
    user: UserOut
    default_profile: ProfileOut
