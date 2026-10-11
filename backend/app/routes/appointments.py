from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from ..core.security import get_current_user, resolve_profile
from ..database.database import get_db
from ..database.models import Appointment, Doctor, User
from ..schemas.appointment import AppointmentCreate, AppointmentOut, AppointmentUpdate

router = APIRouter(prefix="/api/appointments", tags=["Appointments"])


def _to_out(appt: Appointment) -> AppointmentOut:
    return AppointmentOut(
        id=appt.id,
        doctor_id=appt.doctor_id,
        doctor_name=appt.doctor.name,
        doctor_specialty=appt.doctor.specialty,
        scheduled_at=appt.scheduled_at,
        status=appt.status,
        created_at=appt.created_at,
    )


def _get_owned_appointment(db: Session, user: User, appointment_id: int) -> Appointment:
    appt = (
        db.query(Appointment)
        .join(Appointment.profile)
        .filter(Appointment.id == appointment_id, Appointment.profile.has(user_id=user.id))
        .first()
    )
    if appt is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Appointment not found.")
    return appt


@router.post("", response_model=AppointmentOut, status_code=status.HTTP_201_CREATED)
def create_appointment(
    payload: AppointmentCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, payload.profile_id)

    doctor = db.query(Doctor).filter(Doctor.id == payload.doctor_id).first()
    if doctor is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Doctor not found.")

    appt = Appointment(
        profile_id=profile.id,
        doctor_id=doctor.id,
        scheduled_at=payload.scheduled_at,
        status="Upcoming",
    )
    db.add(appt)
    db.commit()
    db.refresh(appt)
    return _to_out(appt)


@router.get("", response_model=list[AppointmentOut])
def list_appointments(
    profile_id: int | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, profile_id)
    appts = (
        db.query(Appointment)
        .filter(Appointment.profile_id == profile.id)
        .order_by(Appointment.scheduled_at.desc())
        .all()
    )
    return [_to_out(a) for a in appts]


@router.put("/{appointment_id}", response_model=AppointmentOut)
def update_appointment(
    appointment_id: int,
    payload: AppointmentUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    appt = _get_owned_appointment(db, user, appointment_id)

    if payload.scheduled_at is not None:
        appt.scheduled_at = payload.scheduled_at
    if payload.status is not None:
        appt.status = payload.status

    db.commit()
    db.refresh(appt)
    return _to_out(appt)


@router.delete("/{appointment_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_appointment(
    appointment_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    appt = _get_owned_appointment(db, user, appointment_id)
    db.delete(appt)
    db.commit()
    return None
