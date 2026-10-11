from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from ..core.security import get_current_user
from ..database.database import get_db
from ..database.models import Doctor, User
from ..schemas.appointment import DoctorOut

router = APIRouter(prefix="/api/doctors", tags=["Doctors"])


@router.get("", response_model=list[DoctorOut])
def list_doctors(
    _user: User = Depends(get_current_user),  # requires auth, but doctor list isn't user-specific
    db: Session = Depends(get_db),
):
    doctors = db.query(Doctor).all()
    return [DoctorOut.from_orm_obj(d) for d in doctors]
