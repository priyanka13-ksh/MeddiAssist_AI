import datetime

from pydantic import BaseModel, ConfigDict, Field


class ReportCreate(BaseModel):
    profile_id: int | None = None
    # Optional — falls back to build_report_title(type) in the route when
    # omitted, e.g. "Symptom Assessment Report".
    title: str | None = None
    type: str = Field(pattern="^(Symptom|Image|Combined)$")
    # Optional links to the source records this report summarizes.
    # Phase 11: when given, these are rendered into the generated PDF.
    symptom_assessment_id: int | None = None
    image_analysis_id: int | None = None


class ReportOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    title: str
    type: str
    file_path: str | None
    created_at: datetime.datetime
