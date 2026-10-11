from fastapi import (
    APIRouter,
    Depends,
    File,
    HTTPException,
    UploadFile,
    status,
)
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

import os

from ..core.security import (
    get_current_user,
    resolve_profile,
)
from ..database.database import get_db
from ..database.models import ImageAnalysis, User
from ..schemas.image import (
    ImageAnalyzeResponse,
    ImageHistoryItem,
)
from ..services.image_service import (
    analyze_image,
    save_image,
    validate_image,
)


router = APIRouter(
    prefix="/api/images",
    tags=["Images"],
)


# ============================================================
# ANALYZE X-RAY
# ============================================================

@router.post(
    "/analyze",
    response_model=ImageAnalyzeResponse,
)
async def analyze(
    file: UploadFile = File(...),
    profile_id: int | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(
        db,
        user,
        profile_id,
    )

    contents = await file.read()

    # --------------------------------------------------------
    # Validate image
    # --------------------------------------------------------

    try:
        validate_image(
            file,
            contents,
        )

    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=str(exc),
        ) from exc

    # --------------------------------------------------------
    # Save original image
    # --------------------------------------------------------

    image_path = save_image(
        file,
        contents,
    )

    # --------------------------------------------------------
    # AI analysis + Grad-CAM
    # --------------------------------------------------------

    try:
        result = analyze_image(
            image_path
        )

    except Exception as exc:

        if os.path.exists(image_path):
            os.remove(image_path)

        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Image analysis failed: {str(exc)}",
        ) from exc

    # --------------------------------------------------------
    # Save analysis in database
    # --------------------------------------------------------

    record = ImageAnalysis(
        profile_id=profile.id,
        image_path=image_path,
        heatmap_path=result["heatmap_path"],
        prediction=result["prediction"],
        confidence=result["confidence"],
        risk_level=result["risk_level"],
    )

    db.add(record)

    db.commit()

    db.refresh(record)

    # --------------------------------------------------------
    # Heatmap URL
    # --------------------------------------------------------

    heatmap_url = None

    if record.heatmap_path:
        heatmap_url = (
            f"/api/images/heatmap/{record.id}"
        )

    # --------------------------------------------------------
    # Response
    # --------------------------------------------------------

    return ImageAnalyzeResponse(
        id=record.id,
        prediction=record.prediction,
        confidence=record.confidence,
        risk_level=record.risk_level,
        image_url=(
            f"/api/images/file/{record.id}"
        ),
        heatmap_url=heatmap_url,
    )


# ============================================================
# IMAGE HISTORY
# ============================================================

@router.get(
    "/history",
    response_model=list[ImageHistoryItem],
)
def history(
    profile_id: int | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    profile = resolve_profile(
        db,
        user,
        profile_id,
    )

    return (
        db.query(ImageAnalysis)
        .filter(
            ImageAnalysis.profile_id == profile.id
        )
        .order_by(
            ImageAnalysis.created_at.desc()
        )
        .all()
    )


# ============================================================
# ORIGINAL X-RAY IMAGE
# ============================================================

@router.get(
    "/file/{analysis_id}"
)
def get_image_file(
    analysis_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """
    Serves the originally uploaded X-ray image.

    Access is restricted to the authenticated user's profile.
    """

    record = (
        db.query(ImageAnalysis)
        .join(ImageAnalysis.profile)
        .filter(
            ImageAnalysis.id == analysis_id,
            ImageAnalysis.profile.has(
                user_id=user.id
            ),
        )
        .first()
    )

    if record is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Image not found.",
        )

    if not os.path.exists(
        record.image_path
    ):
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Original image file not found.",
        )

    return FileResponse(
        record.image_path
    )


# ============================================================
# GRAD-CAM HEATMAP
# ============================================================

@router.get(
    "/heatmap/{analysis_id}"
)
def get_heatmap_file(
    analysis_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """
    Serves the Grad-CAM heatmap generated for an X-ray analysis.

    Access is restricted to the authenticated user's profile.
    """

    record = (
        db.query(ImageAnalysis)
        .join(ImageAnalysis.profile)
        .filter(
            ImageAnalysis.id == analysis_id,
            ImageAnalysis.profile.has(
                user_id=user.id
            ),
        )
        .first()
    )

    if record is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Image analysis not found.",
        )

    if not record.heatmap_path:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Grad-CAM heatmap is not available.",
        )

    if not os.path.exists(
        record.heatmap_path
    ):
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Grad-CAM heatmap file not found.",
        )

    return FileResponse(
        record.heatmap_path,
        media_type="image/png",
    )