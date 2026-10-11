# MedVision AI — Mobile (Phase 1 + Phase 2: Flutter Frontend + Firebase Authentication)

AI-Assisted Health Analysis & Medical Image Analysis — college project.

This is **Phase 1 only**: a complete, premium, fully-navigable Flutter
frontend running entirely on **dummy data**. No backend, no database, no
Firebase yet — those arrive in later phases per the project's development
plan.

## What's included in Phase 1

- Centralized design system: `AppColors`, `AppTypography`, `AppSpacing`,
  `AppRadius`, `AppShadows`, `AppTheme` (light + dark)
- Splash screen, 3-page onboarding
- Login, Register, Forgot Password (UI only — Firebase Auth wired in Phase 2)
- Bottom-nav shell: Home, Analysis, Chat, Appointments, Profile
- Home dashboard with hero AI card, quick actions, recent analysis,
  upcoming appointment, health overview, medication reminders
- 6-step Symptom Assessment flow + AI result screen
- Image upload/analysis flow + result screen with Grad-CAM placeholder
  panes and the required explanatory disclaimer
- AI Chatbot UI (canned local responses for now — real chatbot service in
  Phase 8)
- Appointments: doctor list, doctor profile, slot booking, my appointments
- PDF Reports list (stubbed — real PDF generation in Phase 11)
- Health History timeline with All / Symptoms / Images / Appointments /
  Reports filters
- Profile: family profiles, dark mode toggle, language picker
  (English / Hindi / Gujarati — full translations land in Phase 12), logout
- Dedicated Emergency screen with **CALL 108**
- Reusable widget library: `PrimaryButton`, `SecondaryButton`,
  `AIAnalysisCard`, `RiskBadge`, `SymptomChip`, `DoctorCard`,
  `AppointmentCard`, `HealthMetricCard`, `ReportCard`, `ImageUploadCard`,
  `ChatBubble`, `SectionHeader`, `EmptyState`, `ErrorState`, `LoadingState`,
  `EmergencyCard`, `MedicalDisclaimer`
- Loading (shimmer), empty, and error states throughout
- Light mode + dark mode

## What's included in Phase 2

- **Firebase Authentication** — the only Firebase service used (no
  Firestore, no Firebase Storage):
  - Register with email/password (`AuthService.registerWithEmail`)
  - Login with email/password (`AuthService.signInWithEmail`)
  - Logout (with a confirmation dialog on the Profile screen)
  - Forgot password → real Firebase password-reset email
  - Email verification: registering sends a verification email and routes
    to a dedicated `EmailVerificationScreen` (resend + "I've verified" +
    "use a different account")
  - Auth state persistence: `AuthProvider` listens to
    `FirebaseAuth.authStateChanges()`, so the Splash screen now routes to
    Home (if verified), Email Verification (if not), or Onboarding (if
    signed out) — instead of always going to Onboarding
  - Friendly error messages mapped from `FirebaseAuthException` codes
    (wrong password, email already in use, weak password, network error,
    etc.) shown via SnackBars
- Profile screen now reads the real Firebase user's name/email instead of
  dummy data, and Log Out actually signs out of Firebase

**Not implemented yet (by design, per the phased build plan):** FastAPI
backend, SQLite database, the symptom/image AI models, Grad-CAM
computation, the real chatbot/knowledge base, the risk engine, local
notifications wiring, PDF generation, and full localization. Everything
except auth still runs against `lib/core/data/dummy_data.dart`.

## Project structure

```
mobile/
├── lib/
│   ├── main.dart
│   ├── firebase_options.dart  # PLACEHOLDER — regenerate with `flutterfire configure`
│   ├── core/
│   │   ├── theme/        # AppColors, AppTypography, AppSpacing, AppRadius, AppShadows, AppTheme
│   │   ├── widgets/       # All reusable components
│   │   ├── models/        # Plain Dart models mirroring future Pydantic schemas
│   │   ├── data/          # dummy_data.dart — mock data source for screens with no backend yet
│   │   └── routes/        # AppRoutes route-name constants
│   ├── services/
│   │   └── auth_service.dart   # Only file that talks to FirebaseAuth directly
│   ├── providers/         # ThemeProvider, LocaleProvider, AuthProvider
│   └── features/
│       ├── splash/          # now routes based on real Firebase auth state
│       ├── onboarding/
│       ├── auth/             # login, register, forgot password, email verification
│       ├── navigation/      # bottom-nav shell
│       ├── home/
│       ├── symptoms/        # multi-step flow + result
│       ├── images/          # upload + result (Grad-CAM placeholder)
│       ├── chat/
│       ├── appointments/    # list, doctor detail, booking
│       ├── reports/
│       ├── history/
│       ├── profile/
│       └── emergency/       # CALL 108 screen
├── assets/
│   ├── images/
│   └── icons/
├── pubspec.yaml
└── analysis_options.yaml
```

## Prerequisites

- Flutter SDK (stable channel) — https://docs.flutter.dev/get-started/install
- Android Studio or VS Code with the Flutter/Dart extensions
- An Android emulator, iOS simulator, or physical device

## Setup

### 1. Get packages

```bash
cd mobile
flutter pub get
```

### 2. Generate native platform folders (if you haven't already)

This project was hand-built file-by-file (no `flutter create` was run to
produce it), so `android/`, `ios/`, and `web/` don't exist yet. Generate
them in place — this is safe and will **not** touch `lib/` or
`pubspec.yaml`:

```bash
flutter create .
```

### 3. Phase 2: Firebase Authentication setup

`lib/firebase_options.dart` in this repo is a **placeholder** — the app
will build, but `Firebase.initializeApp()` will throw at runtime until you
point it at your own (free) Firebase project.

> **Note:** `lib/firebase_options.dart`, `android/app/google-services.json`,
> and `ios/Runner/GoogleService-Info.plist` are gitignored in this repo
> (it's public — those files contain a real project's API keys/IDs).
> Template versions are committed as `*.example` for reference. You'll
> generate your own real copies in step 4 below — this is normal and
> expected, not something broken in the checkout.

1. Create a free Firebase project at https://console.firebase.google.com
   (no billing/blaze plan required for Authentication).
2. In the Firebase console, open **Authentication → Sign-in method** and
   enable the **Email/Password** provider.
3. Install the FlutterFire CLI (one-time):
   ```bash
   dart pub global activate flutterfire_cli
   ```
4. From inside `mobile/`, run:
   ```bash
   flutterfire configure
   ```
   Select your Firebase project, then select the platforms you want
   (Android / iOS / Web). This will:
   - overwrite `lib/firebase_options.dart` with your real project's values
   - add `android/app/google-services.json`
   - add `ios/Runner/GoogleService-Info.plist`
   - register the Android/iOS/web apps in your Firebase project

That's it — no other code changes are needed; `main.dart` already calls
`Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`.

## Run

```bash
flutter run
```

Select your target device when prompted, or run against a specific one:

```bash
flutter devices
flutter run -d <device_id>
```

## Testing Phase 2

With `flutterfire configure` complete and the app running:

1. **Register** — create an account with a real email you can access.
   You should land on the "Verify your email" screen and receive an email
   from Firebase within a minute or two.
2. **Resend email** — tap "Resend Email" on that screen; button should
   disable for a 30s cooldown.
3. **Verify** — click the link in the email, come back to the app, tap
   "I've Verified — Continue". You should land on the Home dashboard.
4. **Logout** — Profile → Log Out → confirm. You should land back on
   Login.
5. **Login with wrong password** — confirm you see a friendly "Incorrect
   email or password" SnackBar, not a raw exception.
6. **Forgot password** — enter your email on the Forgot Password screen;
   confirm you receive a real Firebase reset email.
7. **Relaunch the app while logged in** — you should skip Onboarding/Login
   entirely and land straight on Home (auth state persisted).
8. **Register with an already-used email** — confirm you see "An account
   already exists with that email."

## Notes for graders / next phases

- All screens read from `DummyData` — nothing here calls a network. This
  keeps development at **₹0 cost** and fully offline, per project
  requirements.
- Every screen showing an AI-style result (`SymptomResultScreen`,
  `ImageResultScreen`) already displays the mandatory medical disclaimer
  via the shared `MedicalDisclaimer` widget — this must stay in place when
  real model output replaces the dummy data in later phases.
- The Emergency screen and `EmergencyCard` widget are ready to be
  triggered automatically once the real risk/urgency engine (Phase 9) is
  built — for now they're reachable via the home dashboard's emergency
  icon.
- `pubspec.yaml` already lists the dependencies later phases will need
  (Firebase Auth, `flutter_local_notifications`, `speech_to_text`, etc.);
  a few are commented out until their phase begins so `flutter pub get`
  stays fast and dependency-free until needed.

## Medical Safety Disclaimer

This application provides AI-assisted health information and screening
only. It does not provide a definitive medical diagnosis. AI results may
be inaccurate. Consult a qualified healthcare professional for diagnosis
and treatment.

- `AuthService` is the single seam between the app and `firebase_auth` —
  when the FastAPI backend arrives (Phase 3), it will verify the Firebase
  ID token (`user.getIdToken()`) on each request; no auth code in the
  screens/providers should need to change for that.

---

**Phase 2 complete.** Waiting for confirmation before starting Phase 3
(FastAPI + SQLite backend structure).
