import os
import tempfile

import pytest

# IMPORTANT: this must run before any `app.*` module is imported, since
# app.database.database builds its SQLAlchemy engine from settings at
# import time. Pointing DATABASE_URL at a throwaway file here means the
# app's own startup logic (init_db + seed_demo_doctors) does the right
# thing against a disposable test database — no separate test engine
# needed, and the real medvision.db is never touched by tests.
_db_fd, _db_path = tempfile.mkstemp(suffix=".db")
os.environ["DATABASE_URL"] = f"sqlite:///{_db_path}"

from fastapi.testclient import TestClient  # noqa: E402

from app.core.security import get_current_user  # noqa: E402
from app.database.database import SessionLocal, engine  # noqa: E402
from app.database.models import Profile, User  # noqa: E402
from app.main import app  # noqa: E402


def _override_get_current_user() -> User:
    """Bypasses real Firebase ID token verification in tests and returns
    (creating on first call) a consistent fake authenticated user, with
    its default 'Self' profile, backed by the temp test database."""
    db = SessionLocal()
    try:
        user = db.query(User).filter(User.firebase_uid == "test-uid").first()
        if user is None:
            user = User(firebase_uid="test-uid", email="test@example.com", name="Test User", email_verified=True)
            db.add(user)
            db.commit()
            db.refresh(user)
            db.add(Profile(user_id=user.id, name="Test User", relation="Self"))
            db.commit()
        return user
    finally:
        db.close()


app.dependency_overrides[get_current_user] = _override_get_current_user


@pytest.fixture(scope="session")
def client():
    # Entering the context manager fires FastAPI's startup event, which
    # calls init_db() + seed_demo_doctors() against the temp database.
    with TestClient(app) as c:
        yield c


@pytest.fixture(scope="session", autouse=True)
def _cleanup_db_file():
    yield
    try:
        engine.dispose()
    except Exception:
        pass
    try:
        os.close(_db_fd)
    except OSError:
        pass
    try:
        if os.path.exists(_db_path):
            os.remove(_db_path)
    except OSError:
        pass

