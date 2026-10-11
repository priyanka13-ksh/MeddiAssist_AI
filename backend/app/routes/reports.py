import os

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from ..core.security import get_current_user, resolve_profile
from ..database.database import get_db
from ..database.models import ImageAnalysis, Report, SymptomAssessment, User
from ..schemas.report import ReportCreate, ReportOut
from ..services.report_service import build_report_title, generate_report_pdf

router = APIRouter(prefix="/api/reports", tags=["Reports"])


def _owned_symptom_assessment(db: Session, profile_id: int, assessment_id: int) -> SymptomAssessment:
    assessment = (
        db.query(SymptomAssessment)
        .filter(SymptomAssessment.id == assessment_id, SymptomAssessment.profile_id == profile_id)
        .first()
    )
    if assessment is None:
        raise HTTPException(status_code=404, detail="Symptom assessment not found.")
    return assessment


def _owned_image_analysis(db: Session, profile_id: int, analysis_id: int) -> ImageAnalysis:
    analysis = (
        db.query(ImageAnalysis)
        .filter(ImageAnalysis.id == analysis_id, ImageAnalysis.profile_id == profile_id)
        .first()
    )
    if analysis is None:
        raise HTTPException(status_code=404, detail="Image analysis not found.")
    return analysis


@router.post("", response_model=ReportOut, status_code=201)
def create_report(
    payload: ReportCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, payload.profile_id)

    # Look up (and confirm ownership of) any linked source records BEFORE
    # creating the Report row, so a bad id 404s cleanly instead of leaving
    # an orphaned report with no file behind.
    symptom_assessment = (
        _owned_symptom_assessment(db, profile.id, payload.symptom_assessment_id)
        if payload.symptom_assessment_id is not None
        else None
    )
    image_analysis = (
        _owned_image_analysis(db, profile.id, payload.image_analysis_id)
        if payload.image_analysis_id is not None
        else None
    )

    report = Report(
        profile_id=profile.id,
        title=payload.title or build_report_title(payload.type),
        type=payload.type,
        symptom_assessment_id=payload.symptom_assessment_id,
        image_analysis_id=payload.image_analysis_id,
        file_path=None,
    )
    db.add(report)
    db.commit()
    db.refresh(report)

    # Phase 11: generate the actual PDF now that `report.id` exists (the
    # filename is report_{id}.pdf), then store its path.
    report.file_path = generate_report_pdf(
        report=report,
        profile=profile,
        symptom_assessment=symptom_assessment,
        image_analysis=image_analysis,
    )
    db.commit()
    db.refresh(report)

    return report


@router.get("", response_model=list[ReportOut])
def list_reports(
    profile_id: int | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, profile_id)
    return db.query(Report).filter(Report.profile_id == profile.id).order_by(Report.created_at.desc()).all()


@router.get("/{report_id}/download")
def download_report(
    report_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Serves the generated PDF for `report_id`. Access is restricted to
    the authenticated user's own profile(s), same pattern as the original
    X-ray / heatmap file endpoints in images.py.
    """
    report = (
        db.query(Report)
        .join(Report.profile)
        .filter(Report.id == report_id, Report.profile.has(user_id=user.id))
        .first()
    )

    if report is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Report not found.")

    # Always ensure PDF reflects the current profile name and patient info
    try:
        s_assessment = (
            db.query(SymptomAssessment).filter(SymptomAssessment.id == report.symptom_assessment_id).first()
            if report.symptom_assessment_id
            else (
                db.query(SymptomAssessment)
                .filter(SymptomAssessment.profile_id == report.profile_id)
                .order_by(SymptomAssessment.created_at.desc())
                .first() if report.type in ("Symptom", "Combined") else None
            )
        )
        i_analysis = (
            db.query(ImageAnalysis).filter(ImageAnalysis.id == report.image_analysis_id).first()
            if report.image_analysis_id
            else (
                db.query(ImageAnalysis)
                .filter(ImageAnalysis.profile_id == report.profile_id)
                .order_by(ImageAnalysis.created_at.desc())
                .first() if report.type in ("Image", "Combined") else None
            )
        )
        fresh_path = generate_report_pdf(
            report=report,
            profile=report.profile,
            symptom_assessment=s_assessment,
            image_analysis=i_analysis,
        )
        report.file_path = fresh_path
        db.commit()
    except Exception:
        pass

    if not report.file_path or not os.path.exists(report.file_path):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Report file not found.")

    return FileResponse(
        report.file_path,
        media_type="application/pdf",
        filename=f"{report.title}.pdf",
    )


@router.delete("/{report_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_report(
    report_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    report = (
        db.query(Report)
        .join(Report.profile)
        .filter(Report.id == report_id, Report.profile.has(user_id=user.id))
        .first()
    )

    if report is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Report not found.")

    if report.file_path and os.path.exists(report.file_path):
        try:
            os.remove(report.file_path)
        except Exception:
            pass

    db.delete(report)
    db.commit()
    return None
