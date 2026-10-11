from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from ..core.security import get_current_user, resolve_profile
from ..database.database import get_db
from ..database.models import HealthRecord, User
from ..schemas.health_record import HealthRecordCreate, HealthRecordOut

router = APIRouter(prefix="/api/health-records", tags=["Health Records"])


@router.post("", response_model=HealthRecordOut, status_code=201)
def create_health_record(
    payload: HealthRecordCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, payload.profile_id)
    record = HealthRecord(
        profile_id=profile.id,
        metric_type=payload.metric_type,
        value=payload.value,
        unit=payload.unit,
        manually_entered=True,
    )
    db.add(record)
    db.commit()
    db.refresh(record)
    return record


@router.get("", response_model=list[HealthRecordOut])
def list_health_records(
    profile_id: int | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(db, user, profile_id)
    return (
        db.query(HealthRecord)
        .filter(HealthRecord.profile_id == profile.id)
        .order_by(HealthRecord.recorded_at.desc())
        .all()
    )
