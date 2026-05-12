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
- **Eco impact** tracked per user: `itemsSavedCount`, `co2SavedKg` — **derived on-read** from the user's own `posts` + `jobs` streams (no Cloud Function, no persisted counters). Plan can change later if scale demands it.
- **Mutual rating** after job done (one per direction).
- **AI cost estimator** (feature-flagged): photo → **Supabase Edge Function** `estimate-repair-cost` → Gemini API → `{min, max, confidence}`. Gemini key stays in Supabase env, never in Dart. Currently stubbed client-side; Edge Function not yet built. Plan can change (Cloudflare Workers / Vercel / Cloud Functions all viable swaps).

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
| Serverless | **Supabase Edge Functions** (planned) — `estimate-repair-cost` Gemini proxy. Cloud Functions folder kept as legacy scaffold, not deployed (Spark plan). Plan can change. |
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
- Web build deployed to Firebase Hosting (live at https://integrated-project-ii-group-iv.web.app)
- 3 GitHub Actions workflows verified end-to-end on 2026-05-12:
  - **PR Checks** (analyze + test + functions-lint + deps-audit) — green
  - **Build** (APK + web artifacts on push to main) — green
  - **Deploy** (manual dispatch: hosting / rules / all, both using `FIREBASE_TOKEN` auth) — green
- Golden tests tagged `golden` and excluded from CI runs via `--exclude-tags golden` (cross-OS font drift between Windows-generated PNGs and Linux runners). `dart_test.yaml` declares the tag.
- `flutter analyze` clean, `flutter test` green

**Not yet built — feature work:**

- Auth UI (login, signup, role picker)
- Feed + post detail + new post screens
- Jobs (quote, accept, confirm)
- Chat
- Profile + portfolio
- Ratings
- Eco dashboard + leaderboard (eco values derived on-read from `posts` + `jobs` streams — no backend aggregation)
- AI estimator wiring — **Supabase Edge Function** `estimate-repair-cost` + Gemini key in Supabase env. Currently stubbed client-side. Plan can change (Cloudflare Workers / Vercel / Cloud Functions if Blaze later).
- Supabase RLS policies for the `photo` bucket (currently open until Firebase UID claim bridge is built — bridge itself can be an Edge Function, also planned)
- Cloud Functions = **dropped from active scope**. `functions/` scaffold kept only so `functions-lint` CI job has something to lint; safe to delete if scope shrinks further.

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

Local emulator (Firestore + Auth, no Functions deploy needed):

```bash
firebase emulators:start --only firestore,auth
```

Supabase Edge Function (when built — Gemini proxy for AI estimator):

```bash
supabase functions serve estimate-repair-cost   # local
supabase functions deploy estimate-repair-cost  # deploy to Supabase
```

Cloud Functions folder (`functions/`) is legacy scaffold only; not deployed and not required to run the app. Plan can change — if Blaze ever becomes available, deploying it stays a one-command operation.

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
| `FIREBASE_TOKEN` | rules + indexes deploy + hosting deploy | `firebase login:ci` |
| `FIREBASE_SERVICE_ACCOUNT` | (legacy — kept for fallback) | Firebase console → Project Settings → Service accounts → Generate new private key |

Gemini API key is **not** a GitHub secret. It lives in the Supabase Edge Function env (when that function is built):

```bash
supabase secrets set GEMINI_API_KEY=...    # never commit, never put in Dart
```

Source for the key: <https://aistudio.google.com/apikey>. Plan can change if we swap proxies — the rule "key stays server-side" survives any backend choice.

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
| 2026-05-12 | `estimateRepairCost` Cloud Function → **Supabase Edge Function** `estimate-repair-cost` (planned) | Avoid Blaze upgrade. Supabase free tier includes Edge Functions (500K invocations/mo). Gemini key stays server-side in Supabase env. Plan can change — backend is swappable, the no-direct-Gemini-from-Dart rule is not. |
| 2026-05-12 | `onJobComplete` Cloud Function eco aggregation → **client-side derive-on-read** in `EcoController` | Avoid Blaze. Eco counters computed live from existing `posts` + `jobs` streams instead of persisted on `users` doc. Plan can change if read volume becomes problematic at scale. |

---

## License

Private — coursework for Integrated Project II.
