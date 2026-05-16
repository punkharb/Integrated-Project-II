---
description: Full RepairApp health check. Runs flutter analyze + unit tests + integration smoke + reports per-feature pass/fail. Zero-config — works on fresh clone.
argument-hint: "[--fast | --full | --integration]"
---

# /smoke — RepairApp Feature Health Check

One-shot smoke test for every RepairApp surface. Run after clone, before PR, before demo.

## What it runs

Default (no args) = **fast** profile:

1. `flutter pub get` — sync deps
2. `flutter analyze` — must be zero issues
3. `flutter test` — full unit + widget suite
4. `flutter test integration_test/app_smoke_test.dart` — boot smoke
5. `flutter test integration_test/feature_smoke_test.dart` — feature smoke (flags, providers, routes)
6. Optionally `flutter test --coverage` if `--full`

`--integration` only runs steps 4-5. `--full` adds coverage report (`flutter test --coverage`) and prints summary.

## Procedure (what Claude does when this fires)

1. **Always invoke the `repairapp-smoke` skill first** via Skill tool. Skill body owns the procedure detail; this file is the trigger.
2. After skill loads, run commands in order. Stop on first hard failure. Soft failures (single test) get logged then continue.
3. Report final table:

| Stage | Status | Detail |
|---|---|---|
| pub get | pass/fail | duration |
| analyze | pass/fail | issue count |
| unit + widget | pass/fail | N passed, M failed |
| app_smoke | pass/fail | boot duration |
| feature_smoke | pass/fail | failed feature list |
| coverage (`--full`) | % | target 80% domain |

4. If any RED — list exact `flutter test --plain-name "<name>"` reproduce commands.
5. If all GREEN — print: `READY · branch=<git branch> · commit=<short SHA>`.

## Friend bootstrap

New contributor opens repo, types `/smoke` — gets full health picture without reading docs first. If pass, friend ships. If fail, friend reads the table.

## Related

- Skill: `repairapp-smoke`
- Companion: `/flutter-build` (auto-fix analyze errors)
- Companion: `/flutter-test` (test-only loop)
- CLAUDE.md § "Quality gates"
