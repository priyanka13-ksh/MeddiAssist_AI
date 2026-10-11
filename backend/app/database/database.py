from pathlib import Path
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, declarative_base

from ..config import settings

db_url = settings.database_url
if db_url.startswith("sqlite:///./"):
    base_dir = Path(__file__).resolve().parents[2]
    db_file = base_dir / db_url.replace("sqlite:///./", "")
    db_url = f"sqlite:///{db_file.as_posix()}"

connect_args = {"check_same_thread": False} if db_url.startswith("sqlite") else {}

engine = create_engine(db_url, connect_args=connect_args)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

Base = declarative_base()


def get_db():
    """FastAPI dependency that yields a DB session and always closes it."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()


def init_db():
    """Creates all tables that don't exist yet. Called once on startup.
    For a college project this stands in for real migrations (Alembic
    would be the production choice)."""
    # Import models here so they're registered on Base.metadata before
    # create_all runs, without causing a circular import at module load.
    from . import models  # noqa: F401

    Base.metadata.create_all(bind=engine)
