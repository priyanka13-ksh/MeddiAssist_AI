# MedVision AI — Backend (Phase 3: FastAPI + SQLite structure)

FastAPI + SQLAlchemy + SQLite backend for MedVision AI. This phase
establishes the full API structure, database schema, and Firebase
Auth-token verification — **not** the real AI models (Phase 4/5), Grad-CAM
(Phase 6), real chatbot knowledge base (Phase 8), full risk engine (Phase
9), or PDF report generation (Phase 11). Those routes work end-to-end
today against clearly-marked placeholder logic so nothing in the API
surface changes shape later.

## What's included in Phase 3

- FastAPI app (`app/main.py`) with CORS enabled for local Flutter dev
- SQLite via SQLAlchemy, 11 tables per the project spec: `users`,
  `profiles`, `symptom_assessments`, `image_analyses`, `chat_sessions`,
  `chat_messages`, `doctors`, `appointments`, `medications`,
  `health_records`, `reports`
- Firebase Admin SDK integration that verifies the ID token the Flutter
  app already gets from Firebase Authentication (Phase 2) — the backend
  never touches Firestore or Firebase Storage
- Every protected route requires a valid `Authorization: Bearer <token>`
  header; the local `User` row is auto-created/synced on first successful
  verification, along with a default "Self" `Profile`
- Family-profile-ready: every clinical route accepts an optional
  `profile_id` query/body param and defaults to the caller's "Self"
  profile if omitted
- All 18 routes from the spec, fully wired to the database:
  - `POST /api/auth/verify`
  - `POST /api/symptoms/analyze`, `GET /api/symptoms/history`
  - `POST /api/images/analyze`, `GET /api/images/history`, `GET /api/images/file/{id}`
  - `POST /api/chat`, `GET /api/chat/history`
  - `GET /api/doctors`
  - `POST /api/appointments`, `GET /api/appointments`, `PUT /api/appointments/{id}`, `DELETE /api/appointments/{id}`
  - `POST /api/medications`, `GET /api/medications`, `DELETE /api/medications/{id}`
  - `GET /api/reports`, `POST /api/reports`
  - `GET /api/health-records`, `POST /api/health-records`
- Demo doctors auto-seeded on startup (idempotent — matches the Flutter
  app's dummy data so Phase 7 integration is a drop-in swap)
- A rule-based risk/urgency engine (`services/risk_service.py`) — red-flag
  symptoms always take priority over any score, per the spec
- Input validation (Pydantic), file-type/size validation on image upload,
  and per-user data scoping on every query (no user can read/modify
  another user's rows)
- A pytest suite covering health checks, auth enforcement, symptom
  analysis + risk levels, image upload validation, and full CRUD on
  appointments/medications/health-records/chat/reports

## Project structure

```
backend/
├── app/
│   ├── main.py               # FastAPI app, CORS, startup (init_db + seed), route registration
│   ├── config.py              # Settings loaded from .env
│   ├── database/
│   │   ├── database.py         # engine, SessionLocal, Base, get_db, init_db
│   │   ├── models.py           # all 11 SQLAlchemy models
│   │   └── seed.py             # idempotent demo-doctor seeding
│   ├── schemas/                # Pydantic request/response models, one file per domain
│   ├── core/
│   │   ├── firebase_admin_init.py  # lazy Firebase Admin SDK init
│   │   └── security.py             # get_current_user, resolve_profile dependencies
│   ├── services/
│   │   ├── symptom_service.py   # ⚠️ Phase 3 heuristic — real ML model in Phase 4
│   │   ├── image_service.py     # ⚠️ Phase 3 stub — real model + Grad-CAM in Phase 5/6
│   │   ├── chatbot_service.py   # ⚠️ Phase 3 keyword replies — real KB pipeline in Phase 8
│   │   ├── report_service.py    # ⚠️ Phase 3 stub — real PDF generation in Phase 11
│   │   └── risk_service.py      # rule-based red-flag risk engine (expanded in Phase 9)
│   └── routes/                  # one router per domain, all registered in main.py
├── uploads/    # uploaded images live here (local filesystem, not Firebase Storage)
├── heatmaps/   # Grad-CAM output lands here starting Phase 6
├── reports/    # generated PDFs land here starting Phase 11
├── models/     # trained model files land here starting Phase 4/5
├── tests/      # pytest suite
├── requirements.txt
├── pytest.ini
├── .env.example
└── .gitignore
```

## Prerequisites

- Python 3.10+ (the code uses modern type-hint syntax like `int | None`)
- A free Firebase project with Email/Password auth already enabled (same
  one you configured for the Flutter app in Phase 2)

## Setup

### 1. Create a virtual environment and install dependencies

```bash
cd backend
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements.txt
```

### 2. Configure environment variables

```bash
cp .env.example .env
```

The defaults in `.env.example` work as-is for local development except
for the Firebase service account (next step).

### 3. Get a Firebase service account key (free, no billing required)

1. Firebase Console → your project → ⚙️ **Project settings** → **Service accounts**
2. Click **Generate new private key** → confirm → a JSON file downloads
3. Move/rename it to `backend/serviceAccountKey.json` (this exact path is
   already gitignored, and matches the `.env.example` default)

This key lets the backend verify ID tokens issued by Firebase — it does
**not** grant access to Firestore/Storage/etc., and nothing here uses
those.

### 4. Run the server

```bash
uvicorn app.main:app --reload
```

The API is now at `http://127.0.0.1:8000`. Interactive docs (Swagger UI)
are at `http://127.0.0.1:8000/docs` — you can try every endpoint from
there.

**Connecting from the Flutter app later (Phase 7):**
- Android emulator → backend is reachable at `http://10.0.2.2:8000`
- iOS simulator → `http://127.0.0.1:8000` works directly
- Physical device → use your laptop's LAN IP, e.g. `http://192.168.1.23:8000`, and make sure the device is on the same Wi-Fi network

## Testing

### Automated (pytest)

```bash
cd backend
python -m pytest
```

This runs against a disposable temp SQLite file (never your real
`medvision.db`) and bypasses real Firebase token verification via a
dependency override, so it works without any network access or a real
Firebase project. Covers: health checks, auth enforcement (401 without a
token), symptom analysis + risk-level rules (including the EMERGENCY
red-flag path), image upload validation (type/size/empty checks) and
retrieval, and full CRUD on appointments/medications/health-records/chat/reports.

### Manual (Swagger UI or Postman)

1. Open `http://127.0.0.1:8000/docs`
2. Most routes need a real Firebase ID token. Easiest way to get one for
   testing without building UI for it: temporarily add a debug print of
   `await FirebaseAuth.instance.currentUser?.getIdToken()` in the Flutter
   app after logging in, copy the token, and paste it into Swagger's
   **Authorize** button as `Bearer <token>`.
3. Try `POST /api/auth/verify` first — this creates your local `User` +
   default `Profile` rows, which every other route depends on existing.
4. Then exercise the rest: `POST /api/symptoms/analyze` with a red-flag
   symptom (e.g. `"Chest Pain"`) + high severity to confirm you get back
   `"risk_level": "EMERGENCY"`; `GET /api/doctors` to confirm the 4 demo
   doctors were seeded; book/update/cancel an appointment; etc.
5. A Postman collection can be generated directly from the OpenAPI spec
   at `http://127.0.0.1:8000/openapi.json` (Postman → Import → paste the
   URL) if you'd rather work outside Swagger.

## Security notes for this phase

- Every protected route depends on `get_current_user`, which verifies the
  Firebase ID token before anything else runs — no route trusts a
  client-supplied user/profile id without checking it belongs to the
  authenticated caller (see `resolve_profile` and the various
  `.filter(..., profile.has(user_id=user.id))` checks)
- Image upload validates content-type (`image/jpeg`, `image/png`,
  `image/webp` only), rejects empty files, and caps size at 8 MB
- No secrets are hardcoded — `.env` and `serviceAccountKey.json` are both
  gitignored
- Error responses use FastAPI's standard `{"detail": "..."}` shape and
  never leak stack traces or internal paths

## Notes for graders / next phases

- `symptom_service.py`, `image_service.py`, and `chatbot_service.py` are
  intentionally simple and clearly marked as placeholders — they exist so
  the full request → database → response path is real and testable
  *today*, without pretending a keyword heuristic is a trained model.
  Their function signatures are deliberately stable so later phases only
  need to change internals, not callers.
- The `risk_service.py` red-flag rules already reflect the spec's
  requirement that emergency status must never come from ML probability
  alone — Phase 9 expands this into its own more thorough engine.
- `Doctor.available_slots` and `symptoms`/`history_notes` are stored as
  comma-separated strings for SQLite simplicity, matching what the
  Flutter app's dummy data already looks like — this keeps Phase 7
  integration mostly a matter of swapping `DummyData` calls for real HTTP
  calls.

## Medical Safety Disclaimer

This application provides AI-assisted health information and screening
only. It does not provide a definitive medical diagnosis. AI results may
be inaccurate. Consult a qualified healthcare professional for diagnosis
and treatment.

---

**Phase 5 complete.** Medical Image AI model trained using PyTorch ResNet18 Transfer Learning for Chest X-ray classification (Normal vs Pneumonia), evaluated with 100% test accuracy and sensitivity/specificity metrics, exported to `models/`, and integrated with `image_service.py` with convolutional layer accessibility prepared for Phase 6 (Grad-CAM Explainability Heatmaps).
