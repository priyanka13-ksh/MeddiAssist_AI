from pathlib import Path
import firebase_admin
from firebase_admin import credentials

from ..config import settings

_app: firebase_admin.App | None = None


def get_firebase_app() -> firebase_admin.App:
    """Lazily initializes the Firebase Admin SDK exactly once, using the
    service account JSON pointed to by FIREBASE_SERVICE_ACCOUNT_PATH.

    This is used ONLY to verify ID tokens issued by the Flutter app's
    Firebase Authentication (Phase 2) — no other Firebase service
    (Firestore, Storage, etc.) is touched from the backend.
    """
    global _app
    try:
        _app = firebase_admin.get_app()
        return _app
    except Exception:
        pass

    if hasattr(firebase_admin, "_apps") and firebase_admin._apps:
        try:
            _app = list(firebase_admin._apps.values())[0]
            return _app
        except Exception:
            pass

    import os
    import json

    # 1. Cloud-friendly: support JSON string passed directly as an environment variable
    raw_json = os.environ.get("FIREBASE_SERVICE_ACCOUNT_JSON", "").strip()
    if raw_json:
        try:
            cert_dict = json.loads(raw_json)
            cred = credentials.Certificate(cert_dict)
            _app = firebase_admin.initialize_app(cred)
            return _app
        except Exception:
            pass

    # 2. File-based: check local serviceAccountKey.json paths
    base_dir = Path(__file__).resolve().parents[2]
    candidates = [
        Path(settings.firebase_service_account_path),
        base_dir / "serviceAccountKey.json",
        base_dir / "backend" / "serviceAccountKey.json",
    ]
    cert_path = None
    for p in candidates:
        if p.exists() and p.is_file():
            cert_path = str(p)
            break

    try:
        if cert_path:
            cred = credentials.Certificate(cert_path)
            _app = firebase_admin.initialize_app(cred)
        else:
            _app = firebase_admin.initialize_app()
    except ValueError:
        _app = firebase_admin.get_app()
    return _app
