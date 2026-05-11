# Integrated Project II — RepairApp

[![PR Checks](https://github.com/punkharb/Integrated-Project-II/actions/workflows/pr.yml/badge.svg)](https://github.com/punkharb/Integrated-Project-II/actions/workflows/pr.yml)
[![Build](https://github.com/punkharb/Integrated-Project-II/actions/workflows/build.yml/badge.svg)](https://github.com/punkharb/Integrated-Project-II/actions/workflows/build.yml)
[![Deploy](https://github.com/punkharb/Integrated-Project-II/actions/workflows/deploy.yml/badge.svg)](https://github.com/punkharb/Integrated-Project-II/actions/workflows/deploy.yml)

Flutter + Firebase marketplace fighting excessive waste. Customers post broken or unused items to **sell** (meet-up) or **request repair** (on-site). Mechanics quote a price, both parties confirm completion, both rate.

**SDG alignment:** SDG 12 (Responsible Consumption), SDG 13 (Climate Action).

> Live: <https://integrated-project-ii-group-iv.web.app> · Repo: <https://github.com/punkharb/Integrated-Project-II>

---

## What it does

- **Customer** posts an item with photos, price, category, location. Picks `sell` or `repair_request`.
- **Mechanic** browses feed, submits a quote, opens chat, accepts the job, confirms completion.
- **Eco impact** tracked per user: `itemsSavedCount`, `co2SavedKg` (aggregated by Cloud Function when functions are live).
- **Mutual rating** after job done (one per direction).
- **AI cost estimator** (feature-flagged, Blaze-only): photo → Gemini via Cloud Function → `{min, max, confidence}`.

Two roles, locked at signup: `customer`, `mechanic`. Cash on completion — no payment SDK.

---

## Tech stack

| Layer | Choice |
|---|---|
| UI | Flutter (Android + Web) |
| State | Riverpod 2.x |
| Nav | GoRouter |
| Auth | Firebase Authentication (Email/Password) + biometric gates (`local_auth`) |
| DB | Cloud Firestore |
| File storage | **Supabase Storage** (single public bucket `photo`) |
| Functions | Cloud Functions (TypeScript) — scaffolded, deploy deferred until Blaze |
| Observability | Firebase Crashlytics (`kIsWeb` guard) |
| Flags | Firebase Remote Config |
| Offline cache | Hive (`app_prefs` box) |
| CI | GitHub Actions |

Architecture: Clean Architecture per feature. `lib/features/<name>/{data,domain,presentation}/`. Domain is plain Dart, no Flutter or Firebase imports.

---

## Project state

**Done — foundation ready for feature work:**

- Flutter scaffold with 8 empty feature folders (`auth`, `posts`, `jobs`, `chat`, `profile`, `ratings`, `eco`, `ai_estimator`)
- `lib/core/` with Hive services, theme tokens, GoRouter skeleton, Riverpod provider stubs
- Firebase project provisioned + Auth (Email/Password) enabled
- Firestore rules + 5 composite indexes deployed
- Supabase bucket `photo` (public) created
- Web build deployed to Firebase Hosting
- 3 GitHub Actions workflows (PR Checks, Build, Deploy) all green
- `flutter analyze` clean, `flutter test` green

**Not yet built — feature work:**

- Auth UI (login, signup, role picker)
- Feed + post detail + new post screens
- Jobs (quote, accept, confirm)
- Chat
- Profile + portfolio
- Ratings
- Eco dashboard + leaderboard
- AI estimator wiring (also requires Blaze + Gemini key)
- Supabase RLS policies for the `photo` bucket (currently open until Firebase UID claim bridge is built)
- Cloud Functions deploy (`estimateRepairCost`, `onJobComplete`)

---

## Run locally

Prerequisites: Flutter SDK ≥ 3.10.7, Node 20, Firebase CLI, gh CLI.

```bash
flutter pub get
flutter analyze              # must be clean
flutter test                 # must be green
flutter run -d chrome        # web
flutter run                  # mobile (Android device or emulator)
```

Functions (when Blaze available):

```bash
cd functions
npm ci
npm run build
firebase emulators:start     # local Firestore + Auth + Functions
```

---

## Deploy

**Hosting + rules — via CI (manual dispatch):**

```bash
gh workflow run Deploy -f target=all      # hosting + rules
gh workflow run Deploy -f target=hosting
gh workflow run Deploy -f target=rules
```

**Manual from local:**

```bash
flutter build web --release
firebase deploy --only hosting,firestore:rules,firestore:indexes \
  --project integrated-project-ii-group-iv
```

---

## Required secrets (GitHub Actions)

| Name | Purpose | Source |
|---|---|---|
| `FIREBASE_TOKEN` | rules + indexes deploy | `firebase login:ci` |
| `FIREBASE_SERVICE_ACCOUNT` | Hosting deploy | Firebase console → Project Settings → Service accounts → Generate new private key |
| `GEMINI_API_KEY` | AI estimator (deferred) | <https://aistudio.google.com/apikey> |

Service account also needs these GCP IAM roles (grant once):

- `Firebase Admin`
- `Firebase Hosting Admin`

---

## Contributor setup

One-time after clone:

```bash
git config core.hooksPath scripts    # enable dart format pre-commit hook
flutter pub get
cd functions && npm ci && cd ..
```

---

## Documentation

- **`CLAUDE.md`** — lean entry point: commands, architecture, gotchas, DO-NOT list, quality gates
- **`docs/projectscope.md`** — full blueprint: schema, RBAC matrix, route table, state machine, RBAC gotchas
- **`.claude/agents/`** — 5 scoped subagents (architect, flutter_engineer, firebase_specialist, qa_engineer, security)
- **`skills/`** — scaffolders for new features + tests

---

## Architecture overrides

| Date | Change | Reason |
|---|---|---|
| 2026-05-11 | Firebase Storage → Supabase Storage | User preference; Supabase free tier covers MVP photo storage |
| 2026-05-11 | Cloud Functions deploy deferred | Stay on Spark plan (no Blaze billing) until AI estimator + eco aggregation are needed |
| 2026-05-11 | 3 buckets (posts/portfolio/tmp) → 1 bucket `photo` with path prefixes | User created single bucket; path-prefix RLS replaces per-bucket policies |

---

## License

Private — coursework for Integrated Project II.
