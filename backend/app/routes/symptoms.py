from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from ..core.security import get_current_user, resolve_profile
from ..database.database import get_db
from ..database.models import SymptomAssessment, User
from ..schemas.symptom import SymptomAnalyzeRequest, SymptomAnalyzeResponse, SymptomHistoryItem
from ..services.symptom_service import analyze_symptoms

router = APIRouter(prefix="/api/symptoms", tags=["Symptoms"])


@router.post("/analyze", response_model=SymptomAnalyzeResponse)
def analyze(
    payload: SymptomAnalyzeRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, payload.profile_id)

    result = analyze_symptoms(symptoms=payload.symptoms, severity=payload.severity)

    assessment = SymptomAssessment(
        profile_id=profile.id,
        age=payload.age,
        gender=payload.gender,
        symptoms=",".join(payload.symptoms),
        duration=payload.duration,
        severity=payload.severity,
        history_notes=payload.history_notes,
        predicted_condition=result["predicted_condition"],
        confidence=result["confidence"],
        risk_level=result["risk_level"],
    )
    db.add(assessment)
    db.commit()
    db.refresh(assessment)

    return SymptomAnalyzeResponse(
        id=assessment.id,
        predicted_condition=assessment.predicted_condition,
        confidence=assessment.confidence,
        risk_level=assessment.risk_level,
        symptoms=payload.symptoms,
    )


@router.get("/history", response_model=list[SymptomHistoryItem])
def history(
    profile_id: int | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, profile_id)
    return (
        db.query(SymptomAssessment)
        .filter(SymptomAssessment.profile_id == profile.id)
        .order_by(SymptomAssessment.created_at.desc())
        .all()
    )
