import datetime

from pydantic import BaseModel, ConfigDict


class ImageAnalyzeResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    prediction: str
    confidence: float
    risk_level: str
    image_url: str
    heatmap_url: str | None = None
    disclaimer: str = (
        "This application provides AI-assisted health information and screening only. "
        "It does not provide a definitive medical diagnosis. AI results may be inaccurate. "
        "Consult a qualified healthcare professional for diagnosis and treatment."
    )
    gradcam_note: str = (
        "Highlighted regions represent areas that influenced the AI model's prediction. "
        "They do not prove that disease is present."
    )


class ImageHistoryItem(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    prediction: str | None
    confidence: float | None
    risk_level: str
    image_path: str
    created_at: datetime.datetime
