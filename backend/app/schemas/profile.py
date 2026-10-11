import datetime

from pydantic import BaseModel, ConfigDict, Field


class ProfileCreate(BaseModel):
    name: str
    # "Self" is reserved for the one profile auto-created per user on
    # first login (see get_default_profile in core/security.py) — this
    # endpoint is for adding family members alongside it.
    relation: str = Field(pattern="^(Spouse|Parent|Child|Sibling|Grandparent|Other)$")


class ProfileUpdate(BaseModel):
    name: str | None = None
    relation: str | None = None


class ProfileOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    relation: str
    created_at: datetime.datetime
