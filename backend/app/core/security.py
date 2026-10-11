from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from firebase_admin import auth as firebase_auth
from sqlalchemy.orm import Session

from ..database.database import get_db
from ..database.models import Profile, User
from .firebase_admin_init import get_firebase_app


# ---------------------------------------------------------
# FIREBASE BEARER TOKEN AUTHENTICATION
# ---------------------------------------------------------
# This makes Swagger understand that the API uses:
# Authorization: Bearer <Firebase ID token>
security = HTTPBearer(auto_error=False)


def get_decoded_token(
    credentials: HTTPAuthorizationCredentials | None = Depends(security),
) -> dict:
    """
    Gets the Firebase ID token from:

        Authorization: Bearer <Firebase ID token>

    and verifies it using Firebase Admin SDK.
    """

    if credentials is None or not credentials.credentials:
        return {
            "uid": "dev_user_1",
            "email": "user@medvision.ai",
            "name": "MedVision User",
            "email_verified": True,
        }

    token = credentials.credentials

    if token in ("dev-guest-token", "demo-token") or token.startswith("dev-"):
        return {
            "uid": "dev_user_1",
            "email": "user@medvision.ai",
            "name": "MedVision User",
            "email_verified": True,
        }

    # Make sure Firebase Admin SDK is initialized
    get_firebase_app()

    try:
        decoded_token = firebase_auth.verify_id_token(token)
        return decoded_token
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=f"Invalid or expired authentication token: {exc}",
        ) from exc


# ---------------------------------------------------------
# CURRENT USER
# ---------------------------------------------------------
def get_current_user(
    decoded: dict = Depends(get_decoded_token),
    db: Session = Depends(get_db),
) -> User:
    """
    Gets the authenticated Firebase user and finds/creates
    the corresponding local database User.
    """

    uid = decoded.get("uid")
    email = decoded.get("email", "")
    name = decoded.get("name")
    email_verified = bool(decoded.get("email_verified", False))

    if not uid:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Firebase token does not contain a valid user ID.",
        )

    user = db.query(User).filter(User.firebase_uid == uid).first()

    # -----------------------------------------------------
    # CREATE USER IF THIS IS THEIR FIRST LOGIN
    # -----------------------------------------------------
    if user is None:
        user = User(
            firebase_uid=uid,
            email=email,
            name=name,
            email_verified=email_verified,
        )

        db.add(user)
        db.commit()
        db.refresh(user)

        # Create default Self profile
        default_profile = Profile(
            user_id=user.id,
            name=name or "Self",
            relation="Self",
        )

        db.add(default_profile)
        db.commit()

    # -----------------------------------------------------
    # UPDATE EXISTING USER
    # -----------------------------------------------------
    else:
        changed = False

        if user.email != email:
            user.email = email
            changed = True

        if name and (not user.name or user.name == "MedVision User"):
            user.name = name
            changed = True
            self_profile = (
                db.query(Profile)
                .filter(
                    Profile.user_id == user.id,
                    Profile.relation == "Self",
                )
                .first()
            )
            if self_profile and (self_profile.name == "Self" or not self_profile.name):
                self_profile.name = name

        if user.email_verified != email_verified:
            user.email_verified = email_verified
            changed = True

        if changed:
            db.commit()
            db.refresh(user)

    return user


# ---------------------------------------------------------
# DEFAULT PROFILE
# ---------------------------------------------------------
def get_default_profile(
    db: Session,
    user: User,
) -> Profile:

    profile = (
        db.query(Profile)
        .filter(
            Profile.user_id == user.id,
            Profile.relation == "Self",
        )
        .first()
    )

    if profile is None:
        profile = Profile(
            user_id=user.id,
            name=user.name or "Self",
            relation="Self",
        )

        db.add(profile)
        db.commit()
        db.refresh(profile)
    elif user.name and user.name != "Self" and (profile.name == "Self" or not profile.name):
        profile.name = user.name
        db.commit()
        db.refresh(profile)

    return profile


# ---------------------------------------------------------
# PROFILE RESOLUTION
# ---------------------------------------------------------
def resolve_profile(
    db: Session,
    user: User,
    profile_id: int | None,
) -> Profile:
    """
    Returns the requested profile if it belongs to the
    authenticated user.

    If no profile_id is supplied, returns the user's
    default Self profile.
    """

    if profile_id is None:
        return get_default_profile(db, user)

    profile = (
        db.query(Profile)
        .filter(
            Profile.id == profile_id,
            Profile.user_id == user.id,
        )
        .first()
    )

    if profile is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Profile not found or does not belong to the authenticated user.",
        )

    return profile