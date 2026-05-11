---
name: flutter-test-writer
description: Write unit, widget, and integration tests for the RepairApp Flutter codebase using mocktail fakes, riverpod ProviderContainer, and the project's Either<Failure,T> contracts. Use this skill whenever the user wants to add tests, hit the >80% domain coverage requirement, write a widget test for a screen, mock a Firestore datasource, set up integration tests for Android or Web, fix a failing test, or asks "write tests for X" / "test this controller" / "coverage for this feature". Also use proactively after scaffolding a new feature — every feature needs a matching test file before it can merge.
---

# Flutter Test Writer

Writes tests for the RepairApp codebase targeting the four quality gates: correctness (>80% domain coverage), security (rules tests), accessibility, performance. Uses `mocktail` for fakes, `flutter_test` for widget tests, `integration_test` for cross-platform.

## When to use

User says any of:
- "write tests for X"
- "test this controller / repository / screen"
- "add coverage for X feature"
- "set up integration test"
- "the test is failing, fix it"
- "mock the firestore datasource"

Also proactively after `clean-arch-feature-scaffolder` creates a new feature.

## Workflow

### Step 1: Identify what to test

Ask which layer the user wants tested (skip if obvious from context):

- **Domain** — pure Dart, easiest, biggest coverage win (count toward >80%)
- **Repository impl** — test `Either<Failure, T>` mapping, error handling
- **Controller** — test state transitions with `ProviderContainer`
- **Widget** — test rendering, interactions
- **Integration** — full flow Android + Web (required for submission)

### Step 2: Read the target file

Before writing, view the source file to extract:
- Exact method signatures
- Imports (so the test imports match)
- Domain types used

### Step 3: Pick the matching template

See `references/test_patterns.md` for full templates. Quick map:

| Target | Template section |
|---|---|
| Domain entity | "Unit test — domain model" |
| Repository impl | "Unit test — repository with fake datasource" |
| Controller | "Controller test — ProviderContainer" |
| Screen widget | "Widget test — screen with overrides" |
| Full user flow | "Integration test — flow" |

### Step 4: Place the file

Mirror the source structure:

```
lib/features/posts/domain/post.dart
→ test/features/posts/domain/post_test.dart

lib/features/posts/data/posts_repository_impl.dart
→ test/features/posts/data/posts_repository_impl_test.dart

lib/features/posts/presentation/screens/feed_screen.dart
→ test/features/posts/presentation/screens/feed_screen_test.dart
```

Integration tests live under `integration_test/` at the repo root, NOT `test/`.

### Step 5: Run the test

After writing:

```bash
# Single file
flutter test test/features/<feature>/<path>_test.dart

# Full suite
flutter test

# With coverage
flutter test --coverage
```

Report the result. Do NOT claim done if any test fails or analyzer is red.

### Step 6: Coverage report

If user asked for coverage explicitly:

```bash
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
```

Tell the user where the HTML report is (`coverage/html/index.html`). Domain layer must be >80% line coverage to merge.

## Hard rules

1. **Mock the datasource, not Firebase directly.** Use `mocktail` against the `<FeatureName>DataSource` interface. Never spin up `FakeFirebaseFirestore` unless integration-testing rules.
2. **Use `ProviderContainer` with overrides** for controller tests. No real Firebase.
3. **Widget tests pump under `ProviderScope`** with overridden providers. Never let a widget try to hit real Firestore.
4. **Test `Either<Failure, T>` both branches.** Every repository method needs at least one `Right` test and one `Left` test.
5. **Integration tests run on both Android and Web** (`flutter test integration_test/ -d <device>`). One platform is not enough for submission.
6. **Semantics in widget tests.** When testing screens, include at least one `expect(find.bySemanticsLabel(...), findsOneWidget)` to lock in accessibility.
7. **No real network.** Stub `fetchPdfBytes`, `http.get`, biometric prompts, AI estimator Functions calls.

## Common pitfalls

- **Forgetting `tearDown`** → state leaks between tests. Always dispose `ProviderContainer`.
- **`pumpAndSettle` infinite spinners** → use `pump(Duration(...))` with explicit time for indeterminate animations.
- **Mocking `Stream<T>`** → use `Stream.fromIterable([list])` not `mockController.stream`.
- **Async/await in `setUp`** but registering a sync mock → registerFallbackValue first.
- **Forgetting golden tests** — submission requires golden files. See `references/test_patterns.md § Golden tests`.

## Out of scope

- Test infrastructure setup (one-time `pubspec.yaml` adds — flutter_engineer handles).
- CI workflow config (`.github/workflows/`).
- Production data seeding / fixtures beyond per-test setup.

## Reference

See `references/test_patterns.md` for full code templates of each test type.
