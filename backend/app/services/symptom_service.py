"""
MedVision AI — Symptom Analysis Service (Phase 4)

Uses the trained multi-class Machine Learning model (Logistic Regression / Random Forest / XGBoost)
to predict the most probable clinical condition from patient-reported symptoms, computes
differential probabilities, and integrates with the rule-based safety risk engine.

IMPORTANT MEDICAL DISCLAIMER:
This AI service provides preliminary informational screening and triage support only.
It is NOT a definitive medical diagnosis. In case of emergency or severe symptoms,
patients are directed to emergency medical care immediately.
"""

import logging
from pathlib import Path
from typing import Any

import joblib
import numpy as np
import pandas as pd
from sklearn.preprocessing import LabelEncoder

from .risk_service import assess_symptom_risk

logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# MODEL DIRECTORY & ARTIFACT LOADING
# ---------------------------------------------------------------------------
BASE_DIR = Path(__file__).resolve().parents[2]
MODEL_DIR = BASE_DIR / "models"

_model = None
_label_encoder: LabelEncoder | None = None
_symptom_columns: list[str] | None = None

# Common clinical symptom synonyms and user-friendly aliases
COMMON_SYMPTOM_ALIASES: dict[str, str] = {
    "breathing difficulty": "breathlessness",
    "shortness of breath": "breathlessness",
    "difficulty breathing": "breathlessness",
    "chest pain": "chest_pain",
    "heart pain": "chest_pain",
    "fever": "high_fever",
    "high temperature": "high_fever",
    "body pain": "muscle_pain",
    "body ache": "muscle_pain",
    "abdominal pain": "abdominal_pain",
    "stomach ache": "stomach_pain",
    "stomach pain": "stomach_pain",
    "sore throat": "throat_irritation",
    "runny nose": "runny_nose",
    "tiredness": "fatigue",
    "exhaustion": "fatigue",
    "dizziness": "dizziness",
    "lightheadedness": "dizziness",
    "rash": "skin_rash",
    "skin rash": "skin_rash",
    "itching": "itching",
    "joint pain": "joint_pain",
    "headache": "headache",
    "cough": "cough",
    "vomiting": "vomiting",
    "nausea": "nausea",
}


def _load_artifacts():
    """Lazily loads trained model, label encoder, and feature column list."""
    global _model, _label_encoder, _symptom_columns
    if _model is None or _label_encoder is None or _symptom_columns is None:
        model_path = MODEL_DIR / "symptom_model.pkl"
        le_path = MODEL_DIR / "label_encoder.pkl"
        cols_path = MODEL_DIR / "symptom_columns.pkl"

        if not model_path.exists() or not le_path.exists() or not cols_path.exists():
            raise FileNotFoundError(
                f"Trained model artifacts not found in {MODEL_DIR}. "
                f"Please run 'python backend/ml/train_symptom_model.py' to generate artifacts."
            )

        _model = joblib.load(model_path)
        _label_encoder = joblib.load(le_path)
        _symptom_columns = joblib.load(cols_path)
        logger.info(
            "Successfully loaded Symptom AI model (%d features, %d classes)",
            len(_symptom_columns),
            len(_label_encoder.classes_),
        )


def _resolve_symptom(raw_symptom: str, symptom_columns: list[str]) -> str | None:
    """
    Normalizes a user-supplied symptom string and maps it to a canonical feature column name.
    """
    cleaned = raw_symptom.strip().lower().replace("-", "_")
    if cleaned in symptom_columns:
        return cleaned

    # Try space to underscore
    cleaned_us = cleaned.replace(" ", "_")
    if cleaned_us in symptom_columns:
        return cleaned_us

    # Try alias dictionary lookup
    if cleaned in COMMON_SYMPTOM_ALIASES:
        canonical = COMMON_SYMPTOM_ALIASES[cleaned]
        if canonical in symptom_columns:
            return canonical

    if cleaned_us in COMMON_SYMPTOM_ALIASES:
        canonical = COMMON_SYMPTOM_ALIASES[cleaned_us]
        if canonical in symptom_columns:
            return canonical

    return None


# ---------------------------------------------------------------------------
# INFERENCE & PREDICTION
# ---------------------------------------------------------------------------
def predict_condition(symptoms: list[str]) -> tuple[str, float, list[dict[str, Any]]]:
    """
    Predicts the most probable clinical condition from the provided symptom list.

    Returns:
        tuple of (predicted_condition, confidence, top_differential_diagnoses)
    """
    _load_artifacts()
    assert _symptom_columns is not None
    assert _label_encoder is not None
    assert _model is not None

    symptom_vector = [0] * len(_symptom_columns)
    matched_count = 0

    for symptom_str in symptoms:
        resolved = _resolve_symptom(symptom_str, _symptom_columns)
        if resolved and resolved in _symptom_columns:
            idx = _symptom_columns.index(resolved)
            symptom_vector[idx] = 1
            matched_count += 1

    # Fallback if no supplied symptoms mapped to known features
    if matched_count == 0:
        return "Undetermined Condition", 0.0, []

    X_input = pd.DataFrame([symptom_vector], columns=_symptom_columns)

    # Multi-class probability distribution
    probabilities = _model.predict_proba(X_input)[0]
    top_indices = np.argsort(probabilities)[::-1][:3]

    top_idx = int(top_indices[0])
    top_prob = float(probabilities[top_idx])

    if hasattr(_model, "classes_") and isinstance(_model.classes_[0], str):
        # Model was trained directly with string target names
        predicted_condition = str(_model.classes_[top_idx])
        top_differentials = [
            {"condition": str(_model.classes_[i]), "probability": round(float(probabilities[i]), 4)}
            for i in top_indices
            if float(probabilities[i]) > 0.001
        ]
    else:
        # Model outputs integer class encoded indices
        predicted_condition = str(_label_encoder.inverse_transform([top_idx])[0])
        top_differentials = [
            {
                "condition": str(_label_encoder.inverse_transform([int(i)])[0]),
                "probability": round(float(probabilities[i]), 4),
            }
            for i in top_indices
            if float(probabilities[i]) > 0.001
        ]

    return predicted_condition, round(top_prob, 4), top_differentials


# ---------------------------------------------------------------------------
# COMPLETE SYMPTOM ASSESSMENT PIPELINE
# ---------------------------------------------------------------------------
def analyze_symptoms(
    symptoms: list[str],
    severity: int,
) -> dict[str, Any]:
    """
    Executes full symptom analysis pipeline:
    1. AI ML Condition Prediction + Confidence Score
    2. Top Differential Possibilities
    3. Safety Rule-Engine Risk Assessment (LOW / MODERATE / HIGH / EMERGENCY)
    """
    condition, confidence, differentials = predict_condition(symptoms)
    risk_level = assess_symptom_risk(symptoms, severity)

    return {
        "predicted_condition": condition,
        "confidence": confidence,
        "risk_level": risk_level,
        "differentials": differentials,
    }