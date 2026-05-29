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

> **Original audit:** 2026-05-27 · 4 parallel agents against the Integrated Project II rubric.
> **Re-audit:** 2026-05-28 · post PR #37 (`feat(audit): close 2026-05-27 R1/R2/R5 gaps`). Every prior ❌ / ⚠️ row was re-verified against HEAD `91c75c5`.
> **Code-truth re-audit:** 2026-05-29 · verified every "✅" against the real source (not docs). Found and closed 2 gaps the prior audit missed: (R2) the role-based route guard was documented but **not in code**; (R1) the `posts/{postId}` update rule had an always-true clause letting **any authed user update any post**. Both fixed + emulator-verified. The e2e was also found to be a **real** full-flow test (prior table understated it as boot-only smoke).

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
| Biometric / Passkey Fallback (platform keystores) | ✅ | Android Keystore + PIN via `flutter_secure_storage` on mobile. Web: explicit `WebPasswordConfirmModal` (`lib/features/auth/presentation/web_password_confirm_modal.dart`) re-auths via `EmailAuthProvider.credential`. `kIsWeb` branch wired into both biometric gates (`new_post_flow._publish`, `job_detail_screen._start`). True WebAuthn still deferred until `local_auth_web` lands on pub.dev — documented in `docs/projectscope.md § biometric` |
| Secret Management (no plaintext secrets in Dart) | ✅ | Firebase/Supabase anon keys are client-safe (RLS-protected); Gemini key lives in Supabase Edge Function env only; `.gitignore` excludes all `.env` and keystore files |
| Firestore Security Rules (`diff().affectedKeys()`, RBAC, `request.time`) | ✅ | `firestore.rules`: role immutability via `affectedKeys()`, server-timestamp enforcement on all collections, ownership + participant-only guards across 6 collections. **2026-05-29:** hardened `posts.update` — removed an always-true clause that let any authed user update any post; `ownerUid` + `createdAt` now immutable on update; matched mechanic restricted to `status`-only via `affectedKeys().hasOnly([...])`. Emulator-verified with 3 negative deny tests in `integration_test/e2e_post_job_flow_test.dart` |

**R1 Verdict: FULLY COMPLIANT.** WebAuthn fallback shipped behind `kIsWeb` (#37). True WebAuthn flagged as a follow-up once `local_auth_web` becomes available.

---

### R2 — Enterprise Architecture & Navigation

| Sub-requirement | Status | Evidence |
|---|---|---|
| 5+ distinct functional flows / screens | ✅ | 9 features, 16+ screens: auth (5), posts (4), jobs (3), chat (2), profile (3), eco, ratings, reports, AI estimator |
| Clean Architecture (data / domain / presentation per feature) | ✅ | Eco feature now has full layering: `lib/features/eco/domain/{eco_repository,eco_summary}.dart`, `lib/features/eco/data/{eco_firestore_datasource,eco_repository_impl}.dart`, `lib/features/eco/presentation/eco_providers.dart`. `eco_controller.dart` no longer imports `cloud_firestore` |
| Domain layer purity (zero Flutter / Firebase imports) | ✅ | Verified across all `lib/features/*/domain/` — plain Dart only |
| Riverpod 2.x state management | ✅ | `flutter_riverpod ^2.5.1`; `StreamProvider`, `StateNotifierProvider`, `.autoDispose`, `.family` used throughout. Note: `riverpod_generator` is declared but `@riverpod` code generation is not yet wired (manual providers used — separate follow-up PR) |
| GoRouter with authentication + role guards | ✅ | `lib/core/router/app_router.dart`: `routerProvider` watches `authStateProvider`, redirects unauthenticated users to `/login` and authenticated users away from onboarding routes via `GoRouterRefreshStream`. **2026-05-29:** added the role guard documented in `projectscope § 7` — a mechanic hitting `/post/new` is redirected to `/home?denied=post` (customer-only route), with `FeedScreen` surfacing a one-shot SnackBar. Fail-open while role unresolved (screen + rules still gate the write) |

**R2 Verdict: FULLY COMPLIANT.** Eco layering closed in #37. `@riverpod` codegen wiring is a non-gating follow-up.

---

### R3 — Multi-Agent Orchestration

| Sub-requirement | Status | Evidence |
|---|---|---|
| Agent definitions (≥ 4: Architect, Flutter Engineer, QA, Security) | ✅ | 5 primary scoped agents in `.claude/agents/` (architect, flutter_engineer, firebase_specialist, qa_engineer, security) |
| Plan Mode for complex tasks | ✅ | `CLAUDE.md` documents explicit triggers: new feature folder, schema migration, new Firestore index, any rules change |
| Read-only reviewer separation (writer ≠ approver) | ✅ | `flutter_engineer` writes → `architect` reviews; `firebase_specialist` writes → `security` reviews |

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
| **Correctness** | Unit tests (> 80 % domain coverage) | ✅ | `lib/features/*/domain/` is **142 / 150 = 94.7 %** across 16 files (`python scripts/domain_coverage.py`). Repository impls now have unit tests under `test/features/<name>/<name>_repository_impl_test.dart` |
| | Widget tests for all screens | ✅ | Every screen under `lib/features/*/presentation/*_screen.dart` has a matching `<screen>_widget_test.dart`. **2026-05-29:** the 7 previously-`@Skip`-stubbed widget tests (feed, new-post-flow, repair-details, job-detail, job-confirm, profile, leaderboard) are now real `pump + expect` tests — suite is **170 pass / 0 skip / 0 fail** |
| | Integration tests (Android + Web) | ✅ | `integration_test/e2e_post_job_flow_test.dart` runs the **full** multi-actor flow (`signup → publish → mechanic accept → both confirm done → mutual rating`) against the Firebase Emulator with the real `firestore.rules` enforced, plus 3 negative rule-deny tests. `app_smoke_test.dart` + `feature_smoke_test.dart` cover boot + route/theme. (CI runs `flutter test` only; the emulator e2e is run manually / pre-merge) |
| **Security** | No High/Critical vulnerabilities; clean secret scans | ✅ | `npm audit --audit-level=high` in CI + new `gitleaks-action@v2` job in `.github/workflows/pr.yml` (`secrets-scan`) |
| **Accessibility** | `Semantics` labels on interactive widgets | ✅ | `PrimaryButton`, `BackArrowButton`, `CategoryChip`, PIN keypad and others carry `Semantics` wrappers |
| | WCAG 2.2 AA (AppColors / AppTypography, no raw hex) | ✅ | No raw hex or font names in any screen; `AppColors` + `AppTypography` used consistently |
| | Tap targets ≥ 48 × 48 dp | ✅ | `CategoryChips` + `FilterTabs` wrapped to 48 × 48 dp in #37; production CTAs already compliant |
| **Performance** | No unbounded `ListView` (use `.builder` + key) | ✅ | All 5 flagged screens rewritten to `ListView.builder` or `CustomScrollView` + slivers with `PageStorageKey`: `feed_screen.dart`, `repair_details_screen.dart`, `job_detail_screen.dart`, `profile_screen.dart`, `leaderboard_screen.dart` |
| | Images cached + compressed | ✅ | `CachedNetworkImage` used in 12+ locations with placeholder and error-widget fallbacks |
| | Streams disposed in `ref.onDispose` | ✅ | `.autoDispose` on all `StreamProvider`s; `mounted` checks in 66 places; controllers disposed in `dispose()` |

**R5 Verdict: FULLY COMPLIANT** on every hard gate. As of 2026-05-29 the prior ⚠️ (multi-actor e2e) is closed — the e2e is a real emulator-backed full-flow test and the 7 skipped widget tests are written. `flutter analyze` clean, `flutter test` = 170 pass / 0 skip / 0 fail.

---

### Overall Scorecard

| Requirement | 2026-05-27 | 2026-05-28 (post #37) | 2026-05-29 (code-truth) | Notes |
|---|---|---|---|---|
| R1 — Authentication & Security | ⚠️ Largely Compliant | ✅ Fully Compliant | ✅ Fully Compliant | `posts.update` rule hole closed + immutability hardened; emulator-verified |
| R2 — Architecture & Navigation | ⚠️ Largely Compliant | ✅ Fully Compliant | ✅ Fully Compliant | Role route guard (`/post/new` customer-only) added — was documented but absent in code |
| R3 — Multi-Agent Orchestration | ✅ Fully Compliant | ✅ Fully Compliant | ✅ Fully Compliant | — |
| R4 — Data, Observability & Reliability | ✅ Fully Compliant | ✅ Fully Compliant | ✅ Fully Compliant | — |
| R5 — Quality Gates | ❌ Not Compliant | ✅ Fully Compliant* | ✅ Fully Compliant | e2e is real full-flow; 7 skipped tests written; 170 pass / 0 skip |

---

### Remaining follow-ups (non-gating)

1. **True WebAuthn** — `WebPasswordConfirmModal` is the documented R1 fallback; swap in `local_auth_web` (or a direct Passkeys integration) when it ships.
2. **`@riverpod` codegen wiring** — packages declared in `pubspec.yaml`, manual providers still used. Mechanical broad-touch refactor.
3. **`leaderboardProvider` Firestore direct call** — separate from the eco_controller path; same Repository pattern should apply.
4. **`acceptByMechanic` accept race** — the open→matched write is a plain `update`, not a transaction; two mechanics racing on an open post is last-write-wins. Move to `runTransaction` (rules correctly forbid accepting a non-open post, but can't serialize concurrent accepts). _(flagged by security 2026-05-29.)_
5. **`updatedAt` not server-timestamp-enforced on update** — low-risk (feed sorts on the now-immutable `createdAt`); add `isServerTimestamp(updatedAt)` as defense-in-depth. _(flagged by security 2026-05-29.)_

> **Closed 2026-05-29:** multi-actor e2e (now a real emulator full-flow test) · 7 skipped widget tests (written) · role route guard (added) · `posts.update` over-permissive rule (hardened + emulator-verified).
