import datetime

from sqlalchemy import (
    Boolean,
    Column,
    DateTime,
    Float,
    ForeignKey,
    Integer,
    String,
    Text,
)
from sqlalchemy.orm import relationship

from .database import Base


def _utcnow():
    # Naive UTC timestamp (consistent storage in SQLite, which has no
    # timezone-aware column type). datetime.utcnow() is deprecated in
    # newer Python — this is the recommended replacement.
    return datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)


class User(Base):
    """Mirrors the Firebase-authenticated user locally so other tables can
    have real foreign keys. Created/updated on first successful call to
    POST /api/auth/verify — never written to by anything else."""

    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    firebase_uid = Column(String(128), unique=True, nullable=False, index=True)
    email = Column(String(255), nullable=False)
    name = Column(String(255), nullable=True)
    email_verified = Column(Boolean, default=False)
    created_at = Column(DateTime, default=_utcnow)
    updated_at = Column(DateTime, default=_utcnow, onupdate=_utcnow)

    profiles = relationship("Profile", back_populates="user", cascade="all, delete-orphan")


class Profile(Base):
    """A health profile belonging to a user: 'Self', or a family member
    (Parent/Child/Other) per the Family Profiles feature. Every user gets
    a default 'Self' profile auto-created on first login. All clinical
    data (assessments, appointments, etc.) hangs off a profile, not the
    user directly, so family members have separate histories."""

    __tablename__ = "profiles"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    name = Column(String(255), nullable=False)
    relation = Column(String(32), default="Self")  # Self, Parent, Child, Other
    created_at = Column(DateTime, default=_utcnow)

    user = relationship("User", back_populates="profiles")
    symptom_assessments = relationship("SymptomAssessment", back_populates="profile", cascade="all, delete-orphan")
    image_analyses = relationship("ImageAnalysis", back_populates="profile", cascade="all, delete-orphan")
    chat_sessions = relationship("ChatSession", back_populates="profile", cascade="all, delete-orphan")
    appointments = relationship("Appointment", back_populates="profile", cascade="all, delete-orphan")
    medications = relationship("Medication", back_populates="profile", cascade="all, delete-orphan")
    health_records = relationship("HealthRecord", back_populates="profile", cascade="all, delete-orphan")
    reports = relationship("Report", back_populates="profile", cascade="all, delete-orphan")


class SymptomAssessment(Base):
    """One completed run of the symptom-analysis flow. `symptoms` is
    stored as a comma-separated string for SQLite simplicity — swap for a
    JSON column or a proper many-to-many table if you outgrow this."""

    __tablename__ = "symptom_assessments"

    id = Column(Integer, primary_key=True, index=True)
    profile_id = Column(Integer, ForeignKey("profiles.id"), nullable=False, index=True)

    age = Column(Integer, nullable=True)
    gender = Column(String(16), nullable=True)
    symptoms = Column(Text, nullable=False)  # comma-separated
    duration = Column(String(64), nullable=True)
    severity = Column(Integer, nullable=True)  # 1-10
    history_notes = Column(Text, nullable=True)

    # AI/heuristic output — predicted_condition + confidence come from a
    # placeholder heuristic in Phase 3, replaced by the trained ML model
    # in Phase 4. risk_level comes from the rule-based risk engine.
    predicted_condition = Column(String(255), nullable=True)
    confidence = Column(Float, nullable=True)
    risk_level = Column(String(16), nullable=False, default="LOW")  # LOW/MODERATE/HIGH/EMERGENCY

    created_at = Column(DateTime, default=_utcnow)

    profile = relationship("Profile", back_populates="symptom_assessments")


class ImageAnalysis(Base):
    """One uploaded-image analysis run. `image_path`/`heatmap_path` point
    into the local `uploads/` and `heatmaps/` folders — never Firebase
    Storage, per the ₹0 requirement."""

    __tablename__ = "image_analyses"

    id = Column(Integer, primary_key=True, index=True)
    profile_id = Column(Integer, ForeignKey("profiles.id"), nullable=False, index=True)

    image_path = Column(String(512), nullable=False)
    heatmap_path = Column(String(512), nullable=True)  # populated starting Phase 6 (Grad-CAM)

    prediction = Column(String(255), nullable=True)
    confidence = Column(Float, nullable=True)
    risk_level = Column(String(16), nullable=False, default="LOW")

    created_at = Column(DateTime, default=_utcnow)

    profile = relationship("Profile", back_populates="image_analyses")


class ChatSession(Base):
    __tablename__ = "chat_sessions"

    id = Column(Integer, primary_key=True, index=True)
    profile_id = Column(Integer, ForeignKey("profiles.id"), nullable=False, index=True)
    created_at = Column(DateTime, default=_utcnow)

    profile = relationship("Profile", back_populates="chat_sessions")
    messages = relationship("ChatMessage", back_populates="session", cascade="all, delete-orphan")


class ChatMessage(Base):
    __tablename__ = "chat_messages"

    id = Column(Integer, primary_key=True, index=True)
    session_id = Column(Integer, ForeignKey("chat_sessions.id"), nullable=False, index=True)
    sender = Column(String(16), nullable=False)  # "user" or "assistant"
    text = Column(Text, nullable=False)
    created_at = Column(DateTime, default=_utcnow)

    session = relationship("ChatSession", back_populates="messages")


class Doctor(Base):
    """Clearly-labeled DEMO doctors for the college project's appointment
    module — not real medical providers. Seeded once on startup."""

    __tablename__ = "doctors"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(255), nullable=False)
    specialty = Column(String(128), nullable=False)
    rating = Column(Float, default=4.5)
    bio = Column(Text, nullable=True)
    available_slots = Column(Text, nullable=False, default="")  # comma-separated, e.g. "10:00 AM,11:30 AM"
    is_demo = Column(Boolean, default=True)

    appointments = relationship("Appointment", back_populates="doctor")


class Appointment(Base):
    __tablename__ = "appointments"

    id = Column(Integer, primary_key=True, index=True)
    profile_id = Column(Integer, ForeignKey("profiles.id"), nullable=False, index=True)
    doctor_id = Column(Integer, ForeignKey("doctors.id"), nullable=False, index=True)

    scheduled_at = Column(DateTime, nullable=False)
    status = Column(String(16), default="Upcoming")  # Upcoming, Completed, Cancelled
    created_at = Column(DateTime, default=_utcnow)

    profile = relationship("Profile", back_populates="appointments")
    doctor = relationship("Doctor", back_populates="appointments")


class Medication(Base):
    __tablename__ = "medications"

    id = Column(Integer, primary_key=True, index=True)
    profile_id = Column(Integer, ForeignKey("profiles.id"), nullable=False, index=True)

    name = Column(String(255), nullable=False)
    dose = Column(String(64), nullable=True)
    time = Column(String(128), nullable=True)  # e.g. "8:00 AM, 8:00 PM"
    frequency = Column(String(64), nullable=True)
    start_date = Column(DateTime, nullable=True)
    end_date = Column(DateTime, nullable=True)
    created_at = Column(DateTime, default=_utcnow)

    profile = relationship("Profile", back_populates="medications")


class HealthRecord(Base):
    """Manually-entered vitals (weight, temperature, blood pressure, heart
    rate). Always `manually_entered=True` for now — this table is ready
    for device-synced data later, but nothing in this project writes that."""

    __tablename__ = "health_records"

    id = Column(Integer, primary_key=True, index=True)
    profile_id = Column(Integer, ForeignKey("profiles.id"), nullable=False, index=True)

    metric_type = Column(String(32), nullable=False)  # weight, temperature, blood_pressure, heart_rate
    value = Column(String(32), nullable=False)  # stored as string to fit "118/76" style BP readings
    unit = Column(String(16), nullable=True)
    manually_entered = Column(Boolean, default=True)
    recorded_at = Column(DateTime, default=_utcnow)

    profile = relationship("Profile", back_populates="health_records")


class Report(Base):
    """A generated PDF health report. `file_path` points into the local
    `reports/` folder. Real PDF generation lands in Phase 11 — for now
    file_path may be null until that service exists."""

    __tablename__ = "reports"

    id = Column(Integer, primary_key=True, index=True)
    profile_id = Column(Integer, ForeignKey("profiles.id"), nullable=False, index=True)
    symptom_assessment_id = Column(Integer, nullable=True)
    image_analysis_id = Column(Integer, nullable=True)

    title = Column(String(255), nullable=False)
    type = Column(String(32), nullable=False)  # Symptom, Image, Combined
    file_path = Column(String(512), nullable=True)
    created_at = Column(DateTime, default=_utcnow)

    profile = relationship("Profile", back_populates="reports")
