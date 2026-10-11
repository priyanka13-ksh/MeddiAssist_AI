from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .config import settings
from .database.database import SessionLocal, init_db
from .database.seed import seed_demo_doctors
from .middleware.security import SecurityHeadersMiddleware
from .routes import (
    appointments,
    auth,
    chatbot,
    doctors,
    health_records,
    images,
    medications,
    profiles,
    reports,
    security,
    symptoms,
    skin,
)


@asynccontextmanager
async def lifespan(_app: FastAPI):
    init_db()

    db = SessionLocal()

    try:
        seed_demo_doctors(db)
    finally:
        db.close()

    yield


app = FastAPI(
    title="MedVision AI Backend",
    description=(
        "AI-Assisted Health Analysis & Medical Image Analysis — "
        "college project backend. Educational use only. "
        "This API provides AI-assisted health information and "
        "screening only, not a definitive medical diagnosis."
    ),
    version="0.3.0",
    lifespan=lifespan,
)


app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_origin_regex=r"https?://.*",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.add_middleware(SecurityHeadersMiddleware)


@app.get("/", tags=["Health"])
def root():
    return {
        "service": "MedVision AI Backend",
        "status": "ok",
        "docs": "/docs",
    }


@app.get("/health", tags=["Health"])
def health_check():
    return {
        "status": "ok"
    }


# API Routers
app.include_router(auth.router)
app.include_router(symptoms.router)
app.include_router(images.router)
app.include_router(skin.router)
app.include_router(chatbot.router)
app.include_router(doctors.router)
app.include_router(appointments.router)
app.include_router(medications.router)
app.include_router(profiles.router)
app.include_router(reports.router)
app.include_router(health_records.router)
app.include_router(security.router)