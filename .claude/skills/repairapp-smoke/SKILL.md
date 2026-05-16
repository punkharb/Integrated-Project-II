---
name: repairapp-smoke
description: Run when user types /smoke or asks "is RepairApp healthy" or "test everything". Owns the smoke-test procedure for RepairApp — pub get, analyze, unit + widget + integration tests, reports per-feature pass/fail table. Friend-bootstrap path: a contributor opens the repo and runs /smoke to confirm everything works before touching code.
---

# RepairApp Smoke Procedure

Single source of truth for the `/smoke` slash command and any "test all features" ask.

## Scope

What this skill verifies is **client-side reachability and correctness**, not live backend health. Cannot:

- Hit Firestore with real test credentials (no test user provisioned).
- Verify Supabase Storage public bucket policy (would need a write/read round-trip with anon key — out of scope for client unit tests).
- Call the planned Supabase Edge Function for the AI estimator (not deployed yet — flagged off by default in MVP build, and stub returns mock).

What it does verify:

- Build is green: `flutter analyze` passes with zero issues.
- All unit + widget tests pass: `flutter test`.
- App boots without throwing: `integration_test/app_smoke_test.dart` (existing).
- Feature flags initialize and key providers wire: `integration_test/feature_smoke_test.dart`.
- Key routes mount without router throwing.
- Theme + colors compile (existing `test/golden/app_colors_palette_test.dart`).

## Step-by-step

Run from repo root. PowerShell on Windows; bash on macOS/Linux. Commands identical.

```bash
flutter pub get
flutter analyze
flutter test
flutter test integration_test/app_smoke_test.dart
flutter test integration_test/feature_smoke_test.dart
```

Stop on first hard failure (analyze errors, compile failures, `pub get` resolution failure). Soft failures (one test red) get logged but the rest of the pipeline still runs.

## Reporting

After all stages run, emit a single table. Example:

```
Stage              Status   Detail
-----------------  -------  -------------------------------
pub get            pass     1.2s
analyze            pass     0 issues
unit + widget      pass     12/12 (0.4s)
app_smoke          pass     boot 1.8s
feature_smoke      pass     flags + providers + routes
-----------------  -------  -------------------------------
READY · branch=main · commit=de14f54
```

Bad case:

```
Stage              Status   Detail
-----------------  -------  -------------------------------
pub get            pass     1.1s
analyze            FAIL     3 issues — see analyze output
unit + widget      skip
app_smoke          skip
feature_smoke      skip
-----------------  -------  -------------------------------
BLOCKED · fix analyze first · run /flutter-build
```

## Failure routing

| Stage red | Hand off to |
|---|---|
| pub get | `dart-build-resolver` agent (pub dependency conflicts) |
| analyze | `dart-build-resolver` agent or `/flutter-build` |
| unit + widget | `qa_engineer` agent (read failing test, propose fix) |
| app_smoke | `flutter_engineer` agent (router or provider scope issue) |
| feature_smoke | `flutter_engineer` + `firebase_specialist` (provider wiring, Firebase init) |

## Live backend smoke (optional, future)

A real "API smoke" that hits live Firebase + Supabase needs:

- Throwaway test user provisioned in `users` collection with role `customer`.
- Auth credentials in `--dart-define=SMOKE_EMAIL=... --dart-define=SMOKE_PASSWORD=...`.
- `flutter test integration_test/live_backend_smoke_test.dart` that signs in, reads a feed page, writes then deletes a draft post, downloads a known photo from `photo/posts/<seed>/0.jpg`, calls the AI estimator with the flag on (mock returns `{min,max,confidence}`).

Not built yet — gated by R0 decision (provisioning a real test user touches prod data). Add only when explicitly asked.

## Friend bootstrap intent

The point of this skill is that a new contributor — friend, reviewer, examiner — opens the repo, opens Claude Code, types `/smoke`, and within ~60 seconds knows the project's health without ever reading `docs/projectscope.md` or `CLAUDE.md` first.

If `/smoke` is green, the friend can confidently start work. If red, the friend has a precise failure point and a known agent to dispatch.

## Constraints

- Never auto-run `flutter clean` — it nukes `build/` and slows the loop. Suggest it only when caches look corrupted.
- Never auto-upgrade Flutter — even if "a new version is available" prints. Version drift is R1; ask first.
- Never push to remote as part of `/smoke`.
- Do not modify source files during `/smoke`. Smoke is read-only verification.
