"""
MedVision AI — Clinical Risk & Urgency Engine

Phase 9:
- Evaluates symptom severity using explicit safety rules.
- Emergency red-flag symptoms always take priority over ML confidence.
- ML prediction/confidence must NEVER be used alone to declare an emergency.

IMPORTANT:
This is an educational screening/triage support system.
It is NOT a medical diagnosis and cannot safely rule out an emergency.
"""

from __future__ import annotations


# ---------------------------------------------------------------------------
# RISK LEVEL CONSTANTS
# ---------------------------------------------------------------------------

LOW = "LOW"
MODERATE = "MODERATE"
HIGH = "HIGH"
EMERGENCY = "EMERGENCY"


# ---------------------------------------------------------------------------
# SYMPTOM RULES
# ---------------------------------------------------------------------------

# Symptoms that may require emergency attention.
# These rules are intentionally explicit and conservative.
RED_FLAG_SYMPTOMS = {
    "breathing difficulty",
    "shortness of breath",
    "difficulty breathing",
    "severe shortness of breath",
    "chest pain",
    "heart pain",
    "loss of consciousness",
    "fainting",
    "severe bleeding",
}


# Symptoms that can indicate higher risk when combined with
# sufficiently high reported severity.
HIGH_RISK_SYMPTOMS = {
    "vomiting",
    "abdominal pain",
    "stomach pain",
    "severe headache",
    "persistent high fever",
}


# ---------------------------------------------------------------------------
# NORMALIZATION
# ---------------------------------------------------------------------------

def _normalize_symptom(symptom: str) -> str:
    """
    Converts different user/frontend formats into one comparable form.

    Examples:
        "Chest Pain"        -> "chest pain"
        "chest_pain"        -> "chest pain"
        "Breathing-Difficulty" -> "breathing difficulty"
    """
    return (
        symptom
        .strip()
        .lower()
        .replace("_", " ")
        .replace("-", " ")
    )


# ---------------------------------------------------------------------------
# SYMPTOM RISK ASSESSMENT
# ---------------------------------------------------------------------------

def assess_symptom_risk(
    symptoms: list[str],
    severity: int,
) -> str:
    """
    Returns one of:

        LOW
        MODERATE
        HIGH
        EMERGENCY

    Rules are evaluated in priority order:

    1. Red-flag symptom + severity >= 7
       -> EMERGENCY

    2. Red-flag symptom with lower severity
       -> HIGH

    3. High-risk symptom + severity >= 8
       -> HIGH

    4. Severity >= 5
       -> MODERATE

    5. Otherwise
       -> LOW

    Emergency status is NEVER determined from ML confidence alone.
    """

    normalized_symptoms = {
        _normalize_symptom(symptom)
        for symptom in symptoms
        if symptom and symptom.strip()
    }

    # ---------------------------------------------------------------
    # RULE 1 & 2 — EMERGENCY / HIGH RED FLAGS
    # ---------------------------------------------------------------

    if normalized_symptoms & RED_FLAG_SYMPTOMS:

        if severity >= 7:
            return EMERGENCY

        return HIGH

    # ---------------------------------------------------------------
    # RULE 3 — HIGH-RISK SYMPTOMS
    # ---------------------------------------------------------------

    if normalized_symptoms & HIGH_RISK_SYMPTOMS:
        if severity >= 8:
            return HIGH

    # ---------------------------------------------------------------
    # RULE 4 — MODERATE SEVERITY
    # ---------------------------------------------------------------

    if severity >= 5:
        return MODERATE

    # ---------------------------------------------------------------
    # RULE 5 — LOW
    # ---------------------------------------------------------------

    return LOW


# ---------------------------------------------------------------------------
# IMAGE RISK ASSESSMENT
# ---------------------------------------------------------------------------

def assess_image_risk(
    prediction: str,
    confidence: float,
) -> str:
    """
    Converts image-model output into a conservative risk category.

    Important:
    Image confidence alone can NEVER produce EMERGENCY.
    """

    prediction_lower = prediction.lower().strip()

    if "pneumonia" in prediction_lower:
        if confidence >= 0.75:
            return HIGH

        return MODERATE

    return LOW


# ---------------------------------------------------------------------------
# SKIN LESION RISK ASSESSMENT
# ---------------------------------------------------------------------------

def assess_skin_risk(
    prediction: str,
    confidence: float,
) -> str:
    """
    Converts skin-lesion prediction into a clinical risk category:
    - mel (Melanoma): Malignant, aggressive skin cancer -> HIGH
    - bcc (Basal Cell Carcinoma): Malignant skin cancer -> HIGH (>=0.75) / MODERATE
    - akiec (Actinic Keratoses): Pre-cancerous / intraepithelial -> MODERATE
    - nv (Melanocytic Nevus): Benign mole -> LOW
    - bkl, df, vasc: Benign skin conditions -> LOW
    """
    pred = prediction.lower().strip()

    if pred in ("mel", "melanoma"):
        return HIGH

    if pred in ("bcc", "basal cell carcinoma"):
        if confidence >= 0.75:
            return HIGH
        return MODERATE

    if pred in ("akiec", "actinic keratoses / intraepithelial carcinoma", "actinic keratosis"):
        return MODERATE

    return LOW