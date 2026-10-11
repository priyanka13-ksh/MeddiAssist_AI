import datetime

from pydantic import BaseModel, ConfigDict, Field


class ChatRequest(BaseModel):
    profile_id: int | None = None
    session_id: int | None = None  # omit to start a new session
    message: str = Field(min_length=1, max_length=2000)
    language: str = Field(default="en", description="Target language code (e.g. en, hi, gu, bn, mr, ta, te, kn, ml, pa, or)")


class ChatMessageOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    sender: str
    text: str
    created_at: datetime.datetime


class ChatResponse(BaseModel):
    session_id: int
    reply: ChatMessageOut


class ChatHistoryResponse(BaseModel):
    session_id: int
    messages: list[ChatMessageOut]
