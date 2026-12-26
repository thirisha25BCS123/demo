# PlayPath

A calm, offline-first milestone companion for families with children aged 0–5.
PlayPath helps parents, guardians, and caregivers celebrate development,
capture everyday moments, and find screen-free play ideas — on Android and on
any modern browser.

Built with Flutter and Material 3, with one responsive codebase for phone,
tablet, and desktop web.

---

## What's inside

| Area | Capability |
|---|---|
| **Milestones** | 0–5 catalogue across physical, cognitive, language, social, and emotional development; age-wise physical progress, emerging / achieved states, dates, and notes |
| **Children** | Multiple child profiles with names, birthdays, private profile photos, live age labels in years/months/days, age bands, preterm-adjusted age, and per-child progress |
| **Dashboard** | Child photo and age, colorful stage progress, personalized developmental summaries, next milestones, and recent journal/milestone activity |
| **Play ideas** | Screen-free activities matched to the current age band; age-based views refresh on app resume and at local midnight |
| **Reminders** | Opt-in daily milestone and activity nudges with configurable types and time; Android local scheduling and browser notifications while PlayPath is open |
| **Journal** | Dated, editable observations with search, developmental-area filters, author, and linked milestone history |
| **Parent education & guidance** | Categorized development guides with saved bookmarks; age-band conversation starters, practical next steps, and clearly scoped official service directories |
| **Caregiver circle** | Owner, Guardian, Caregiver, and Viewer roles with least-privilege RBAC |
| **Onboarding** | First-run welcome; Get Started opens parent registration; returning parents sign in to their local account |
| **Parent account** | Validated email/password login, logout, optional secure remembered session, salted PBKDF2 password hash, and persisted failed-login lockout |
| **Privacy** | PIN app lock, auto-lock on backgrounding, lockout after failed attempts |
| **Data** | Offline-first local storage, schema migration, privacy-safe JSON export |
| **Platforms** | Android, responsive web (PWA metadata), Material 3 light + dark |

Reminders request notification permission only when enabled. Android uses
inexact local scheduling and restores scheduled reminders after a device
restart. Browser reminders require the page to remain open; notification
messages use counts and age bands rather than child names.

## Quick start

```bash
cd Source-Code
flutter pub get
flutter run -d chrome --web-port=8080   # web
flutter run                            # connected Android device
```

Requirements: Flutter 3.50+ and Dart 3.14+.

Quality gates:

```bash
flutter analyze
flutter test
flutter build web --release
```

An Android build additionally needs Android SDK platform 37 and a JDK 17+
installation (`JAVA_HOME`). A release build also needs your own signing
keystore before publishing.

## Architecture at a glance

```
lib/
├── main.dart                 # bootstrap + global error guards
├── app/                      # root shell, lifecycle, AppController
├── core/                     # config, DI, errors, logging, security, theme, utils
├── data/                     # repository contract, local implementation, seed data
├── features/
│   ├── activities/           # play ideas
│   ├── education/            # articles, bookmarks, guidance prompts, and resources
│   ├── milestones/           # catalogue, domain models, dashboard, detail sheet
│   ├── onboarding/           # first-run welcome and family setup entry
│   ├── reminders/            # age-matched local notification scheduling
│   ├── settings/             # family, security, reminders, PIN flows
│   └── timeline/             # journal & memories
└── shared/widgets/           # adaptive shell and reusable UI components
```

- **UI → AppController → PlayPathRepository → storage.** Screens never touch
  persistence directly.
- **Repository interface** keeps the domain independent of storage, so a
  cloud-sync backend can be introduced without changing screens.
- **Explicit dependency injection** through `ServiceLocator` (no mutable
  global singletons).
- **Responsive by width:** bottom navigation below 720 px, navigation rail up
  to 1100 px, expanded branded sidebar above it.

See [ARCHITECTURE.md](ARCHITECTURE.md) for the layer rules and extension
points, and [SECURITY.md](SECURITY.md) for the threat model.

## Data & privacy

PlayPath is local-first and does not send family data to a server. The stored
snapshot is encrypted with AES-256-GCM using a key held in platform secure
storage (Android Keystore / WebCrypto). The caregiver PIN is stored only as a
salted PBKDF2-HMAC-SHA256 hash. Parent registration also stores only a salted
PBKDF2-HMAC-SHA256 password hash in platform secure storage. Parent accounts
and remembered sessions are device-local and do not sync across devices. A
remembered session is opt-in and ends when the parent logs out. Password
recovery is unavailable until a verified recovery service is configured;
PlayPath will not reset a local password without verifying account ownership.
Child profile photos are resized during selection, limited to 1 MB, and stored
inside the encrypted family snapshot. Family JSON exports include child photos
and other family details, so share exported files carefully. Exports omit
credentials, session state, salts, PIN hashes, and encryption keys.

PlayPath is a family journal and milestone prompt, **not a medical device**.
It does not diagnose developmental delay. Its age-band conversation starters
are not screening or pass/fail criteria. Discuss concerns with a qualified
health professional. Linked early-intervention contact directories are labeled
by region; U.S. program eligibility and services vary by state or territory.

## License

Private project. All rights reserved unless a licence is added.
