# Project Scope — RepairApp (placeholder name)

> Full blueprint: data schema, route table, role map, every gotcha.
> Lean entry point lives in `CLAUDE.md` at repo root.

---

## 1. Product summary

**Theme:** Fight excessive waste — keep broken/unused items out of landfill by connecting owners with repairers or buyers.
**SDG alignment:** SDG 12 (Responsible Consumption), SDG 13 (Climate Action).

**Core loop:**
- Customer posts a broken/unused item → either **sells** (meet-up) or **requests repair** (on-site).
- Mechanic browses feed → quotes a price → customer accepts → both confirm completion → mutual rating.

**Two roles:** `customer`, `mechanic`. One account = one role at signup. No role switching in MVP.

---

## 2. Tech stack

| Layer | Choice |
|---|---|
| UI | Flutter (Android + Web) |
| State | Riverpod 2.x (`riverpod_generator` for typed providers — codegen used across all 9 features) |
| Nav | GoRouter with `routerProvider` watching `authStateProvider` |
| Auth | Firebase Authentication (Email/Password) + biometric confirmation (`local_auth` + Android Keystore on mobile; real WebAuthn ceremony on web with password fallback — client-side gesture, see § 8) |
| DB | Cloud Firestore (denormalized NoSQL, composite indexes) |
| File storage | Supabase Storage (post photos, mechanic portfolio) — architectural override 2026-05-11; Firebase Storage NOT used |
| Functions | Firebase Cloud Functions (TypeScript) — **scaffolded but NOT deployed** (Spark plan, no Blaze). Folder kept so `functions-lint` CI job stays valid. Eco aggregation → client-side derive (see § 11). |
| Observability | Firebase Crashlytics (mobile, `kIsWeb` guard) + structured logging |
| Flags | Firebase Remote Config |
| Offline cache | Hive (`app_prefs` box, scoped services per key family) |
| AI | Gemini API — called **only** from Supabase Edge Function `estimate-repair-cost` (deployed PR #47, Gemini 2.5 Flash, SSRF-guarded, JWT-verified). `estimatorClientProvider` → `SupabaseEstimatorClient`. Key in Supabase env, never in Dart. |
| Test | `flutter_test` (unit + widget) · `integration_test` (Android + Web) · `mocktail` |
| CI | GitHub Actions (analyze + test on PR, build on main) |

---

## 3. Clean Architecture layout

```
lib/
  core/
    config/              feature_flags.dart, env.dart, supabase_config.dart
    local/               FeedCacheService, DraftPostService, RecentChatsService
    services/            BiometricAuthService, PinService, SupabasePhotoUpload, WebAuthnService,
                         SupabaseAuthBridge (exchanges Firebase ID tokens for Supabase JWTs → Storage RLS)
    theme/               AppColors, AppTypography, OnboardingTheme
    router/              app_router.dart, app_routes.dart
  features/
    auth/
      data/              firebase_auth_datasource, auth_repository_impl
      domain/            user.dart, auth_repository.dart (interface), Either<Failure,T>
      presentation/      login_screen, intro_screens (walkthrough), onboarding flow screens,
                         onboarding_controller, pin_set_screen, pin_confirm_screen,
                         profile_setup_screen, role_picker_screen, web_confirm_gate
    posts/               sell + repair posts share this feature
      data/              firestore_posts_datasource, storage_datasource, posts_repository_impl
      domain/            post.dart, post_repository.dart, PostCategory enum
      presentation/      feed_screen, repair_details_screen, new_post_flow, edit_post_screen,
                         post_providers, new_post_controller
    jobs/                repair job workflow
      data/              firestore_jobs_datasource, jobs_repository_impl
      domain/            job.dart (state machine), job_repository.dart
      presentation/      job_detail_screen, my_jobs_screen, job_confirm_screen, quote_dialog
    chat/
      data/              firestore_chat_datasource, chat_repository_impl
      domain/            message.dart, chat_repository.dart
      presentation/      chat_detail_screen, chat_list_screen
    profile/             customer + mechanic profile (portfolio, badges)
      data/              firestore_profile_datasource, profile_repository_impl
      domain/            profile.dart, portfolio_item.dart, profile_repository.dart
      presentation/      profile_screen, edit_profile_screen, badges_screen
    ratings/
      data/              firestore_ratings_datasource, ratings_repository_impl
      domain/            rating.dart, ratings_repository.dart
      presentation/      ratings_providers (no standalone screen; rate_dialog inline)
    eco/                 eco-impact — client-side derive from Firestore `posts` streams
      data/              eco_firestore_datasource, eco_repository_impl
      domain/            eco_impact.dart (tag table), eco_summary.dart, eco_repository.dart
      presentation/      eco_controller (thin alias), eco_providers, eco_summary_card,
                         leaderboard_screen
    ai_estimator/        feature-flagged, deployed (PR #47)
      data/              estimator_client.dart (SupabaseEstimatorClient → Edge Function; StubEstimatorClient kept for test injection)
      domain/            estimate.dart
      presentation/      estimate_button (entry point from new_post_flow), estimator_providers
    reports/
      data/              report_firestore_datasource, report_repository_impl
      domain/            report.dart (ReportReason enum, NewReport), report_repository.dart
      presentation/      report_sheets (full flow in a bottom-sheet stack), report_providers
```

**Layer rules:**
- `domain/` is plain Dart. **Zero** Flutter / Firebase / Storage imports.
- `data/` implements domain interfaces, returning `Either<Failure, T>` from `dartz`.
- `presentation/` consumes domain via Riverpod providers. No direct datasource use.
- `eco/` has its own data/domain/presentation layers; `EcoController` is a thin re-export alias kept for call-site compatibility. All real logic is in `EcoFirestoreDatasource` → `EcoRepository`.

---

## 4. Firestore schema (denormalized)

```
users/{uid}
  - email: string
  - displayName: string
  - role: 'customer' | 'mechanic'
  - avatarId: string                      // icon ID for profile avatar
  - city: string
  - bio: string
  - createdAt: serverTimestamp
  // NOTE: eco counters (itemsSavedCount, co2SavedKg) are NOT stored here.
  // They are derived on-read from `posts` by EcoFirestoreDatasource (see § 11).

users/{uid}/mechanicProfile/profile          (only if role=='mechanic')
  - skillTags: array<string>            // ['phone', 'furniture', 'appliances']
  - bio: string
  - verified: bool
  - avgRating: number
  - ratingCount: int
  - jobsCompleted: int

users/{uid}/portfolio/{portfolioId}
  - photoUrl: string
  - createdAt: serverTimestamp

posts/{postId}
  - ownerUid: string
  - ownerName: string                    // denormalized for feed
  - category: 'repair' | 'sell'         // PostCategory enum
  - tagId: string                        // item tag (e.g. 'phone', 'furniture') — drives eco lookup
  - title: string
  - description: string
  - photos: array<string>                // Supabase public URLs (≤5)
  - priceMin: number                     // customer budget range min
  - priceMax: number                     // customer budget range max
  - city: string
  - status: 'open' | 'matched' | 'in_progress' | 'done' | 'cancelled'
  - matchedMechanicUid: string?
  - createdAt: serverTimestamp
  - updatedAt: serverTimestamp

jobs/{jobId}                             // created when mechanic accepts repair_request
  - postId: string
  - customerUid: string
  - mechanicUid: string
  - quotedPrice: number
  - status: 'matched' | 'in_progress' | 'done' | 'cancelled'
  - customerConfirmedDone: bool
  - mechanicConfirmedDone: bool
  - co2SavedKg: number                   // computed at done
  - createdAt: serverTimestamp
  - completedAt: serverTimestamp?

chats/{chatId}                           // chatId = sorted(uidA, uidB).join('_')
  - participants: array<string>          // [customerUid, mechanicUid]
  - postId: string
  - lastMessage: string
  - lastMessageAt: serverTimestamp

chats/{chatId}/messages/{msgId}
  - senderUid: string
  - text: string
  - sentAt: serverTimestamp

ratings/{ratingId}                        // mutual, one per job per direction
  - jobId: string
  - raterUid: string
  - rateeUid: string
  - stars: int (1..5)
  - comment: string
  - createdAt: serverTimestamp

reports/{reportId}                        // user-submitted reports
  - reporterUid: string
  - subjectUid: string?                   // uid of the reported user (optional)
  - reason: string                        // ReportReason.id (enum name)
  - details: string                       // free-text description
  - postId: string?                       // associated post (optional)
  - status: string                        // 'open' on create; updated by admin
  - createdAt: serverTimestamp
```

**Composite indexes — 15 deployed** (see `firestore.indexes.json` for the full list). Minimum required set:
- `posts` (status ASC, category ASC, createdAt DESC) — feed filter
- `posts` (category ASC, status ASC, createdAt DESC) — feed by category
- `jobs` (mechanicUid ASC, status ASC, createdAt DESC) — "my jobs"
- `jobs` (customerUid ASC, status ASC, createdAt DESC) — customer's job list
- `ratings` (rateeUid ASC, createdAt DESC) — mechanic profile reviews

---

## 5. Job state machine

```
posts.status:    open ── matched ── in_progress ── done
                   │       │            │
                   └───────┴────────────┴── cancelled (terminal)

jobs.status:     matched ── in_progress ── done
                    │            │
                    └────────────┴── cancelled
```

**Transitions:**
- `open → matched`: mechanic submits quote, customer accepts → creates `jobs/{jobId}`, post.status='matched'
- `matched → in_progress`: mechanic taps "Start" (biometric confirmation required)
- `in_progress → done`: **both** `customerConfirmedDone` and `mechanicConfirmedDone` must be true
- Either party can move to `cancelled` if status ≤ `in_progress`

---

## 6. RBAC matrix

| Resource | customer | mechanic | owner of doc | unauth |
|---|---|---|---|---|
| `users/{uid}` read | own only | own only | self | ❌ |
| `users/{uid}` write | self only | self only | self | ❌ |
| `mechanicProfile/profile` read | ✅ | ✅ | ✅ | ❌ |
| `mechanicProfile/profile` write | ❌ | self only | ❌ | ❌ |
| `posts` read | ✅ (status==open) | ✅ (status==open) | ✅ all own | ❌ |
| `posts` create | ✅ (type any) | ❌ | — | ❌ |
| `posts` update | owner: status, description | matched mechanic: status | owner full | ❌ |
| `jobs` read | self party only | self party only | — | ❌ |
| `jobs` create | ❌ | when accepting open repair post | — | ❌ |
| `jobs` update | own confirm field only | own confirm field only | — | ❌ |
| `chats/messages` | participants only | participants only | — | ❌ |
| `ratings` create | after job.done, once | after job.done, once | — | ❌ |
| `ratings` read | ✅ all | ✅ all | — | ❌ |
| `reports` create | ✅ | ✅ | — | ❌ |
| `reports` read | ❌ | ❌ | — | ❌ (admin only) |

**Critical rule patterns (Firestore):**
- Use `request.auth.uid` for ownership checks.
- Use `request.resource.data.diff(resource.data).affectedKeys()` to enforce field-level update permissions (e.g. confirmer can only flip their own `*ConfirmedDone` field).
- Use `request.time` for server-side timestamp validation on `createdAt` / `updatedAt`.
- Reject any write where `request.resource.data.ownerUid != request.auth.uid` on create.

---

## 7. Route table (GoRouter)

### Auth / Onboarding (unauth routes — redirect to `/home` if already logged in)

| Path | Screen | Notes |
|---|---|---|
| `/login` | LoginScreen | Cold-start default |
| `/signup` | — | Permanent redirect → `/onboarding/profile` |
| `/onboarding/profile` | ProfileSetupScreen | Collects name, email, city, bio, password |
| `/onboarding/role` | RolePickerScreen | Customer or Mechanic |
| `/onboarding/pin-set` | PinSetScreen | Choose 6-digit PIN |
| `/onboarding/pin-confirm` | PinConfirmScreen | Re-enter PIN to confirm |
| `/onboarding/intro` | IntroScreens | Post-signup 3-page carousel; calls `OnboardingController.commit()` then navigates to `/home` |

### App routes (require auth — unauth redirects to `/login`)

| Path | Screen | Notes |
|---|---|---|
| `/home` | FeedScreen | Default after login |
| `/post/new` | NewPostFlow | Customer-only; mechanic redirected to `/home?denied=post` |
| `/post/:id` | RepairDetailsScreen | Any authenticated user |
| `/post/:id/edit` | EditPostScreen | Owner only (enforced in screen) |
| `/jobs` | MyJobsScreen | Both roles see relevant jobs |
| `/job/:id` | JobDetailScreen | Parties of the job |
| `/job/:id/confirm` | JobConfirmScreen | Done-confirmation gate (biometric) |
| `/chats` | ChatListScreen | — |
| `/chat/:chatId` | ChatDetailScreen | — |
| `/profile` | ProfileScreen (own) | — |
| `/profile/:uid` | ProfileScreen (other) | — |
| `/profile/edit` | EditProfileScreen | — |
| `/profile/badges` | BadgesScreen (own) | — |
| `/profile/:uid/badges` | BadgesScreen (other) | — |
| `/eco/leaderboard` | LeaderboardScreen | — |
| `/report` | ReportFlow (bottom-sheet stack) | — |

> **Not a route:** `/post/:id/quote` and the biometric PIN prompt are modal bottom sheets launched from within screens, not GoRouter routes.
> **No `/eco` route:** the eco dashboard is the `BadgesScreen` / `EcoSummaryCard` embedded in `ProfileScreen`. Only `/eco/leaderboard` has a GoRoute.

**Redirect logic in `routerProvider`:**
- `auth.isLoading` → pass-through (null)
- `FirebaseAuth.instance.currentUser == null` and not on an unauth/onboarding route → `/login`
- Logged in and on an unauth/onboarding route → `/home`
- Mechanic navigating to `/post/new` → `/home?denied=post` (FeedScreen shows snackbar, then strips the query param)

---

## 8. Biometric flow (R1 requirement)

**Use cases (only two):**
1. **Posting an item** — confirm before publishing (`/post/new` → submit gate)
2. **Accepting a job** — mechanic confirms acceptance of `matched → in_progress`

**Storage:**
- Mobile: Android Keystore via `local_auth` — auth token cached in encrypted prefs, key never leaves keystore.
- Web: **real WebAuthn ceremony** (`WebAuthnService`, `navigator.credentials.create/get`, `userVerification:'required'`) via `dart:js_interop` + `package:web` (conditional import → mobile never compiles js_interop). Credential ids stored in `users/{uid}.webauthnCredentialIds`. **Client-side user-verification gesture only** — same trust model as mobile `local_auth`, NOT server-verified (no backend relying-party verifier; challenge client-generated). Falls back to password re-auth when unsupported/cancelled.
- `kIsWeb` branch in `BiometricAuthService`; web gate orchestrated by `showWebConfirmGate`.

**Web gate (R1).** When `kIsWeb`, both confirmation gates call `showWebConfirmGate`
(`lib/features/auth/presentation/web_confirm_gate.dart`): it runs the WebAuthn ceremony via
`WebAuthnService` (lazy-registering the platform passkey on first use), and on
unsupported/cancel falls back to `WebPasswordConfirmModal`
(`reauthenticateWithCredential`). Returns `true` only on a verified gesture or successful
re-auth; `false` on not-signed-in/cancel/failure. Passwords/assertions are never logged.
Remaining ceiling: full server-side WebAuthn (RP assertion verification) needs a backend
verifier (Blaze Cloud Function or Supabase Edge Function) — out of scope for the Spark-plan MVP.

**No profile-level biometric toggle.** Biometric scoped to the two confirmation gates above.

---

## 9. Offline-first strategy (Hive)

Box `app_prefs` opened in `main.dart` via `Hive.initFlutter()` + `Hive.openBox('app_prefs')` before `runApp`. **Only dedicated services may write** to specific key families:

| Service | Key family | Purpose |
|---|---|---|
| `FeedCacheService` | `feed_v1_{filterHash}` | Last fetched feed, 50 items max, 1h TTL |
| `DraftPostService` | `draft_post` | Single in-progress new-post draft (survives kill) |
| `RecentChatsService` | `recent_chat_ids` | LRU chat list, cap 20 |

New keys require a new service in `lib/core/local/`. Nothing else writes to `app_prefs` directly.

> **Integration tests** that use `routerProvider` must call `Hive.initFlutter()` + `Hive.openBox('app_prefs')` in `setUpAll` before pumping the widget — the router reads Hive at construction time.

---

## 10. AI cost estimator (feature-flagged, deployed)

**Flow (target):**
1. Customer in `NewPostFlow` taps the AI estimate button (`estimate_button.dart`)
2. Photo bytes uploaded to Supabase `photo/tmp/{uid}/{file}.jpg`
3. Supabase Edge Function `estimate-repair-cost` receives the public URL + category + title
4. Edge Function calls Gemini API → returns `{ min, max, confidence }`
5. Customer accepts or overrides the suggested price range

**Current state:** `estimatorClientProvider` returns `SupabaseEstimatorClient` (deployed PR #47). Edge Function `supabase/functions/estimate-repair-cost/index.ts` is live (Gemini 2.5 Flash, SSRF-guarded, JWT-verified). `StubEstimatorClient` is kept in `estimator_client.dart` for test injection only — not used at runtime. Unit tests at `test/features/ai_estimator/`.

**Gated by flag `ai_cost_estimator_enabled` (default true, 1h TTL).**
**Rollback:** flip flag off in Remote Config console → button disappears within ≤1h, no redeploy.

**Key constraint (survives any backend swap):** Gemini API key stays server-side only — in Supabase Edge Function env (`supabase secrets set GEMINI_API_KEY=...`), never in Dart code or `.env` checked into the client. If Blaze plan becomes available, the Edge Function can be ported to Cloud Functions; the no-client-key rule does not change.

---

## 11. Eco impact computation

**Derive-on-read (no Cloud Function, no counters on `users` doc):**

`EcoFirestoreDatasource.watchEcoForUid(uid)` merges two Firestore streams:
- `posts where ownerUid == uid and status == 'done'` (items the customer got repaired)
- `posts where matchedMechanicUid == uid and status == 'done'` (jobs the mechanic fixed)

It deduplicates by doc ID and computes `EcoSummary` (itemsSavedCount, co2SavedKg, itemsWeightKg) using `ecoCo2For(tagId)` from the domain tag table (`eco_impact.dart`). Exposed via `ecoForUidProvider` (a `StreamProvider.autoDispose.family<EcoSummary, String>`).

- **Eco badges:** thresholds on `itemsSavedCount` (5, 10, 25, 50) computed in `BadgesScreen`.
- **Leaderboard:** `leaderboardProvider` streams top-20 from Firestore `users` collection ordered by `jobsCompleted desc`, limit 20.
- **Reversibility:** if read volume becomes a problem, a Cloud Function (Blaze) or scheduled Supabase Edge Function can write denormalized counters to `users` doc and the repository swaps to reading those — client UI unchanged.

---

## 12. Subagent orchestrator routing

This repo uses **5 scoped subagents** under `.claude/agents/`. Dispatch in parallel via the Task tool for any non-trivial task.

| Agent | Owns | Mode |
|---|---|---|
| `architect` | Layering, provider graph, schema decisions, route map | Diagnose only — no edits |
| `flutter_engineer` | Screens, controllers, providers, GoRouter, theme, `kIsWeb` branches | Edits |
| `firebase_specialist` | Firestore queries/schema, Storage, Functions, security rules | Edits |
| `qa_engineer` | Test suite, `flutter analyze`, manual flow QA | Diagnose + test edits |
| `security` | Auth, Firestore rules, RBAC, biometric, secrets, CVEs | Diagnose only |

**Routing rules (one-line decision before dispatch):**

| Topic / verb | Route to |
|---|---|
| "design / plan / where should X live" | `architect` |
| "implement screen / provider / route" | `flutter_engineer` |
| "Firestore query / rule / Function / index" | `firebase_specialist` |
| "test / coverage / analyzer failure" | `qa_engineer` |
| "audit rule / RBAC / secret / CVE / biometric" | `security` |
| "review this PR" | `architect` + `security` in parallel (both read-only) |

**Plan Mode required for:**
- Adding a new feature folder under `lib/features/`
- Schema migration (any new collection or field rename)
- New Firestore index
- Any change touching rules

**Read-only reviewers (rule R3):**
- `flutter_engineer` writes → `architect` reviews
- `firebase_specialist` writes → `security` reviews
- Every PR has `qa_engineer` run the full gate set

---

## 13. Quality gate baselines

| Gate | Target |
|---|---|
| Correctness | `flutter analyze` clean · `flutter test` green · domain layer >80% coverage |
| Security | Firestore rules + Storage rules reviewed · no secrets in repo · `dart pub deps --json` no high CVEs |
| Accessibility | WCAG 2.2 AA contrast on `AppColors` · Semantics on every tap target · ≥48dp tap area · dynamic type supported |
| Performance | No unbounded `ListView` · all images cached + compressed · streams disposed in `ref.onDispose` |

---

## 14. CI/CD touch-points

`.github/workflows/`:
- `pr.yml` — on PR, 6 parallel jobs:
  - `analyze-and-test` — `flutter pub get` → `dart format --set-exit-if-changed` → `flutter analyze` → `flutter test --coverage --exclude-tags golden` → domain coverage ≥80% check → upload coverage artifact
  - `web-smoke` — start chromedriver → `flutter drive` (headless Chrome) running `feature_smoke_test` + `app_smoke_test`
  - `functions-lint` — TS build of `functions/` (no deploy, scaffold only)
  - `edge-fn-typecheck` — Deno type-check of `supabase/functions/estimate-repair-cost/`
  - `deps-audit` — `pub outdated` (warn-only) + `npm audit --audit-level=high` (fail on high+)
  - `secrets-scan` — `gitleaks/gitleaks-action@v2`
- `build.yml` — on push to main: `build-apk` + `build-web` jobs, upload artifacts
- `deploy.yml` — manual trigger: `hosting` / `rules` / `edge-function` / `all` targets
  - `deploy-hosting` — `flutter build web --release` + `firebase deploy --only hosting`
  - `deploy-rules` — `firebase deploy --only firestore:rules,firestore:indexes`
  - `deploy-edge-function` — `supabase functions deploy estimate-repair-cost` (uses `SUPABASE_ACCESS_TOKEN`)

**Secrets in GitHub:**
- `FIREBASE_TOKEN` — hosting + rules deploy (`firebase deploy`)
- `FIREBASE_SERVICE_ACCOUNT` — legacy, kept for fallback
- `SUPABASE_ACCESS_TOKEN` — edge function deploy (`supabase functions deploy`)

> `GEMINI_API_KEY` is **not** a GitHub secret. It lives in Supabase Edge Function env (`supabase secrets set GEMINI_API_KEY=...`) and is set when the `estimate-repair-cost` Edge Function is deployed. Never committed to the repo.

---

## 15. Pre-existing decisions (locked, do not relitigate without team approval)

- One account = one role at signup. **No** role switching in MVP.
- Sell flow = meet-up only. **No** shipping integration.
- Repair flow = on-site only. **No** drop-off shops.
- Photos max 5 per post, ≤2 MB each (client-side compressed).
- Location = manual lat/lng + label string. **No** map picker in MVP — use Google Places autocomplete later.
- Payment is **out of scope** for MVP — cash on completion. Note in onboarding.
- Reports go to a `reports` collection, reviewed manually by an admin via console. No in-app moderation UI.
