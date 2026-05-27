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

---

## Requirements Compliance Report

> **Audit date:** 2026-05-27 · Audited by 4 parallel agents against the Integrated Project II rubric.

### Legend

| Symbol | Meaning |
|---|---|
| ✅ | Fully compliant |
| ⚠️ | Partially compliant — gap documented |
| ❌ | Non-compliant — action required |

---

### R1 — Advanced Authentication & Security

| Sub-requirement | Status | Evidence |
|---|---|---|
| Firebase Auth (Email/Password) | ✅ | `signInWithEmail`, `signUpWithProfile`, `changePassword` in `lib/features/auth/data/auth_repository_impl.dart` |
| Biometric / Passkey Fallback (platform keystores) | ⚠️ | Android Keystore + PIN via `flutter_secure_storage` works. **Web falls back to password re-entry only** — WebAuthn deferred (`local_auth_web` not on pub.dev) |
| Secret Management (no plaintext secrets in Dart) | ✅ | Firebase/Supabase anon keys are client-safe (RLS-protected); Gemini key lives in Supabase Edge Function env only; `.gitignore` excludes all `.env` and keystore files |
| Firestore Security Rules (`diff().affectedKeys()`, RBAC, `request.time`) | ✅ | `firestore.rules`: role immutability via `affectedKeys()`, server-timestamp enforcement on all collections, ownership + participant-only guards across 6 collections |

**R1 Verdict: LARGELY COMPLIANT.** One gap: WebAuthn not implemented on Web (password re-prompt is the current fallback).

---

### R2 — Enterprise Architecture & Navigation

| Sub-requirement | Status | Evidence |
|---|---|---|
| 5+ distinct functional flows / screens | ✅ | 9 features, 16+ screens: auth (5), posts (4), jobs (3), chat (2), profile (3), eco, ratings, reports, AI estimator |
| Clean Architecture (data / domain / presentation per feature) | ⚠️ | 8 of 9 features are compliant. **Eco feature has an empty `data/` layer** — `EcoController` queries Firestore directly in the presentation layer (`lib/features/eco/presentation/eco_controller.dart`) |
| Domain layer purity (zero Flutter / Firebase imports) | ✅ | Verified across all `lib/features/*/domain/` — plain Dart only |
| Riverpod 2.x state management | ✅ | `flutter_riverpod ^2.5.1`; `StreamProvider`, `StateNotifierProvider`, `.autoDispose`, `.family` used throughout. Note: `riverpod_generator` is declared but `@riverpod` code generation is not yet wired (manual providers used) |
| GoRouter with authentication guards | ✅ | `lib/core/router/app_router.dart`: `routerProvider` watches `authStateProvider`, redirects unauthenticated users to `/login` and authenticated users away from onboarding routes via `GoRouterRefreshStream` |

**R2 Verdict: LARGELY COMPLIANT.** One gap: eco feature violates layering (Firestore queries in presentation layer).

---

### R3 — Multi-Agent Orchestration

| Sub-requirement | Status | Evidence |
|---|---|---|
| Agent definitions (≥ 4: Architect, Flutter Engineer, QA, Security) | ✅ | 6 primary project agents + 6 ECC-augmenting agents in `.claude/agents/` |
| Plan Mode for complex tasks | ✅ | `CLAUDE.md` documents explicit triggers: new feature folder, schema migration, new Firestore index, any rules change |
| Read-only reviewer separation (writer ≠ approver) | ✅ | `flutter_engineer` writes → `architect` reviews; `firebase_specialist` writes → `security` reviews; `gatekeeper` runs final consolidated PASS/FAIL pass before every merge |

**R3 Verdict: FULLY COMPLIANT.**

---

### R4 — Data, Observability & Reliability

| Sub-requirement | Status | Evidence |
|---|---|---|
| Firestore with optimised NoSQL schema | ✅ | 8 collections, **15 composite indexes** in `firestore.indexes.json`, denormalised fields (`ownerName`, `co2SavedKg`); full schema in `docs/projectscope.md § 4` |
| Offline-first (Hive) | ✅ | 3 dedicated cache services in `lib/core/local/`: `FeedCacheService` (50-item cap, 1 h TTL), `DraftPostService`, `RecentChatsService` (LRU-20); Hive writes gated to owning service only |
| Firebase Crashlytics (structured logging) | ✅ | `lib/main.dart` records `FlutterError` + `PlatformDispatcher` errors; guarded behind `kIsWeb` (mobile only) |
| Feature flag + documented rollback plan | ✅ | `ai_cost_estimator_enabled` via Remote Config (1 h TTL); rollback = flip flag off → button hidden within ≤ 1 h, no redeploy required |

**R4 Verdict: FULLY COMPLIANT.**

---

### R5 — The Four Quality Gates

| Gate | Sub-requirement | Status | Evidence |
|---|---|---|---|
| **Correctness** | Unit tests (> 80 % domain coverage) | ❌ | 11 test cases across 6 files — estimated **~15–20 % coverage**. Requirement is > 80 % |
| | Widget tests for all screens | ❌ | **Zero screen-level widget tests.** Only 1 golden test (`test/golden/app_colors_palette_test.dart`) for colour palette |
| | Integration tests (Android + Web) | ⚠️ | 2 smoke tests exist (`integration_test/app_smoke_test.dart`, `integration_test/feature_smoke_test.dart`) — cover app boot and route constants only; no end-to-end feature flows |
| **Security** | No High/Critical vulnerabilities; clean secret scans | ⚠️ | `npm audit` runs in CI for Cloud Functions. **No Dart secret scanning (e.g. `gitleaks`) or SAST in CI pipelines** |
| **Accessibility** | `Semantics` labels on interactive widgets | ✅ | `PrimaryButton`, `BackArrowButton`, `CategoryChip`, PIN keypad and others carry `Semantics` wrappers |
| | WCAG 2.2 AA (AppColors / AppTypography, no raw hex) | ✅ | No raw hex or font names in any screen; `AppColors` + `AppTypography` used consistently |
| | Tap targets ≥ 48 × 48 dp | ✅ | Most interactive elements meet target; minor borderline cases on a few chip components |
| **Performance** | No unbounded `ListView` (use `.builder` + key) | ❌ | **5 screens use `ListView(children: [...])` instead of `ListView.builder`**: `feed_screen.dart`, `job_detail_screen.dart`, `leaderboard_screen.dart`, `repair_details_screen.dart`, `profile_screen.dart` |
| | Images cached + compressed | ✅ | `CachedNetworkImage` used in 12+ locations with placeholder and error-widget fallbacks |
| | Streams disposed in `ref.onDispose` | ✅ | `.autoDispose` on all `StreamProvider`s; `mounted` checks in 66 places; controllers disposed in `dispose()` |

**R5 Verdict: NOT COMPLIANT.** Three hard failures: test coverage far below 80 %, zero widget tests, and 5 unbounded `ListView` instances.

---

### Overall Scorecard

| Requirement | Verdict | Key Gap |
|---|---|---|
| R1 — Authentication & Security | ⚠️ Largely Compliant | WebAuthn on Web not implemented |
| R2 — Architecture & Navigation | ⚠️ Largely Compliant | Eco feature missing data layer; `@riverpod` code gen not wired |
| R3 — Multi-Agent Orchestration | ✅ Fully Compliant | — |
| R4 — Data, Observability & Reliability | ✅ Fully Compliant | — |
| R5 — Quality Gates | ❌ Not Compliant | ~15 % test coverage (need > 80 %), zero widget tests, 5 unbounded `ListView`s |

---

### Action Items (Priority Order)

#### 🔴 Critical — R5 blockers
1. **Test coverage** — add unit tests for all repository implementations, widget tests for every screen, and at least one end-to-end integration test covering the auth → post → job flow. Current estimated coverage: ~15 %; requirement: > 80 % domain coverage.
2. **Replace unbounded `ListView`** with `ListView.builder` in `feed_screen.dart`, `job_detail_screen.dart`, `leaderboard_screen.dart`, `repair_details_screen.dart`, `profile_screen.dart`.

#### 🟡 Important — R2 / R1 gaps
3. **Eco data layer** — create `lib/features/eco/data/eco_repository_impl.dart` and move Firestore queries out of `EcoController` to restore Clean Architecture compliance.
4. **Web biometric fallback** — implement an explicit password re-confirm modal on Web and document it as the WebAuthn fallback until `local_auth_web` becomes available.

#### 🟢 Nice-to-have
5. Adopt `@riverpod` code generation — packages already declared in `pubspec.yaml`, just not used.
6. Add Dart secret scanning to CI (`gitleaks` or `trivy` can scan Dart repos alongside the existing `npm audit`).
