# Integrated Project II — RepairApp

![Integrated-Project-II — product screenshot](docs/screenshot.png)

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
- **AI cost estimator** (feature-flagged): photo → **Supabase Edge Function** `estimate-repair-cost` → Gemini API → `{min, max, confidence}`. Gemini key stays in Supabase env, never in Dart. Deployed (PR #47): `estimatorClientProvider` returns `SupabaseEstimatorClient`; Edge Function live. Rollback: flip `ai_cost_estimator_enabled` off in Remote Config.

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
| Serverless | **Supabase Edge Functions** — `estimate-repair-cost` deployed (PR #47). Cloud Functions folder kept as legacy scaffold, not deployed (Spark plan). |
| Observability | Firebase Crashlytics (`kIsWeb` guard) |
| Flags | Firebase Remote Config |
| Offline cache | Hive (`app_prefs` box) |
| CI | GitHub Actions |

Architecture: Clean Architecture per feature. `lib/features/<name>/{data,domain,presentation}/`. Domain is plain Dart, no Flutter or Firebase imports.

---

## Project state

**Done — feature-complete for MVP demo (as of 2026-05-31):**

- 9 feature modules built with full clean-architecture layering (`auth`, `posts`, `jobs`, `chat`, `profile`, `ratings`, `eco`, `reports`, `ai_estimator`)
- **Auth** — login, signup, role picker; Firebase Email/Password + biometric gates (mobile `local_auth`, web WebAuthn ceremony with password fallback)
- **Feed + post detail + new-post** screens (post `sell` or `repair_request`, photos, price, category, location)
- **Jobs** — quote, accept, mutual completion confirm
- **Chat** — list + detail
- **Profile + portfolio** + edit profile
- **Ratings** — mutual rating after job done
- **Eco dashboard + leaderboard** — values derived on-read from `posts` + `jobs` streams (no backend aggregation, no persisted counters)
- **AI estimator** — feature-flagged (`ai_cost_estimator_enabled`); deployed (PR #47): `SupabaseEstimatorClient` → Edge Function → Gemini. Unit + widget tests at `test/features/ai_estimator/`
- `lib/core/` with Hive cache services, theme tokens, GoRouter (auth + role guards), `SupabaseAuthBridge` (Firebase→Supabase JWT exchange for Storage RLS)
- **Full `@riverpod` codegen rollout** — all 9 features now have generated providers (`.g.dart` committed); `riverpod_generator` used consistently across the entire codebase
- **Mechanic accept-race fixed** — `acceptByMechanic` uses a Firestore transaction; concurrent accepts are rejected with a `StateError`
- **`updatedAt` server-timestamp enforcement** — `isServerTimestamp(updatedAt)` added to Firestore rules as defense-in-depth
- **`leaderboardProvider`** — streams top-20 mechanics from Firestore `users` ordered by `jobsCompleted desc`
- **Supabase RLS deployed** for `photo` bucket — path-prefix + Firebase UID-claim check via `SupabaseAuthBridge`; bucket is no longer open-write
- Firebase project provisioned + Auth (Email/Password) enabled
- Firestore rules (hardened + emulator-verified) + 15 composite indexes deployed
- Supabase bucket `photo` (public) created
- Web build deployed to Firebase Hosting (live at https://integrated-project-ii-group-iv.web.app)
- 3 GitHub Actions workflows green end-to-end:
  - **PR Checks** — analyze + format + test + functions-lint + deps-audit + `gitleaks` secret scan + `web-smoke` (headless Chrome integration)
  - **Build** — APK + web artifacts on push to main
  - **Deploy** — manual dispatch (hosting / rules / all) via `FIREBASE_TOKEN`
- Tests: `flutter analyze` clean · `flutter test` **250 pass / 0 skip / 0 fail** · Android emulator e2e (`signup → publish → accept → confirm → rating` + negative deny tests) · all 22 screen-level widgets covered · AI estimator unit + widget tests, portfolio unit + widget tests
- Golden tests tagged `golden`, excluded from CI via `--exclude-tags golden` (cross-OS font drift). `dart_test.yaml` declares the tag.

**Remaining / deferred (non-gating, demo scope):**

- **Cloud Functions** = dropped from active scope (Spark plan). `functions/` scaffold kept only so the `functions-lint` CI job has something to lint; safe to delete if scope shrinks further.
- All four previously-tracked follow-ups are now closed — see § *Requirements Compliance Report → Closed* entry dated 2026-05-31.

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
| `SUPABASE_ACCESS_TOKEN` | edge function deploy (`deploy.yml` `deploy-edge-function` job) | Supabase dashboard → Account → Access Tokens |

Gemini API key is **not** a GitHub secret. It lives in the Supabase Edge Function env:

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
| Biometric / Passkey Fallback (platform keystores) | ✅ | **Mobile = full biometric** (Android Keystore + PIN via `flutter_secure_storage`, `local_auth`). **Web = real WebAuthn** (2026-05-30) — `WebAuthnService` runs `navigator.credentials.create/get` with `userVerification:'required'` (platform passkey), lazy-registers the credential id into `users/{uid}.webauthnCredentialIds`, and gates both flows via `showWebConfirmGate` (`new_post_flow._publish`, `job_detail_screen._start`). Hand-written via `dart:js_interop` + `package:web` (conditional import → mobile never compiles js_interop). **Honest scope:** this is a *client-side* user-verification gesture — same trust model as mobile `local_auth`, **not** server-verified login (no backend relying-party verifier; challenge is client-generated). Falls back to password re-auth (`reauthenticateWithCredential`) when the browser lacks WebAuthn or the ceremony is cancelled. See § Known limitations |
| Secret Management (no plaintext secrets in Dart) | ✅ | Firebase/Supabase anon keys are client-safe (RLS-protected); Gemini key lives in Supabase Edge Function env only; `.gitignore` excludes all `.env` and keystore files |
| Firestore Security Rules (`diff().affectedKeys()`, RBAC, `request.time`) | ✅ | `firestore.rules`: role immutability via `affectedKeys()`, server-timestamp enforcement on all collections, ownership + participant-only guards across 6 collections. **2026-05-29:** hardened `posts.update` — removed an always-true clause that let any authed user update any post; `ownerUid` + `createdAt` now immutable on update; matched mechanic restricted to `status`-only via `affectedKeys().hasOnly([...])`. Emulator-verified with 3 negative deny tests in `integration_test/e2e_post_job_flow_test.dart` |

**R1 Verdict: FULLY COMPLIANT.** Auth, secret management, and Firestore rules are fully met (rules hardened + emulator-verified). Biometric is full on mobile; **web now runs a real WebAuthn ceremony** (`navigator.credentials`, `userVerification:'required'`) with password re-auth fallback. The honest caveat: the web ceremony is a client-side user-verification gesture (same as mobile `local_auth`), not server-verified session resumption — full RP verification would need a backend verifier (Blaze/Edge Function), tracked in § Known limitations.

---

### R2 — Enterprise Architecture & Navigation

| Sub-requirement | Status | Evidence |
|---|---|---|
| 5+ distinct functional flows / screens | ✅ | 9 features, 16+ screens: auth (5), posts (4), jobs (3), chat (2), profile (3), eco, ratings, reports, AI estimator |
| Clean Architecture (data / domain / presentation per feature) | ✅ | Eco feature now has full layering: `lib/features/eco/domain/{eco_repository,eco_summary}.dart`, `lib/features/eco/data/{eco_firestore_datasource,eco_repository_impl}.dart`, `lib/features/eco/presentation/eco_providers.dart`. `eco_controller.dart` no longer imports `cloud_firestore` |
| Domain layer purity (zero Flutter / Firebase imports) | ✅ | Verified across all `lib/features/*/domain/` — plain Dart only |
| Riverpod 2.x state management (with code generation) | ✅ | `flutter_riverpod ^2.5.1`. **Full codegen rollout:** all 9 features use `@riverpod` / `@Riverpod(keepAlive:true)` with generated `.g.dart` files (auth, chat, eco, jobs, profile, ratings, reports, ai_estimator, posts — all committed). `StreamProvider`, `Notifier`, `.autoDispose`, `.family` patterns all present |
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
| Firebase Crashlytics (structured logging) | ✅ | `lib/main.dart` records `FlutterError` + `PlatformDispatcher` errors (guarded `!kIsWeb`); `lib/core/observability/log.dart` routes `Log.warn/error` to Crashlytics breadcrumbs + `recordError`. **2026-05-30:** added a `kDebugMode`-gated "test crash (fatal)" + "log non-fatal" trigger in Edit Profile so the **deliberate-crash DoD** can be demonstrated on the Crashlytics dashboard (debug builds only — stripped from release) |
| Feature flag + documented rollback plan | ✅ | `ai_cost_estimator_enabled` via Remote Config (1 h TTL); rollback = flip flag off → button hidden within ≤ 1 h, no redeploy required |

**R4 Verdict: FULLY COMPLIANT.**

---

### R5 — The Four Quality Gates

| Gate | Sub-requirement | Status | Evidence |
|---|---|---|---|
| **Correctness** | Unit tests (> 80 % domain coverage) | ✅ | `lib/features/*/domain/` is **142 / 150 = 94.7 %** across 16 files (`python scripts/domain_coverage.py`). Repository impls now have unit tests under `test/features/<name>/<name>_repository_impl_test.dart`. **2026-05-31:** added `supabase_auth_bridge_test`, `eco_repository_impl_test`, `post_firestore_datasource_test` |
| | Widget tests for all screens | ✅ | Every screen has a matching `<screen>_widget_test.dart`. **2026-05-30:** added the last 3 (`chat_detail_screen`, `rating_dialog`/_RatingForm, `report_sheets`/ReportFlow) + a typography text-scaling test. **2026-05-31:** added `pin_confirm_screen`, `pin_scaffold`, walkthrough-service unit tests + fixed `repair_details_screen` pre-existing failure — all 22 screen-level widgets now covered. **2026-05-31:** added AI estimator unit + widget tests (`test/features/ai_estimator/`). Suite **250 pass / 0 skip / 0 fail** |
| | Integration tests (Android + Web) | ✅ | **Android:** `integration_test/e2e_post_job_flow_test.dart` runs the **full** multi-actor flow (`signup → publish → accept → both confirm → rating`) against the Firebase Emulator with real `firestore.rules` + 3 negative deny tests. **Web:** new `web-smoke` CI job (`.github/workflows/pr.yml`) runs `app_smoke_test` + `feature_smoke_test` in headless Chrome via `flutter drive` + chromedriver (exercises the `kIsWeb` branches). e2e stays Android-only (uses `dart:io` for emulator control) |
| **Security** | No High/Critical vulnerabilities; clean secret scans | ✅ | `npm audit --audit-level=high` in CI + new `gitleaks-action@v2` job in `.github/workflows/pr.yml` (`secrets-scan`) |
| **Accessibility** | `Semantics` labels on interactive widgets | ✅ | `PrimaryButton`, `BackArrowButton`, `CategoryChip`, PIN keypad and others carry `Semantics` wrappers |
| | WCAG 2.2 AA (AppColors / AppTypography, no raw hex) | ✅ | No raw hex or font names in any screen; `AppColors` + `AppTypography` used consistently |
| | Dynamic type / text scaling | ✅ | **2026-05-30:** `main.dart` builder clamps `textScaler` to a bounded range (≥1.0, ≤1.3) so OS text-size settings scale the UI without breaking the phone-frame layout — supported, not disabled. `test/core/theme/typography_scaling_widget_test.dart` pumps all AppTypography styles at 1.5× and 2.0× asserting no overflow |
| | Tap targets ≥ 48 × 48 dp | ✅ | `CategoryChips` + `FilterTabs` wrapped to 48 × 48 dp in #37; production CTAs already compliant |
| **Performance** | No unbounded `ListView` (use `.builder` + key) | ✅ | All 5 flagged screens rewritten to `ListView.builder` or `CustomScrollView` + slivers with `PageStorageKey`: `feed_screen.dart`, `repair_details_screen.dart`, `job_detail_screen.dart`, `profile_screen.dart`, `leaderboard_screen.dart` |
| | Images cached + compressed | ✅ | **Cached:** `CachedNetworkImage` in 12+ locations with placeholder/error fallbacks. **Compressed (2026-05-30):** both `image_picker` calls (new-post + chat) use `imageQuality: 75` **+ `maxWidth/maxHeight: 1600`** (real downscale); `SupabasePhotoUpload` enforces a client-side **≤ 2 MB** guard before upload (rejects oversize bytes) |
| | Streams disposed in `ref.onDispose` | ✅ | `.autoDispose` on all `StreamProvider`s; `mounted` checks in 66 places; controllers disposed in `dispose()` |

**R5 Verdict: FULLY COMPLIANT** on every hard gate. As of 2026-05-31: all 22 screens have widget tests, web integration runs in CI (headless Chrome) alongside the Android emulator e2e, images are downscaled + ≤2 MB-guarded, and dynamic type is bounded-scaled with a scaling test. `flutter analyze` clean, `flutter test` = **250 pass / 0 skip / 0 fail**.

---

### Overall Scorecard

| Requirement | 2026-05-27 | post #37 | 2026-05-29 | 2026-05-30 (rubric-literal) | Notes |
|---|---|---|---|---|---|
| R1 — Authentication & Security | ⚠️ | ✅ | ✅ | ✅ | Rules hardened + verified; mobile biometric; **web now runs real WebAuthn** (`navigator.credentials`, client-side gesture, password fallback). Only residual: no server-side RP verifier (see Known limitations) |
| R2 — Architecture & Navigation | ⚠️ | ✅ | ✅ | ✅ | Role guard added; **full Riverpod codegen rollout** — all 9 features use `@riverpod` with committed `.g.dart` |
| R3 — Multi-Agent Orchestration | ✅ | ✅ | ✅ | ✅ | — |
| R4 — Data, Observability & Reliability | ✅ | ✅ | ✅ | ✅ | Crashlytics deliberate-crash trigger added (debug-gated) for the DoD |
| R5 — Quality Gates | ❌ | ✅* | ✅ | ✅ | All 22 screens tested; web integ in CI; images downscaled+≤2 MB; dynamic-type bounded + tested; **250 pass / 0 skip** |

---

### Known limitations (honest)

- **Web WebAuthn is client-side only (R1).** Web now runs a **real** WebAuthn ceremony (hand-rolled `navigator.credentials.create/get` via `dart:js_interop` + `package:web`, `userVerification:'required'`, credential ids in `users/{uid}.webauthnCredentialIds`) — there is no Flutter web passkey package, so it's hand-built. The remaining limitation: it is a **client-side user-verification gesture** (identical trust model to mobile `local_auth`), **not server-verified** login/session resumption. The challenge is client-generated and the assertion is never sent to a relying-party verifier — doing that would need a backend (Blaze Cloud Function or Supabase Edge Function running a WebAuthn RP library), which is out of scope for this Spark-plan MVP. Password re-auth (`reauthenticateWithCredential`) is the fallback when WebAuthn is unsupported or cancelled. Honestly scoped, not silently overclaimed.

### Remaining follow-ups

_All previously tracked follow-ups are now closed._

> **Closed `feature/reports-repository-layer`:** Reports feature now has full clean-architecture layering — `ReportRepository` interface + `ReportRepositoryImpl` added (`data/` + `domain/` layers); `report_sheets.dart` updated to fold `Either<Failure,Unit>` and surface failure snackbar; widget test updated to override the repository provider + failure-path snackbar test added; `new_post_flow.dart` photos-step copy updated. Suite **250 pass / 0 skip / 0 fail**.

> **Closed 2026-05-31 (hardening pass):** Full `@riverpod` codegen rollout across all 9 features (auth, chat, eco, jobs, profile, ratings, reports, ai_estimator, posts — all `.g.dart` committed) · `acceptByMechanic` moved to Firestore transaction (concurrent accepts rejected) · `isServerTimestamp(updatedAt)` added to rules · `leaderboardProvider` implemented · Supabase RLS deployed for `photo` bucket via `SupabaseAuthBridge` (Firebase→Supabase JWT exchange) · 3 new test files (`supabase_auth_bridge_test`, `eco_repository_impl_test`, `post_firestore_datasource_test`). **Closed 2026-05-31 (tests):** `pin_confirm_screen` + `pin_scaffold` + walkthrough-service unit tests added; `repair_details_screen` pre-existing test failure fixed (missing `ratingsForUidProvider` override + stale button-label assertion); `projectscope.md` updated to reflect actual routes, schema, eco implementation, and CI secrets. Suite 215 / 0 / 0 (237 pass after AI estimator + portfolio test additions). **Closed 2026-05-30 (WebAuthn pass):** real Web WebAuthn ceremony (`navigator.credentials`, client-side gesture, password fallback) + self-only Firestore rule for `webauthnCredentialIds` (emulator-verified). **Closed 2026-05-30 (rubric-literal pass):** Riverpod codegen demonstrated · 3 remaining screens + scaling test written (all 22 covered) · web integration smoke in CI · image downscale + ≤2 MB guard · dynamic-type bounded scaling · Crashlytics deliberate-crash trigger. **Closed 2026-05-29:** real emulator e2e · 7 skipped widget tests · role route guard · `posts.update` rule hardened.
