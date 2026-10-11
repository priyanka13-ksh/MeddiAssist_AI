from fastapi import APIRouter, Depends, File, HTTPException, UploadFile, status
from sqlalchemy.orm import Session

from ..core.security import get_current_user, resolve_profile
from ..database.database import get_db
from ..database.models import User
from ..services.skin_service import analyze_skin_image

import os
import uuid


router = APIRouter(
    prefix="/api/skin",
    tags=["Skin Lesion Analysis"]
)


UPLOAD_DIR = os.path.join(
    os.path.dirname(
        os.path.dirname(
            os.path.dirname(os.path.abspath(__file__))
        )
    ),
    "uploads",
    "skin"
)

os.makedirs(UPLOAD_DIR, exist_ok=True)


@router.post("/analyze")
async def analyze_skin(
    file: UploadFile = File(...),
    profile_id: int | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    # Resolve the authenticated user's profile
    profile = resolve_profile(db, user, profile_id)

    # Validate file type
    allowed_types = {
        "image/jpeg",
        "image/png",
        "image/jpg",
        "image/webp",
        "application/octet-stream",
    }

    content_type = (file.content_type or "").lower()
    if content_type not in allowed_types and content_type:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Only JPG, JPEG, PNG and WEBP images are allowed."
        )

    # Read uploaded image
    contents = await file.read()

    if not contents:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Uploaded image is empty."
        )

    # Generate unique filename
    extension = os.path.splitext(file.filename or "")[1].lower()

    if extension not in [".jpg", ".jpeg", ".png"]:
        extension = ".jpg"

    filename = f"{uuid.uuid4().hex}{extension}"

    image_path = os.path.join(
        UPLOAD_DIR,
        filename
    )

    # Save image
    with open(image_path, "wb") as buffer:
        buffer.write(contents)

    try:
        # Run skin lesion model
        result = analyze_skin_image(image_path)

    except Exception as exc:
        # Remove uploaded file if model processing fails
        if os.path.exists(image_path):
            os.remove(image_path)

        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Skin image analysis failed: {str(exc)}"
        ) from exc

    return {
        "profile_id": profile.id,
        "prediction": result["prediction"],
        "confidence": result["confidence"],
        "risk_level": result.get("risk_level", "LOW"),
        "image_path": image_path,
        "disclaimer": (
            "This is an AI-assisted skin lesion screening result "
            "for educational/informational purposes only. "
            "It is not a medical diagnosis."
        )
    }