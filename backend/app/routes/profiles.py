from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from ..core.security import get_current_user, get_default_profile
from ..database.database import get_db
from ..database.models import ImageAnalysis, Profile, Report, SymptomAssessment, User
from ..schemas.profile import ProfileCreate, ProfileOut, ProfileUpdate
from ..services.report_service import generate_report_pdf

router = APIRouter(prefix="/api/profiles", tags=["Profiles"])


@router.get("", response_model=list[ProfileOut])
def list_profiles(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return (
        db.query(Profile)
        .filter(Profile.user_id == user.id)
        .order_by(Profile.created_at.asc())  # "Self" first (created on signup), family members after
        .all()
    )


@router.post("", response_model=ProfileOut, status_code=status.HTTP_201_CREATED)
def create_profile(
    payload: ProfileCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = Profile(user_id=user.id, name=payload.name, relation=payload.relation)
    db.add(profile)
    db.commit()
    db.refresh(profile)
    return profile


@router.put("/{profile_id}", response_model=ProfileOut)
def update_profile(
    profile_id: int,
    payload: ProfileUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if profile_id == 0:
        profile = get_default_profile(db, user)
    else:
        profile = (
            db.query(Profile)
            .filter(Profile.id == profile_id, Profile.user_id == user.id)
            .first()
        )

    if profile is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found.")

    if payload.name is not None and payload.name.strip():
        new_name = payload.name.strip()
        profile.name = new_name
        if profile.relation == "Self":
            user.name = new_name

        # Regenerate any existing reports for this profile so their PDFs reflect the new name immediately
        reports = db.query(Report).filter(Report.profile_id == profile.id).all()
        for r in reports:
            try:
                s_assessment = (
                    db.query(SymptomAssessment).filter(SymptomAssessment.id == r.symptom_assessment_id).first()
                    if r.symptom_assessment_id
                    else (
                        db.query(SymptomAssessment)
                        .filter(SymptomAssessment.profile_id == profile.id)
                        .order_by(SymptomAssessment.created_at.desc())
                        .first() if r.type in ("Symptom", "Combined") else None
                    )
                )
                i_analysis = (
                    db.query(ImageAnalysis).filter(ImageAnalysis.id == r.image_analysis_id).first()
                    if r.image_analysis_id
                    else (
                        db.query(ImageAnalysis)
                        .filter(ImageAnalysis.profile_id == profile.id)
                        .order_by(ImageAnalysis.created_at.desc())
                        .first() if r.type in ("Image", "Combined") else None
                    )
                )
                r.file_path = generate_report_pdf(
                    report=r,
                    profile=profile,
                    symptom_assessment=s_assessment,
                    image_analysis=i_analysis,
                )
            except Exception:
                pass

    if payload.relation is not None and payload.relation.strip():
        if profile.relation != "Self":
            profile.relation = payload.relation.strip()

    db.commit()
    db.refresh(profile)
    return profile


@router.delete("/{profile_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_profile(
    profile_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = (
        db.query(Profile)
        .filter(Profile.id == profile_id, Profile.user_id == user.id)
        .first()
    )

    if profile is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found.")

    if profile.relation == "Self":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="The Self profile can't be deleted.",
        )

    # Cascades to every assessment/appointment/medication/report this
    # profile owns (see Profile's relationship definitions) — irreversible.
    db.delete(profile)
    db.commit()
    return None
