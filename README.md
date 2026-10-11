# MedVision AI

# MedVision AI

AI-Assisted Health Analysis & Medical Image Analysis — College Project.

MedVision AI is a Flutter + FastAPI application that provides AI-assisted
health information, symptom analysis, medical image analysis, Grad-CAM
explainability, skin-lesion screening, and an AI health assistant.

> IMPORTANT MEDICAL DISCLAIMER
>
> This application provides AI-assisted health information and screening only.
> It does not provide a definitive medical diagnosis. AI results may be
> inaccurate. Users should consult a qualified healthcare professional for
> diagnosis and treatment.


This repository is being built **one phase at a time**. See
`mobile/README.md` for what's implemented so far.

## Project Status

- [x] Phase 1 — Flutter frontend
- [x] Phase 2 — Firebase Authentication
- [x] Phase 3 — FastAPI + SQLite backend
- [x] Phase 4 — Symptom AI model
- [x] Phase 5 — Medical Image AI model
- [x] Phase 6 — Grad-CAM explainability
- [x] Phase 7 — Flutter ↔ FastAPI integration
- [x] Phase 8 — Gemini AI chatbot
- [x] Phase 9 — Risk engine & Emergency CALL 108
- [x] Phase 10 — Appointments, medication reminders, notifications
- [x] Phase 11 — Reports, history, dashboard
- [x] Phase 12 — Multilingual support, voice input, family profiles
- [ ] Phase 13 — Testing, security, bug fixing
- [ ] Phase 14 — APK, documentation, final presentation

# Important Handover Note

Phases 1–12 have already been implemented and tested.

The project handover now starts from Phase 13.

Before changing existing code, please understand the existing architecture,
API routes, model services, Firebase authentication, and Flutter API services.

The existing Phase 1–12 functionality should continue working while
implementing Phases 13–14.

## Setup steps needed once, after pulling Phase 9–12 changes

- Backend: `pip install -r backend/requirements.txt` (adds `reportlab` for
  PDF report generation).
- Mobile: `flutter pub get` — this now also triggers `flutter gen-l10n`
  (Phase 12's `generate: true` in `pubspec.yaml`), which generates
  `AppLocalizations` from `lib/l10n/app_*.arb`. No other new packages were
  added anywhere in Phases 9–12; `flutter_local_notifications`, `timezone`,
  `flutter_localizations`, `intl`, and `speech_to_text` were all already
  declared in `pubspec.yaml` but unused until their respective phases.
- Android: `mobile/android/app/src/main/AndroidManifest.xml` needs the
  notification permissions/receivers from Phase 10 and the `RECORD_AUDIO`
  permission + speech-recognition `<queries>` entry from Phase 12 — merge
  them in if you're working from an older manifest.
- iOS: `mobile/ios/Runner/Info.plist` needs `NSMicrophoneUsageDescription`
  and `NSSpeechRecognitionUsageDescription` (Phase 12, voice input) or iOS
  will silently refuse to prompt for microphone access at all.
- Known assumptions worth revisiting in Phase 13+:
  - Reminders are hardcoded to the `Asia/Kolkata` timezone
    (`notification_service.dart`).
  - Mobile API services all point at `http://127.0.0.1:8000` — fine for
    local dev, needs an env-based base URL before a real device/release
    build.
  - `ProfileProvider`'s active-profile selection is in-memory only — it
    resets to "Self" on every app restart (no `shared_preferences` yet).
  - Multilingual coverage is a representative slice (~42 keys: common
    actions, bottom nav, Home, Emergency), not the whole app — most
    screens are still hardcoded English. See the Phase 12 section below
    for exactly what's covered.
  - Hindi/Gujarati translations were written without a native-speaker
    review pass.

## ₹0 Development

This project is built entirely with free/open-source tools: Flutter,
Python/FastAPI, SQLite, scikit-learn, TensorFlow/PyTorch, and (later)
Firebase Authentication only — no paid cloud services required.

## Medical Safety Disclaimer

This application provides AI-assisted health information and screening
only. It does not provide a definitive medical diagnosis. AI results may
be inaccurate. Consult a qualified healthcare professional for diagnosis
and treatment.

>Phase 1 — Flutter Frontend

The Flutter application contains the main user interface and navigation.

Implemented screens/features include:

Splash screen
Onboarding
Login
Register
Forgot Password
Email Verification
Home Dashboard
Symptom Assessment
Image Analysis
Skin Lesion Analysis
AI Chatbot
Appointments
Reports
Health History
Profile
Family Profiles UI
Emergency Screen
CALL 108 interface
Light/Dark Theme
Reusable UI components

The initial UI was developed using dummy data before backend integration.

>Phase 2 — Firebase Authentication

Firebase Authentication is used for:

Registration
Login
Logout
Forgot Password
Email Verification
Resend Verification Email
Persistent Authentication State
Authentication Error Handling

Firebase is currently used for Authentication.

The backend does not use Firestore or Firebase Storage.

>Phase 3 — FastAPI + SQLite

The backend uses:

Python
FastAPI
SQLAlchemy
SQLite
Pydantic
Firebase Admin SDK

The backend provides:

Authentication verification
User/profile management
Symptom analysis
Image analysis
Skin analysis
Chatbot
Doctors
Appointments
Medications
Health records
Reports
History

>Phase 4 — Symptom AI

The symptom checker uses a trained machine-learning model.

## Dataset:

Training.csv
Testing.csv

## Training dataset:

4920 rows
133 columns
132 symptom features
1 prognosis column

## Important model files:

backend/models/symptom_model.pkl
backend/models/label_encoder.pkl
backend/models/symptom_columns.pkl

The current backend uses KNN for prediction.

>Phase 5 — Medical Image AI

The chest X-ray model uses:

PyTorch
ResNet18
Transfer Learning

Classes:

Normal
Pneumonia

Model:

# backend/models/image_model.pth

The model is integrated with the FastAPI image-analysis service.

>Phase 6 — Grad-CAM

Grad-CAM explainability has been implemented for the chest X-ray model.

Current target layer:

model.layer4[-1]

The system generates a heatmap showing the regions that contributed to
the model prediction.

Generated heatmaps are stored in:

backend/heatmaps/

The Flutter result screen displays the original image and Grad-CAM result.

>Skin Lesion AI

A skin-lesion screening model has also been integrated.

Model:

ResNet18

Model file:

# backend/models/skin_model.pth

Classes:

akiec
bcc
bkl
df
mel
nv
vasc

This is an AI-assisted screening system and not a definitive diagnosis.

>Phase 7 — Flutter ↔ FastAPI Integration

Flutter communicates with FastAPI through Dio-based API services.

Main services include:

mobile/lib/services/auth_service.dart
mobile/lib/services/symptom_api_service.dart
mobile/lib/services/image_api_service.dart
mobile/lib/services/chat_api_service.dart

Firebase ID tokens are sent to protected FastAPI endpoints.

Development backend:

## http://127.0.0.1:8000

>Phase 8 — Gemini AI Chatbot

The chatbot uses the Google Gemini API.

Architecture:

Flutter Chat Screen
        |
        v
ChatApiService
        |
        v
POST /api/chat
        |
        v
FastAPI chatbot route
        |
        v
chatbot_service.py
        |
        v
Gemini API
        |
        v
AI Response
        |
        v
Flutter

The chatbot supports:

General health questions
Symptom-related questions
Disease explanations
Health education
Follow-up questions
Markdown responses
Chat sessions
Chat history

The chatbot uses flutter_markdown_plus to render Gemini Markdown responses.

The current Gemini configuration uses:

gemini-3.6-flash

The backend also contains fallback handling for temporary API failures.

>>Current Working Baseline

The following functionality has been tested:

Flutter UI                         ✅
Firebase Authentication            ✅
FastAPI Backend                    ✅
SQLite Database                    ✅
Firebase ID Token Verification     ✅
Symptom AI                         ✅
Chest X-ray AI                     ✅
Grad-CAM                           ✅
Skin Lesion AI                     ✅
Flutter ↔ FastAPI                  ✅
Gemini AI Chatbot                  ✅
Markdown Chat Rendering            ✅
Long Gemini Responses              ✅
Chat Typing Indicator              ✅

>Phase 9 — Risk Engine & Emergency CALL 108

Status: implemented.

Risk logic lives in `backend/app/services/risk_service.py`
(`assess_symptom_risk`, `assess_image_risk`) and was already wired into
`routes/symptoms.py` / `routes/images.py` before this phase — every
assessment gets a `risk_level` of LOW / MODERATE / HIGH / EMERGENCY, and
ML confidence alone can never produce an EMERGENCY result (only rule-based
red-flag symptoms can).

What Phase 9 closed off on the Flutter side was confirming the wiring
end-to-end:

Symptoms / AI Result
        |
        v
Risk Engine (backend)
        |
   +----+----+---------+
   |         |         |
   v         v         v
 LOW      MODERATE  EMERGENCY
                       |
                       v
        symptom_result_screen.dart / image_result_screen.dart
                       |
                       v
              AppRoutes.emergency
                       |
                       v
               emergency_screen.dart → tel:108

`emergency_screen.dart` launches the device dialer with a fallback error
message if `tel:` isn't handled. Existing medical disclaimers and
emergency UI were not modified.

Not done yet: MODERATE/HIGH risk levels only show a badge, with no
follow-up nudge ("see a doctor soon"-style messaging). Automated tests
for the risk engine's edge cases also don't exist yet — worth adding in
Phase 13.

>Phase 10 — Appointments, Medications & Notifications

Status: implemented.

Appointments:

mobile/lib/services/appointment_api_service.dart
mobile/lib/features/appointments/appointments_screen.dart
mobile/lib/features/appointments/book_appointment_screen.dart
mobile/lib/features/appointments/doctor_detail_screen.dart

"Find Doctors" calls `GET /api/doctors`, "My Appointments" calls
`GET /api/appointments`, and booking a slot calls `POST /api/appointments`.
All three replaced the `DummyData.doctors` / `DummyData.appointments` the
screens used before.

Medications:

mobile/lib/services/medication_api_service.dart
mobile/lib/features/medications/manage_medications_screen.dart (new screen —
    the old "Manage" button on Home was previously a no-op)

The Home screen's "Medication Reminder" section now loads from
`GET /api/medications` instead of `DummyData.medications`, and the new
Manage screen adds/removes medications against the real API.

Notifications:

mobile/lib/services/notification_service.dart

Wraps `flutter_local_notifications` + `timezone` (both were already in
`pubspec.yaml`, unused, before this phase). Medication reminders repeat
daily per dose time parsed from the medication's `time` field (e.g.
"8:00 AM, 8:00 PM"); appointment reminders fire once, 30 minutes before
the booked slot. Initialized and permission-requested once at app start
in `main.dart`.

Known simplification: reminders are hardcoded to the `Asia/Kolkata`
timezone rather than detecting the device's IANA zone (would need an
extra plugin) — fine given the app is India-only (CALL 108, Hindi/Gujarati
languages), but flagged here in case that assumption changes later.

Not done yet: there's no cancel-appointment UI, so
`NotificationService.cancelAppointmentReminder()` exists but nothing
calls it yet.

>Phase 11 — Reports, History & Dashboard

Status: implemented.

History:

mobile/lib/services/history_api_service.dart
mobile/lib/features/history/history_screen.dart

The timeline merges symptoms (`GET /api/symptoms/history`), images
(`GET /api/images/history`), reports (`GET /api/reports`), and
appointments (reusing `AppointmentApiService` from Phase 10) via
`Future.wait`, sorted newest-first. Replaced `DummyData` entirely. If any
one of the four calls fails, the whole timeline shows a retry rather than
silently dropping a category.

Reports & PDF generation:

backend/app/services/report_service.py  (real PDF via reportlab —
    replaces the old file_path=None stub)
backend/app/routes/reports.py           (generates the PDF on create;
    adds GET /api/reports/{id}/download)
mobile/lib/services/report_api_service.dart
mobile/lib/features/reports/reports_screen.dart
mobile/lib/features/reports/generate_report_sheet.dart (new — picks a past
    symptom check or image analysis to turn into a report)

`POST /api/reports` now renders an actual PDF (patient info, a
type-specific results section, and the medical disclaimer) into
`backend/reports/report_{id}.pdf` and stores the real path. Requires
`pip install -r backend/requirements.txt` for `reportlab`. There's no
in-app PDF viewer in this project, so "View"/"Share" on the Reports screen
both download the PDF bytes and hand them to the system share sheet
(`share_plus`) rather than rendering inline — a real in-app preview would
need an added PDF-viewer package.

Dashboard:

mobile/lib/features/home/home_screen.dart

"Recent Analysis" and "Upcoming Appointment" now load real data
(`HistoryApiService` / `AppointmentApiService`) instead of `DummyData`,
with proper empty states for new users who have neither yet.

Backend tests updated: `backend/tests/test_misc_routes.py`'s report test
previously asserted `file_path is None` (testing the Phase 3 stub
directly) — updated to check a real PDF is written and downloadable, plus
two new tests for ownership checks and 404s. Full suite run: 28 passed,
3 pre-existing failures unrelated to this phase (1 fixture-isolation issue
that also fails on unmodified code, 2 chatbot tests blocked by sandboxed
network egress to the Gemini API).

>Phase 12 — Multilingual, Voice & Family Profiles

Status: implemented (Family Profiles and Voice input complete;
Multilingual is a representative slice — see below).

Family Profiles:

backend/app/schemas/profile.py        (new)
backend/app/routes/profiles.py        (new — GET/POST /api/profiles,
    DELETE /api/profiles/{id})
backend/tests/test_profiles.py        (new — 5 tests)
mobile/lib/services/profile_api_service.dart
mobile/lib/providers/profile_provider.dart

There was no profiles CRUD API at all before this phase — only the
internal `resolve_profile`/`get_default_profile` helpers used to default
everything to "Self". `POST /api/profiles` only accepts Parent/Child/Other
("Self" is reserved for the one auto-created profile per user); `DELETE`
blocks removing Self and cascades to delete everything else a family
member's profile owns. `profile_screen.dart`'s Family Profiles row now
lists real profiles, switches the active one (tap), adds one (the "Add"
action), and removes one (long-press, with a cascade-delete confirmation).

`ProfileProvider.activeProfileId` is threaded through every profile-scoped
service — appointments, medications, history, reports, symptoms, images,
skin — via an optional `profileId` parameter on each `*_api_service.dart`
method. Two limitations worth knowing: the active profile is in-memory
only (resets to Self on app restart — no persistence yet), and switching
profiles doesn't auto-refresh screens that are already open in the
background (pull-to-refresh or reopening the screen picks up the change).

Voice input:

mobile/lib/core/widgets/voice_text_field.dart   (new, reusable)
mobile/lib/features/symptoms/symptom_flow_screen.dart (medical-history
    step now uses it)
mobile/android/app/src/main/AndroidManifest.xml  (RECORD_AUDIO permission
    + speech-recognition <queries> entry for Android 11+)
mobile/ios/Runner/Info.plist  (NSMicrophoneUsageDescription +
    NSSpeechRecognitionUsageDescription)

Wraps `speech_to_text` (was in `pubspec.yaml`, unused, before this). The
mic button dictates into the medical-history free-text field, appending
to whatever's already typed. Scoped to that one field deliberately — it's
the only genuinely free-text input in the symptom flow; everything else
is taps/sliders/chips. `VoiceTextField` is a drop-in reusable widget for
wherever else free text shows up later.

Multilingual:

mobile/l10n.yaml                       (new)
mobile/lib/l10n/app_en.arb / app_hi.arb / app_gu.arb   (new — 42 keys
    each, verified identical key sets across all three)
mobile/pubspec.yaml                    (generate: true)
mobile/lib/main.dart                   (AppLocalizations.delegate wired
    into MaterialApp)
mobile/lib/features/navigation/main_nav_screen.dart   (bottom nav labels)
mobile/lib/features/emergency/emergency_screen.dart   (fully localized)
mobile/lib/features/home/home_screen.dart             (mostly localized)

Honest scope note: this is infrastructure plus a representative slice —
common actions, bottom nav, and two screens (Emergency fully, Home mostly)
proven end-to-end (ARB → generated AppLocalizations → LocaleProvider →
visible text). The other ~20 screens (Appointments, History, Reports,
Medications, Profile, the rest of the symptom flow, Auth, Chat, etc.) are
still 100% hardcoded English. Extending coverage to the rest of the app is
a real, mechanical, multi-session effort — not done here. Hindi/Gujarati
translations are mine, not reviewed by a native speaker; treat them as a
first draft.

Not verified by a compiler: there's no Flutter SDK in the environment this
was built in, so none of Phase 12 (or 9–11's Flutter changes) has been run
through `flutter analyze` or `flutter pub get`. The backend changes in
these phases were run against the real pytest suite; the Flutter changes
were only traced manually. Worth a close look, especially the l10n
codegen step, before treating this as done-done.

>Phase 13 — Testing & Security

Final testing should cover:

Authentication
Authorization
User data isolation
API validation
Image uploads
AI models
Gemini API failures
Database operations
Emergency flows
Appointments
Notifications
Reports
Flutter UI

Security checks:

[ ] No API keys committed
[ ] No serviceAccountKey.json committed
[ ] Firebase token verification works
[ ] Users cannot access another user's data
[ ] Uploaded files are validated
[ ] Internal paths are not exposed
[ ] AI results are presented as screening/information

>Phase 14 — APK & Final Presentation

Final tasks:

APK generation
Final UI testing
Bug fixing
Documentation
Architecture diagrams
Database diagrams
AI model documentation
API documentation
Testing documentation
Presentation
Final project demo
Running the Project
Backend

>>Open a terminal:

cd F:\Downloads\SGP-Sem-7-main\backend
# python -m uvicorn app.main:app --reload

Backend:

http://127.0.0.1:8000

Swagger:

http://127.0.0.1:8000/docs
Flutter

>>Open another terminal:

cd F:\Downloads\SGP-Sem-7-main\mobile
flutter pub get
flutter run -d edge
Important Development Rule

### Use two terminals:

Terminal 1:
FastAPI Backend

Terminal 2:
Flutter App

## The backend must be running for:

Symptom analysis
X-ray analysis
Skin analysis
Chatbot
Backend history
Appointments
Other API-connected features
Important Security Files

# Never commit:

backend/.env
backend/serviceAccountKey.json

These may contain secrets or private credentials.

# Never put:

GEMINI_API_KEY
Firebase service account credentials

directly into source code.