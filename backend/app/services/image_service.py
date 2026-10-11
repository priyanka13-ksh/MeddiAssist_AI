"""
MedVision AI — Medical Image Analysis Service

Uses the trained ResNet18 model to classify chest X-ray images into:

    NORMAL
    PNEUMONIA

Also generates a Grad-CAM heatmap showing the image regions
that influenced the model prediction.

IMPORTANT MEDICAL DISCLAIMER:
This AI service provides preliminary informational screening support only.
It does NOT provide a definitive medical diagnosis.
AI outputs may be inaccurate.
A qualified radiologist or physician must be consulted.
"""

import io
import json
import logging
import os
import uuid
from pathlib import Path
from typing import Any

import numpy as np
from fastapi import UploadFile
from PIL import Image

import torch
import torch.nn.functional as F
from torchvision import models, transforms

from ..config import settings
from .risk_service import assess_image_risk


logger = logging.getLogger(__name__)


# ============================================================
# CONFIGURATION
# ============================================================

ALLOWED_CONTENT_TYPES = {
    "image/jpeg",
    "image/jpg",
    "image/png",
    "image/webp",
    "application/octet-stream",
}

MAX_FILE_SIZE_BYTES = 8 * 1024 * 1024


# ============================================================
# MODEL PATHS
# ============================================================

BASE_DIR = Path(__file__).resolve().parents[2]

MODEL_DIR = BASE_DIR / "models"

MODEL_PATH = MODEL_DIR / "image_model.pth"

CLASSES_PATH = MODEL_DIR / "image_classes.json"


# ============================================================
# DIRECTORIES
# ============================================================

HEATMAP_DIR = BASE_DIR / "heatmaps"

HEATMAP_DIR.mkdir(
    parents=True,
    exist_ok=True,
)


# ============================================================
# MODEL VARIABLES
# ============================================================

_model = None
_classes: list[str] | None = None


# ============================================================
# IMAGE PREPROCESSING
# ============================================================

_transform = transforms.Compose([
    transforms.Resize((224, 224)),
    transforms.ToTensor(),
    transforms.Normalize(
        mean=[0.485, 0.456, 0.406],
        std=[0.229, 0.224, 0.225],
    ),
])


# ============================================================
# LOAD MODEL
# ============================================================

def _load_image_model():
    """
    Loads the trained ResNet18 model and class names.
    """

    global _model
    global _classes

    # --------------------------------------------------------
    # Return cached model
    # --------------------------------------------------------

    if _model is not None and _classes is not None:
        return _model, _classes

    # --------------------------------------------------------
    # Check model
    # --------------------------------------------------------

    if not MODEL_PATH.exists():
        raise FileNotFoundError(
            f"Trained image model not found:\n"
            f"{MODEL_PATH}"
        )

    # --------------------------------------------------------
    # Check classes
    # --------------------------------------------------------

    if not CLASSES_PATH.exists():
        raise FileNotFoundError(
            f"Image class file not found:\n"
            f"{CLASSES_PATH}"
        )

    # --------------------------------------------------------
    # Load classes
    # --------------------------------------------------------

    with open(
        CLASSES_PATH,
        "r",
        encoding="utf-8",
    ) as f:
        _classes = json.load(f)

    if len(_classes) != 2:
        raise ValueError(
            f"Expected exactly 2 classes, but found: {_classes}"
        )

    # --------------------------------------------------------
    # Create ResNet18
    # --------------------------------------------------------

    model = models.resnet18(
        weights=None
    )

    in_features = model.fc.in_features

    model.fc = torch.nn.Linear(
        in_features,
        len(_classes),
    )

    # --------------------------------------------------------
    # Load trained weights
    # --------------------------------------------------------

    state_dict = torch.load(
        MODEL_PATH,
        map_location="cpu",
        weights_only=True,
    )

    model.load_state_dict(
        state_dict
    )

    # --------------------------------------------------------
    # Evaluation mode
    # --------------------------------------------------------

    model.eval()

    # --------------------------------------------------------
    # Cache
    # --------------------------------------------------------

    _model = model

    logger.info(
        "Successfully loaded trained ResNet18 chest X-ray model."
    )

    logger.info(
        "Image classes: %s",
        _classes,
    )

    return _model, _classes


# ============================================================
# IMAGE VALIDATION
# ============================================================

def validate_image(
    file: UploadFile,
    contents: bytes,
) -> None:

    if len(contents) == 0:
        raise ValueError(
            "Uploaded file is empty."
        )

    if len(contents) > MAX_FILE_SIZE_BYTES:
        raise ValueError(
            f"File too large ({len(contents)} bytes). "
            f"Maximum allowed size is "
            f"{MAX_FILE_SIZE_BYTES} bytes."
        )

    content_type = (file.content_type or "").lower()

    if content_type in ALLOWED_CONTENT_TYPES or not content_type:
        try:
            with Image.open(io.BytesIO(contents)) as test_img:
                if test_img.format not in ("JPEG", "PNG", "WEBP"):
                    raise ValueError(
                        f"Unsupported image format: {test_img.format}. "
                        f"Allowed: JPEG, PNG, WEBP"
                    )
        except Exception as exc:
            if isinstance(exc, ValueError):
                raise
            raise ValueError(
                f"Invalid or corrupted image file: {exc}"
            ) from exc
    else:
        raise ValueError(
            f"Unsupported file type: {file.content_type}. "
            f"Allowed: image/jpeg, image/png, image/webp"
        )


# ============================================================
# SAVE IMAGE
# ============================================================

def save_image(
    file: UploadFile,
    contents: bytes,
) -> str:

    ext = os.path.splitext(
        file.filename or ""
    )[1].lower()

    if ext not in [".jpg", ".jpeg", ".png", ".webp"]:
        ext = ".jpg"

    filename = f"{uuid.uuid4().hex}{ext}"

    path = os.path.join(
        settings.upload_dir,
        filename,
    )

    with open(
        path,
        "wb",
    ) as f:
        f.write(contents)

    return path


# ============================================================
# GRAD-CAM
# ============================================================

def _generate_gradcam(
    model,
    input_tensor,
    original_image,
    predicted_idx: int,
    output_path: str,
) -> None:
    """
    Generates a Grad-CAM heatmap for ResNet18.

    Target layer:
        model.layer4[-1]

    The resulting heatmap is blended with the original
    X-ray image and saved as a PNG.
    """

    activations = None
    gradients = None

    # --------------------------------------------------------
    # Forward hook
    # --------------------------------------------------------

    def forward_hook(
        module,
        module_input,
        module_output,
    ):
        nonlocal activations

        activations = module_output.detach()

    # --------------------------------------------------------
    # Backward hook
    # --------------------------------------------------------

    def backward_hook(
        module,
        grad_input,
        grad_output,
    ):
        nonlocal gradients

        gradients = grad_output[0].detach()

    # --------------------------------------------------------
    # Target layer
    # --------------------------------------------------------

    target_layer = model.layer4[-1]

    forward_handle = target_layer.register_forward_hook(
        forward_hook
    )

    backward_handle = target_layer.register_full_backward_hook(
        backward_hook
    )

    try:

        # ----------------------------------------------------
        # Enable gradients
        # ----------------------------------------------------

        model.zero_grad()

        input_tensor = input_tensor.clone()
        input_tensor.requires_grad_(True)

        # ----------------------------------------------------
        # Forward pass
        # ----------------------------------------------------

        logits = model(
            input_tensor
        )

        # ----------------------------------------------------
        # Select predicted class
        # ----------------------------------------------------

        target_score = logits[
            0,
            predicted_idx,
        ]

        # ----------------------------------------------------
        # Backward pass
        # ----------------------------------------------------

        target_score.backward()

        # ----------------------------------------------------
        # Validate hooks
        # ----------------------------------------------------

        if activations is None:
            raise RuntimeError(
                "Grad-CAM activations were not captured."
            )

        if gradients is None:
            raise RuntimeError(
                "Grad-CAM gradients were not captured."
            )

        # ----------------------------------------------------
        # Global average pooling of gradients
        # ----------------------------------------------------

        weights = gradients.mean(
            dim=(2, 3),
            keepdim=True,
        )

        # ----------------------------------------------------
        # Weighted activation maps
        # ----------------------------------------------------

        cam = (
            weights * activations
        ).sum(
            dim=1,
            keepdim=True,
        )

        # ----------------------------------------------------
        # ReLU
        # ----------------------------------------------------

        cam = F.relu(
            cam
        )

        # ----------------------------------------------------
        # Resize CAM to original image
        # ----------------------------------------------------

        original_width, original_height = (
            original_image.size
        )

        cam = F.interpolate(
            cam,
            size=(
                original_height,
                original_width,
            ),
            mode="bilinear",
            align_corners=False,
        )

        cam = cam[0, 0].cpu().numpy()

        # ----------------------------------------------------
        # Normalize CAM
        # ----------------------------------------------------

        cam_min = cam.min()
        cam_max = cam.max()

        if cam_max - cam_min > 1e-8:

            cam = (
                cam - cam_min
            ) / (
                cam_max - cam_min
            )

        else:

            cam = np.zeros_like(
                cam
            )

        # ----------------------------------------------------
        # Convert CAM to heatmap
        #
        # Blue -> low activation
        # Red  -> high activation
        # ----------------------------------------------------

        red = (
            cam * 255
        ).astype(
            np.uint8
        )

        green = (
            (1.0 - np.abs(cam - 0.5) * 2.0)
            * 255
        ).clip(
            0,
            255,
        ).astype(
            np.uint8
        )

        blue = (
            (1.0 - cam) * 255
        ).astype(
            np.uint8
        )

        heatmap_array = np.stack(
            [
                red,
                green,
                blue,
            ],
            axis=2,
        )

        heatmap = Image.fromarray(
            heatmap_array,
            mode="RGB",
        )

        # ----------------------------------------------------
        # Blend heatmap with original X-ray
        # ----------------------------------------------------

        original_rgb = original_image.convert(
            "RGB"
        )

        overlay = Image.blend(
            original_rgb,
            heatmap,
            alpha=0.45,
        )

        # ----------------------------------------------------
        # Save
        # ----------------------------------------------------

        overlay.save(
            output_path,
            format="PNG",
        )

        logger.info(
            "Grad-CAM heatmap saved: %s",
            output_path,
        )

    finally:

        forward_handle.remove()
        backward_handle.remove()


# ============================================================
# IMAGE ANALYSIS
# ============================================================

def analyze_image(
    image_path: str,
) -> dict[str, Any]:

    # --------------------------------------------------------
    # Load model
    # --------------------------------------------------------

    model, classes = _load_image_model()

    # --------------------------------------------------------
    # Open image
    # --------------------------------------------------------

    try:

        pil_img = Image.open(
            image_path
        ).convert("RGB")

    except Exception as exc:

        raise ValueError(
            f"Unable to decode medical image file: {exc}"
        ) from exc

    # --------------------------------------------------------
    # Preprocess
    # --------------------------------------------------------

    input_tensor = _transform(
        pil_img
    ).unsqueeze(0)

    # --------------------------------------------------------
    # Prediction
    # --------------------------------------------------------

    with torch.no_grad():

        logits = model(
            input_tensor
        )

        probabilities = torch.softmax(
            logits,
            dim=1,
        )[0]

        predicted_idx = int(
            torch.argmax(
                probabilities
            ).item()
        )

        confidence = float(
            probabilities[
                predicted_idx
            ].item()
        )

    # --------------------------------------------------------
    # Prediction label
    # --------------------------------------------------------

    prediction = str(
        classes[
            predicted_idx
        ]
    )

    # --------------------------------------------------------
    # Risk assessment
    # --------------------------------------------------------

    risk_level = assess_image_risk(
        prediction,
        confidence,
    )

    # --------------------------------------------------------
    # Generate Grad-CAM
    # --------------------------------------------------------

    heatmap_filename = (
        f"{uuid.uuid4().hex}_gradcam.png"
    )

    heatmap_path = str(
        HEATMAP_DIR / heatmap_filename
    )

    try:

        _generate_gradcam(
            model=model,
            input_tensor=input_tensor,
            original_image=pil_img,
            predicted_idx=predicted_idx,
            output_path=heatmap_path,
        )

    except Exception as exc:

        logger.exception(
            "Grad-CAM generation failed."
        )

        # Do not fail the complete X-ray prediction
        # if Grad-CAM has a problem.

        heatmap_path = None

    # --------------------------------------------------------
    # Result
    # --------------------------------------------------------

    return {
        "prediction": prediction,
        "confidence": round(
            confidence,
            4,
        ),
        "risk_level": risk_level,
        "heatmap_path": heatmap_path,
    }