---
name: clean-arch-feature-scaffolder
description: Scaffold a new Clean Architecture feature folder for the RepairApp Flutter codebase (data/domain/presentation layers, Riverpod controllers, Either<Failure,T> contracts, GoRouter wiring). Use this skill whenever the user wants to add a new feature module under lib/features/, create boilerplate for a posts/jobs/chats/ratings/profile-style feature, set up a repository pattern with Firestore datasource, or asks "add a new feature called X" / "scaffold a feature" / "create the folder structure for X". Also use when porting an existing feature to match the project's layering conventions or when reviewing whether a feature folder is structured correctly.
---

# Clean Architecture Feature Scaffolder

Scaffolds a new feature folder under `lib/features/<feature_name>/` matching the RepairApp project conventions: strict 3-layer separation, Riverpod controllers, `Either<Failure, T>` contracts, GoRouter routes.

## When to use

User says any of:
- "scaffold a feature called X"
- "add a new feature folder for X"
- "create the structure for the X feature"
- "set up data/domain/presentation for X"
- "I need a new repository for X"

## Workflow

### Step 1: Confirm 4 inputs

Ask once, batched:

1. **Feature name** (snake_case, single word) — e.g. `posts`, `jobs`, `chats`, `ratings`
2. **Domain entity** — name of the main type (PascalCase) — e.g. `Post`, `Job`, `Message`
3. **Datasource backend** — `firestore` (default) | `storage` | `functions` | `mixed`
4. **Needs presentation layer?** — yes (default) | no (data-only feature like `eco/` which is presentation-only)

Don't proceed without these.

### Step 2: Read the project root

Before writing any files, view `CLAUDE.md` and `docs/projectscope.md` at the repo root to:
- Confirm the feature isn't already scaffolded
- Read current schema in `docs/projectscope.md § 4` for the relevant collection
- Match the import patterns and naming conventions already in use

### Step 3: Generate the folder tree

Create this structure under `lib/features/<feature_name>/`:

```
<feature_name>/
├── data/
│   ├── <feature_name>_datasource.dart           # interface
│   ├── firestore_<feature_name>_datasource.dart # impl (if firestore)
│   └── <feature_name>_repository_impl.dart
├── domain/
│   ├── <entity>.dart                            # plain Dart model
│   ├── <feature_name>_repository.dart           # interface, returns Either<Failure, T>
│   └── failures.dart                            # optional, feature-specific failures
└── presentation/
    ├── screens/
    │   └── <feature_name>_screen.dart
    ├── controllers/
    │   └── <feature_name>_controller.dart
    ├── providers/
    │   └── <feature_name>_providers.dart
    └── widgets/                                 # feature-local widgets
```

If `Needs presentation layer = no`, omit the `presentation/` folder.

### Step 4: Generate boilerplate using templates

See `references/templates.md` for the exact code shells for each file. Apply substitutions:
- `<FeatureName>` → PascalCase (e.g. `Posts`)
- `<feature_name>` → snake_case (e.g. `posts`)
- `<Entity>` → PascalCase entity (e.g. `Post`)
- `<entity>` → camelCase entity (e.g. `post`)

### Step 5: Wire into the app

After creating files, do these in order:

1. **Add routes to `lib/core/router/app_routes.dart`** — append route constants
2. **Add route definitions to `lib/core/router/app_router.dart`** — register screens with guards
3. **Print a checklist of follow-ups** for the human:
   - Run `dart run build_runner build --delete-conflicting-outputs` if using `riverpod_generator`
   - Add the Firestore collection to security rules (`firestore.rules`)
   - Add composite indexes to `firestore.indexes.json` if any new queries
   - Add the feature to `docs/projectscope.md` § 3 (architecture layout)
   - Update CLAUDE.md schema block if new collection introduced

### Step 6: Run verification

After all files are written:
```bash
flutter analyze
```
Report any errors. Do NOT claim done until analyzer is clean.

## Hard rules to enforce

1. `domain/` files must have **zero** imports of `flutter/`, `firebase_*`, `cloud_*`, or `dart:io`. Plain Dart + `dartz` only.
2. Repository methods return `Either<Failure, T>` — never throw, never return raw `T`.
3. `presentation/controllers/` use `AsyncNotifier` (Riverpod 2.x generator pattern). No `setState` for shared state.
4. Datasources are the only place that import Firebase SDKs.
5. Screen files import only from `presentation/` and `domain/` of the same feature, plus `core/`.

## Out of scope

- Writing actual business logic (just generate skeletons with `// TODO:`).
- Setting up tests (hand to `flutter-test-writer` skill).
- Schema / rule changes (hand to `firebase_specialist` subagent).

## Reference

See `references/templates.md` for full file templates.
