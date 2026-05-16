# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

> **`docs/projectscope.md`** holds the full blueprint (schema, RBAC matrix, route table, state machine, every gotcha). Read it before non-trivial work. This file is the lean entry point.

## Friend bootstrap (FIRST RUN)

If this is your first time opening this repo in Claude Code, run `/smoke` before anything else. It runs `flutter pub get` + `flutter analyze` + `flutter test` + the two integration smoke files and prints a per-stage pass/fail table. Green = ready to build. Red = the table tells you exactly which agent to dispatch (`dart-build-resolver`, `qa_engineer`, `flutter_engineer`, or `firebase_specialist`).

**On every fresh session, Claude should:**
1. Note that 12 agents are available (6 RepairApp-owned including `gatekeeper` + 6 ECC-augmenters) — see § Subagent orchestration.
2. Note that 6 project skills are loaded (`flutter-dart-code-review`, `dart-flutter-patterns`, `tdd-workflow`, `security-review`, `repairapp-smoke`, `safe-merge`).
3. Note that 4 project slash commands are wired: `/smoke`, `/flutter-review`, `/flutter-build`, `/flutter-test`.
4. If the user's request is "test everything" / "is it working" / "smoke test" / "run the tests" / "check health" — invoke the `repairapp-smoke` skill via the Skill tool **before** running any shell command.
5. If the user asks to "commit" / "push" / "ship" / "merge" / "send PR" **while `git rev-parse --abbrev-ref HEAD` returns `main`** — invoke the `safe-merge` skill via the Skill tool **before** running any git command. It auto-branches the work, pushes the branch, and opens a PR so `main` stays clean. If the current branch is already a feature branch, run the normal commit/push flow without the skill.

---

## Commands

```bash
flutter pub get                                  # install deps
flutter analyze                                  # static analysis (must pass before merge)
flutter test                                     # full test suite
flutter test test/features/posts/feed_test.dart  # single file
flutter test --plain-name "creates job"          # single test by name
flutter run                                      # mobile default device
flutter run -d chrome                            # web
flutter build apk --release
flutter build web --release
firebase deploy --only hosting                              # web → Firebase Hosting
firebase deploy --only firestore:rules,firestore:indexes    # security rules + indexes
# firebase deploy --only functions                          # disabled — Spark plan, no Blaze. Project moved off Cloud Functions; Gemini proxy = Supabase Edge Function (planned). Eco aggregation = client-side derive.
# supabase functions deploy estimate-repair-cost            # planned — once Edge Function is written
```

---

## Architecture (big picture)

**Clean architecture per feature.** Each `lib/features/<name>/` has `data/` (Firebase datasources, repository impls), `domain/` (plain Dart models, repository interfaces, `Either<Failure, T>` via `dartz`), `presentation/` (screens + Riverpod controllers/providers). `eco/` is presentation-only — it derives values from `posts` + `jobs` streams.

**State + nav:** `flutter_riverpod` for all shared state (no `setState` for app state). `go_router`'s `routerProvider` watches `authStateProvider` and redirects: unauth → `/login`, auth-on-auth-route → `/home`, role mismatch → `/home` with snackbar.

**Single backend, distinct services:**
- **Firebase Auth** = Email/Password + biometric session resumption (Android Keystore / WebAuthn).
- **Firestore** = `users`, `posts`, `jobs`, `chats`, `ratings`, `reports` (dates as `serverTimestamp`).
- **Supabase Storage** = post photos + mechanic portfolio. Single public bucket `photo` with path prefixes (`photo/posts/{postId}/{idx}.jpg`, `photo/portfolio/{uid}/{id}.jpg`, `photo/tmp/{uid}/{file}.jpg`). Uploads gated by RLS on path prefix + Firebase UID claim (TBD with feature work). **Firebase Storage is NOT used.**
- **Cloud Functions (TS)** = scaffolded but **not deployed** (Spark plan, no Blaze). Original plan was AI estimator proxy + eco aggregation triggers — replaced (see below). Folder kept so `functions-lint` CI job stays meaningful; safe to delete if scope shrinks further. No client-side AI keys regardless of backend.
- **Supabase Edge Function** (planned, not yet built) = serverless proxy for Gemini in the AI estimator flow. Runs in Supabase free tier (500K invocations/mo), keeps Gemini API key in Supabase env, no Blaze needed. **This plan can change** — if we later upgrade to Blaze, we may move the proxy back to Cloud Functions; if we drop the AI estimator entirely, we delete the Edge Function. Decision is reversible.
- **Crashlytics** = mobile only, `kIsWeb` guard in `main.dart`.
- **Remote Config** = feature flags (1h TTL).

**Two user roles:** `customer`, `mechanic`. Role chosen at signup, **locked** for MVP. No role switching.

**Job state machine** (full table in `docs/projectscope.md`):
- Posts: `open → matched → in_progress → done` (or `cancelled`)
- Jobs: `matched → in_progress → done` — `done` requires **both** `customerConfirmedDone` and `mechanicConfirmedDone`.

**Biometric scope (R1 requirement).** Used in exactly two flows:
1. Customer publishing a post (`/post/new` submit gate)
2. Mechanic accepting a job (`matched → in_progress` transition)

No profile-level biometric toggle. `BiometricAuthService` is the single entry; mobile uses `local_auth` + Android Keystore. Web fallback = password re-prompt (WebAuthn deferred; `local_auth_web` is not on pub.dev). Always `kIsWeb`-branch in service code.

**Offline-first (Hive).** Box `app_prefs` opened in `main.dart`. **Dedicated services own key families, nothing else writes:**
- `FeedCacheService` → `feed_v1_{filterHash}` (last fetched feed, cap 50, 1h TTL)
- `DraftPostService` → `draft_post` (single in-progress new-post draft)
- `RecentChatsService` → `recent_chat_ids` (LRU, cap 20)

New keys require a new service in `lib/core/local/`.

**Feature flag system.** `featureFlagsProvider` (overridden in `main.dart` with a singleton built before `runApp`) wraps `firebase_remote_config`. `ai_cost_estimator_enabled` is the first live flag (default true, 1h TTL) and satisfies the submission requirement. New flags go in `FeatureFlags._defaults` and are read through the provider — never call `FirebaseRemoteConfig.instance` directly.

**AI cost estimator (gated, plan: Supabase Edge Function — no Blaze).** Flow on activation: `NewPostScreen` → optional "Get AI estimate" button → uploads photo to `photo/tmp/{uid}/{file}.jpg` on Supabase → calls **Supabase Edge Function** `estimate-repair-cost` with the public URL → Edge Function calls Gemini API → returns `{min, max, confidence}` → customer accepts/overrides. Gemini API key lives in Supabase Edge Function env vars only — never in Dart code. Rollback: flip `ai_cost_estimator_enabled` off → button hidden within ≤1h, no redeploy. **Currently stubbed — Edge Function not built yet; client returns mock `{min, max, confidence}` when flag on. This plan can change** (e.g. swap to Cloudflare Workers, Vercel function, or back to Cloud Functions if Blaze becomes available). The hard rule that survives any swap: Gemini key stays server-side, never in Dart.

**Eco aggregation (no Blaze, derive-on-read).** Original plan was Cloud Function `onJobComplete` Firestore trigger writing eco counters to `users` doc. **Replaced** with client-side derive-on-read: `EcoController` streams the current user's `posts` (where `status == done`) + `jobs` (where `status == done` and user is `customerUid` or `mechanicUid`) and computes `itemsSavedCount` + `co2SavedKg` live in the controller. No counters stored on `users` doc. **This plan can change** — if read volume becomes a problem at scale, we can revisit a Cloud Function (Blaze) or a Supabase Edge Function on a schedule. For MVP demo scale this is fine.

---

## Subagent orchestration (mandatory)

This repo uses 6 scoped subagents under `.claude/agents/`. **Dispatch in parallel via the Task tool** for any non-trivial task — do not handle inline.

| Agent | Owns |
|---|---|
| `architect` | Layering, provider graph, schema decisions, route map (diagnose only) |
| `flutter_engineer` | Screens, controllers, providers, GoRouter, theme, `kIsWeb` branching (edits) |
| `firebase_specialist` | Firestore queries/schema, Functions, indexes (edits). **Storage moved to Supabase** — own Supabase RLS + bucket policies here too. |
| `qa_engineer` | `test/` suite, `flutter analyze`, manual flow QA (diagnose + test edits) |
| `security` | Auth, Firestore rules, RBAC, biometric, secrets, CVEs (diagnose only) |
| `gatekeeper` | Final integration pass — diff vs `docs/projectscope.md` + CLAUDE.md DO-NOT list + quality gates. Consolidates architect/security/qa verdicts into one PASS/FAIL punch list (diagnose only). |

**Routing:** see `docs/projectscope.md` § 12 (Orchestrator) for full topic map. Always state the routing decision in one line before dispatching. Each agent prompt must be self-contained (target paths, original ask, expected report shape).

**Read-only reviewers (R3 — writer ≠ approver):**
- `flutter_engineer` writes → `architect` reviews
- `firebase_specialist` writes → `security` reviews
- Every PR has `qa_engineer` run the full gate set
- After all per-domain reviews, `gatekeeper` runs as the final consolidation pass before merge

**Plan Mode required for:** new feature folder, schema migration, new Firestore index, any rules change.

### Augmenting agents (ECC-imported, secondary)

These 6 agents are imported from `everything-claude-code` and live alongside the 5 above in `.claude/agents/`. They are **secondary**: the 5 project agents stay primary owners of all RepairApp-specific work. Dispatch the ECC agents only for the narrow roles listed below; never as substitutes.

| Agent | When to use |
|---|---|
| `flutter-reviewer` | Library-agnostic Flutter/Dart code review (widget patterns, perf, a11y, null safety). Augments `architect` for non-RepairApp-specific concerns. |
| `dart-build-resolver` | Fixing `flutter analyze` / `flutter build` / `build_runner` failures with surgical changes. Pair with `qa_engineer` for the broader test gate. |
| `code-reviewer` | Generic code review for non-Flutter code: Cloud Functions TS scaffolds, future Supabase Edge Functions, CI scripts. |
| `code-architect` | Pre-implementation multi-file blueprint for new feature folders, before `flutter_engineer` writes. |
| `planner` | Lightweight planning for medium tasks that don't warrant full Plan Mode. |
| `security-reviewer` | Generic OWASP-style scan. Augments `security` (which owns RepairApp-specific RBAC + biometric + Gemini-key + Storage rules). |

Companion skills (in `.claude/skills/`): `flutter-dart-code-review`, `dart-flutter-patterns`, `tdd-workflow`, `security-review`.
Companion commands (in `.claude/commands/`): `/flutter-review`, `/flutter-build`, `/flutter-test`.

---

## Critical gotchas

- **Web vs mobile branches.** `kIsWeb` guard required for: `path_provider`, `dart:io File`, `firebase_crashlytics`, `local_auth` (web uses WebAuthn path), camera access.
- **Read flags through `featureFlagsProvider`.** Never call `FirebaseRemoteConfig.instance` from app code — go through the provider so test overrides and the singleton lifecycle stay intact.
- **Hive `app_prefs` writes only via dedicated services.** `FeedCacheService`, `DraftPostService`, `RecentChatsService`. New keys require a new service.
- **Firestore `whereIn` cap is 30.** Chunk and merge streams for larger sets (e.g. ratings for many mechanics).
- **`serverTimestamp` only** for `createdAt` / `updatedAt` / `sentAt` — never `DateTime.now()` from client. Security rules enforce this via `request.time`.
- **Theme tokens only** — use `AppColors` / `AppTypography`, never raw hex/font names.
- **Routes only via `GoRouter`** — no `Navigator.push`. Confirm-action routes (`/post/new` submit, `/job/:id/confirm`) gate biometric.
- **`firebase_options.dart`** is generated by `flutterfire configure`. Do not hand-edit.
- **AI estimator key stays server-side.** Gemini key lives only in the proxy backend's env (currently planned: Supabase Edge Function env vars). Never in Dart code or `.env` checked into client. Backend choice can change (Edge Function / Workers / Functions); the server-side-only rule does not.
- **Photo upload limits.** Max 5 per post, compressed to ≤2 MB client-side before upload. Supabase bucket policy enforces size + content-type. Photo URLs stored in Firestore `posts.photos: array<string>` as full Supabase public URLs.
- **One role per account.** No UI to switch roles. Re-signup required.
- **Cash on completion.** No payment integration in MVP. Onboarding tells users this.

### Pre-existing security debts (deferred for demo scope)
- No CSP / COEP / COOP headers on the web build.
- Hive `app_prefs` cache is unencrypted.
- Admin moderation of `reports` is via Firestore console, not in-app UI.
- Supabase `photo` bucket is **public-read**, **public-write** until RLS policies wired. Anyone with anon key can upload until policies enforce Firebase UID-claim check.
- Cloud Functions not deployed (Spark plan). `estimateRepairCost` replaced by planned Supabase Edge Function (not yet built — AI estimator stubbed client-side). `onJobComplete` eco aggregation replaced by client-side derive-on-read in `EcoController` — no counters persisted on `users`. Both replacements explicitly chosen to avoid Blaze; reversible later.

---

## DO NOT

- **Never** import `flutter/`, `firebase_*`, or `cloud_*` packages inside any `domain/` layer — domain stays plain Dart.
- **Never** use `setState` for app/shared state — Riverpod providers only. UI-local ephemeral state (form focus, animation tickers) is the only exception.
- **Never** hardcode colors, font families, or text sizes — use `AppColors` / `AppTypography` only.
- **Never** use `Navigator.push` / `Navigator.pop` for navigation — GoRouter only (`context.go` / `context.push` / route constants in `app_routes.dart`).
- **Never** hand-edit `lib/firebase_options.dart` — regenerate via `flutterfire configure`.
- **Never** call `FirebaseRemoteConfig.instance` directly — read flags through `featureFlagsProvider`.
- **Never** write to the Hive `app_prefs` box outside the dedicated services. New keys need a new service.
- **Never** call `path_provider` or `dart:io File` without a `kIsWeb` guard.
- **Never** call Gemini (or any LLM API) directly from Dart code — go through a server-side proxy (current plan: Supabase Edge Function; Cloud Functions or Workers also acceptable). Backend choice can change; the no-direct-call rule does not.
- **Never** write `DateTime.now()` into a Firestore doc — use `FieldValue.serverTimestamp()`.
- **Never** allow client to set `ownerUid` to anything other than their own `request.auth.uid` — rules must reject.
- **Never** ship a profile-level biometric toggle — biometric stays scoped to the two confirmation gates.
- **Never** introduce role switching in the same account — MVP locks role at signup.
- **Photo storage = Supabase only** (architectural override 2026-05-11). Do not re-enable Firebase Storage. S3 and other backends still banned.
- **Never** add payment SDKs — MVP is cash on completion.

---

## Working rules (mandatory)

**Assumptions explicit.** If context missing, state the assumption before acting. Don't hallucinate hidden infra or invent unspecified services.

**Evidence before assertions.** Never claim a change is complete without running verification. "I edited the file" is not done — "I edited the file and here's the `flutter analyze` / `flutter test` output" is done. No "should work now."

**Surface concerns before major change:**
- Blast radius if this goes wrong?
- What assumptions are we making?
- Reversibility path?
- What are we NOT seeing because of momentum?

**Track scope drift.** Flag when:
- "Just one more thing" accumulates
- Nice-to-haves get treated as must-haves
- Ask was "fix bug X" but we're now "refactoring the entire module"

**Reversibility tiers:**
- **R0 (irreversible)** — STOP. Ask before proceeding. (force-push, dropping data, deleting branches, deploying to prod, deleting Storage objects, dropping Firestore docs in bulk, rotating Gemini key)
- **R1 (costly to reverse)** — Do it, but say why first. (schema migrations, rules changes, dependency upgrades, hand-edits to generated files, new Firestore index in prod)
- **R2 (easily reversed)** — Just do it. (local file edits, new tests, refactors with green tests, stage/unstage)

---

## Quality gates (must pass before merge)

| Gate | Requirement |
|---|---|
| **Correctness** | `flutter analyze` clean (zero warnings/errors) · `flutter test` green · domain layer (`lib/features/*/domain/`) >80% line coverage |
| **Security** | No secrets committed · Firestore rules + Storage rules reviewed for any new collection/path · auth state checked on every protected route · biometric gates enforced on the two required flows |
| **Accessibility** | `Semantics` labels on every interactive widget (buttons, list items, icon-only taps) · WCAG 2.2 AA contrast on `AppColors` pairings · tap targets ≥48×48 dp · dynamic type supported |
| **Performance** | No unbounded `ListView` (use `.builder` + key) · all images cached + compressed · streams disposed in `ref.onDispose` · no synchronous image work on the UI isolate for files >1 MB |

Coverage check: `flutter test --coverage && genhtml coverage/lcov.info -o coverage/html` (lcov optional, `--coverage` produces `lcov.info`).

---

## Configuration touch-points

- `lib/main.dart` — Hive box open, Firebase + Crashlytics init, `FeatureFlags` initialize + `featureFlagsProvider` override
- `lib/firebase_options.dart` — Firebase config (generated, do not hand-edit)
- `lib/core/config/feature_flags.dart` — Remote Config defaults (`_defaults` map) + typed getters (`ai_cost_estimator_enabled`)
- `lib/core/config/env.dart` — non-secret build flavors
- `firestore.rules` — security rules (validated in CI)
- `supabase_config.dart` — Supabase URL + anon key (anon key safe in client; RLS does enforcement)
- `firestore.indexes.json` — composite indexes (5 indexes — see projectscope § 4)
- `functions/src/index.ts` — legacy `estimateRepairCost` + `onJobComplete` scaffolds (kept only so `functions-lint` CI job has something to lint; not deployed; safe to delete)
- `supabase/functions/estimate-repair-cost/` — **planned** Supabase Edge Function for Gemini proxy (not yet created). Gemini key set via `supabase secrets set GEMINI_API_KEY=...`, never committed.
- `android/app/src/main/AndroidManifest.xml` — `USE_BIOMETRIC` permission, camera permission
- `web/manifest.json` — PWA manifest for Web target
- `.github/workflows/pr.yml` — analyze + format + test + functions TS build on PR
- `.github/workflows/build.yml` — APK + web bundle artifacts on push to `main`
- `.github/workflows/deploy.yml` — manual dispatch: `hosting` / `rules` / `all`

---

## Live infra (as of 2026-05-11)

| Resource | Value |
|---|---|
| Firebase project | `integrated-project-ii-group-iv` (Spark plan) |
| Hosting URL | https://integrated-project-ii-group-iv.web.app |
| Firebase console | https://console.firebase.google.com/project/integrated-project-ii-group-iv |
| Supabase project | `ocyoevgeawjelaxlqhmm` (free tier, single bucket `photo`) |
| GitHub repo | https://github.com/punkharb/Integrated-Project-II (private) |
| Required GitHub secrets | `FIREBASE_TOKEN`, `FIREBASE_SERVICE_ACCOUNT`. Gemini key NOT a GitHub secret — lives in Supabase Edge Function env (`supabase secrets set GEMINI_API_KEY=...`) when that function is built. |
| Required GCP IAM roles on `firebase-adminsdk-*` service account | `Firebase Admin`, `Firebase Hosting Admin` |
