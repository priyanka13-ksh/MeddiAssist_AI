from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from ..core.security import get_current_user, resolve_profile
from ..database.database import get_db
from ..database.models import Medication, User
from ..schemas.medication import MedicationCreate, MedicationOut, MedicationUpdate

router = APIRouter(prefix="/api/medications", tags=["Medications"])


@router.post("", response_model=MedicationOut, status_code=status.HTTP_201_CREATED)
def create_medication(
    payload: MedicationCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, payload.profile_id)
    med = Medication(
        profile_id=profile.id,
        name=payload.name,
        dose=payload.dose,
        time=payload.time,
        frequency=payload.frequency,
        start_date=payload.start_date,
        end_date=payload.end_date,
    )
    db.add(med)
    db.commit()
    db.refresh(med)
    return med


@router.get("", response_model=list[MedicationOut])
def list_medications(
    profile_id: int | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, profile_id)
    return (
        db.query(Medication)
        .filter(Medication.profile_id == profile.id)
        .order_by(Medication.created_at.desc())
        .all()
    )


@router.put("/{medication_id}", response_model=MedicationOut)
def update_medication(
    medication_id: int,
    payload: MedicationUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    med = (
        db.query(Medication)
        .join(Medication.profile)
        .filter(Medication.id == medication_id, Medication.profile.has(user_id=user.id))
        .first()
    )
    if med is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Medication not found.")

    update_data = payload.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(med, field, value)

    db.commit()
    db.refresh(med)
    return med


@router.delete("/{medication_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_medication(
    medication_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    med = (
        db.query(Medication)
        .join(Medication.profile)
        .filter(Medication.id == medication_id, Medication.profile.has(user_id=user.id))
        .first()
    )
    if med is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Medication not found.")
    db.delete(med)
    db.commit()
    return None
