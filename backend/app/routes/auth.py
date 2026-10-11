from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from ..core.security import get_current_user, get_default_profile
from ..database.database import get_db
from ..database.models import User
from ..schemas.user import AuthVerifyResponse

router = APIRouter(prefix="/api/auth", tags=["Auth"])


@router.post("/verify", response_model=AuthVerifyResponse)
def verify_auth(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Called by the Flutter app right after Firebase sign-in/registration.
    Verifies the ID token (via the get_current_user dependency), and
    creates/updates the local User + default 'Self' Profile rows.

    The Flutter app should call this once per session start (e.g. right
    after the splash screen determines the user is authenticated) so the
    backend has an up-to-date local record before any other API call.
    """
    profile = get_default_profile(db, user)
    return AuthVerifyResponse(user=user, default_profile=profile)
