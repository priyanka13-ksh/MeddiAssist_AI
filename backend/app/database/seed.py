from sqlalchemy.orm import Session

from .models import Doctor

_DEMO_DOCTORS = [
    dict(
        name="Dr. Neha Kapoor",
        specialty="General Physician",
        rating=4.8,
        bio="Demo profile — General Physician with 10+ years of simulated experience for this college project.",
        available_slots="10:00 AM,11:30 AM,4:00 PM",
    ),
    dict(
        name="Dr. Rajesh Mehta",
        specialty="Pulmonologist",
        rating=4.6,
        bio="Demo profile — Pulmonologist specializing in respiratory conditions (for demonstration only).",
        available_slots="9:00 AM,1:00 PM",
    ),
    dict(
        name="Dr. Priya Nair",
        specialty="Cardiologist",
        rating=4.9,
        bio="Demo profile — Cardiologist for the MedVision AI demo appointment module.",
        available_slots="12:00 PM,3:30 PM,5:00 PM",
    ),
    dict(
        name="Dr. Sameer Iyer",
        specialty="Dermatologist",
        rating=4.5,
        bio="Demo profile — Dermatologist used only to illustrate the booking flow.",
        available_slots="10:30 AM,2:00 PM",
    ),
]


def seed_demo_doctors(db: Session) -> None:
    """Idempotent: only inserts if the doctors table is empty, so this is
    safe to call on every app startup."""
    if db.query(Doctor).first() is not None:
        return
    for data in _DEMO_DOCTORS:
        db.add(Doctor(is_demo=True, **data))
    db.commit()
