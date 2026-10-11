import datetime

from pydantic import BaseModel, ConfigDict, Field


class SymptomAnalyzeRequest(BaseModel):
    profile_id: int | None = None  # defaults to caller's "Self" profile if omitted
    age: int = Field(ge=0, le=120)
    gender: str
    symptoms: list[str] = Field(min_length=1)
    duration: str
    severity: int = Field(ge=1, le=10)
    history_notes: str | None = None
    language: str = Field(default="en", description="Target language code (e.g. en, hi, gu, bn, mr, ta, te, kn, ml, pa, or)")


class SymptomAnalyzeResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    predicted_condition: str
    confidence: float
    risk_level: str
    symptoms: list[str]
    disclaimer: str = (
        "This application provides AI-assisted health information and screening only. "
        "It does not provide a definitive medical diagnosis. AI results may be inaccurate. "
        "Consult a qualified healthcare professional for diagnosis and treatment."
    )


class SymptomHistoryItem(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    symptoms: str
    predicted_condition: str | None
    confidence: float | None
    risk_level: str
    created_at: datetime.datetime
