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
| State | Riverpod 2.x (`riverpod_generator` for typed providers) |
| Nav | GoRouter with `routerProvider` watching `authStateProvider` |
| Auth | Firebase Authentication (Email/Password) + biometric confirmation (`local_auth` + Android Keystore on mobile; real WebAuthn ceremony on web with password fallback — client-side gesture, see § 8) |
| DB | Cloud Firestore (denormalized NoSQL, composite indexes) |
| File storage | Supabase Storage (post photos, mechanic portfolio) — architectural override 2026-05-11; Firebase Storage NOT used |
| Functions | Firebase Cloud Functions (TypeScript) — scaffolded but **not deployed** (Spark plan). Kept so `functions-lint` CI job has something to lint. Original estimator + eco trigger replaced — see § 10 and § 11. |
| Observability | Firebase Crashlytics (mobile, `kIsWeb` guard) + structured logging |
| Flags | Firebase Remote Config |
| Offline cache | Hive (`app_prefs` box, scoped services per key family) |
| AI | Gemini API — called **only** from Functions, never from client |
| Test | `flutter_test` (unit + widget) · `integration_test` (Android + Web) · `mocktail` |
| CI | GitHub Actions (analyze + test on PR, build on main) |

---

## 3. Clean Architecture layout

```
lib/
  core/
    config/              feature_flags.dart, env.dart
    local/               hive services (recent_feed_cache, draft_post_cache)
    network/             api_client.dart (Functions calls)
    theme/               AppColors, AppTypography
    router/              app_router.dart, app_routes.dart, guards
  features/
    auth/
      data/              firebase_auth_datasource, auth_repository_impl
      domain/            user.dart, auth_repository.dart (interface), Either<Failure,T>
      presentation/      login_screen, signup_screen, role_picker_screen, controllers
    posts/               sell + repair posts share this feature
      data/              firestore_posts_datasource, storage_datasource, posts_repository_impl
      domain/            post.dart, post_repository.dart, PostType enum
      presentation/      feed_screen, post_detail_screen, new_post_screen, filters
    jobs/                repair job workflow
      data/              firestore_jobs_datasource, jobs_repository_impl
      domain/            job.dart (state machine), job_repository.dart
      presentation/      job_detail_screen, my_jobs_screen, quote_dialog
    chat/
      data/              firestore_chat_datasource, chat_repository_impl
      domain/            message.dart, chat_repository.dart
      presentation/      chat_screen, chat_list_screen
    profile/             customer profile, mechanic profile (with portfolio + skill tags)
      data/              firestore_profile_datasource, profile_repository_impl
      domain/            customer_profile.dart, mechanic_profile.dart, profile_repository.dart
      presentation/      profile_screen, edit_profile_screen, portfolio_screen
    ratings/
      data/              firestore_ratings_datasource, ratings_repository_impl
      domain/            rating.dart, ratings_repository.dart
      presentation/      rate_dialog (no standalone screen)
    eco/                 eco-impact aggregation (presentation-only, reads from `posts`/`jobs`)
      presentation/      eco_dashboard_screen, eco_badge_widget, leaderboard_screen
    ai_estimator/
      data/              functions_estimator_datasource, estimator_repository_impl
      domain/            estimate.dart, estimator_repository.dart
      presentation/      estimator_dialog (entered from new_post_screen)
```

**Layer rules:**
- `domain/` is plain Dart. **Zero** Flutter / Firebase / Storage imports.
- `data/` implements domain interfaces, returning `Either<Failure, T>` from `dartz`.
- `presentation/` consumes domain via Riverpod providers. No direct datasource use.
- `eco/` is presentation-only — derives values from `posts` and `jobs` streams.

---

## 4. Firestore schema (denormalized)

```
users/{uid}
  - email: string
  - displayName: string
  - role: 'customer' | 'mechanic'
  - createdAt: serverTimestamp
  - avgRating: number          // maintained by ratings write path
  - ratingCount: int

users/{uid}/mechanicProfile/profile          (only if role=='mechanic')
  - skillTags: array<string>            // ['phone', 'furniture', 'appliances']
  - bio: string
  - verified: bool
  - avgRating: number
  - ratingCount: int
  - jobsCompleted: int

users/{uid}/portfolio/{portfolioId}
  - imageUrl: string
  - caption: string
  - createdAt: serverTimestamp

posts/{postId}
  - ownerUid: string
  - ownerName: string                    // denormalized for feed
  - type: 'sell' | 'repair_request'
  - title: string
  - description: string
  - category: string                     // 'electronics' | 'furniture' | ...
  - photos: array<string>                // Storage download URLs (≤5)
  - price: number                        // sell price OR repair budget
  - location: { lat, lng, label }        // meet-up / on-site location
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
  - fromUid: string
  - toUid: string
  - stars: int (1..5)
  - comment: string
  - tags: array<string>                   // e.g. on_time, fast_work, friendly, would_recommend
  - createdAt: serverTimestamp

reports/{reportId}                        // user-submitted reports
  - reporterUid: string
  - targetUid: string
  - reason: string
  - postId: string?
  - createdAt: serverTimestamp
```

**Composite indexes required:**
- `posts` (status ASC, category ASC, createdAt DESC) — feed filter
- `posts` (type ASC, status ASC, createdAt DESC) — feed by post type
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

| Path | Screen | Guard |
|---|---|---|
| `/login` | LoginScreen | redirect to `/home` if auth |
| `/signup` | SignupScreen → RolePickerScreen | redirect to `/home` if auth |
| `/home` | FeedScreen (default tab) | requires auth |
| `/post/new` | NewPostScreen | auth + role==customer |
| `/post/:id` | PostDetailScreen | auth |
| `/post/:id/quote` | QuoteDialog | auth + role==mechanic |
| `/jobs` | MyJobsScreen | auth |
| `/job/:id` | JobDetailScreen | auth + party of job |
| `/job/:id/confirm` | BiometricConfirmGate | auth + party of job |
| `/chats` | ChatListScreen | auth |
| `/chat/:chatId` | ChatScreen | auth + participant |
| `/profile` | ProfileScreen (own) | auth |
| `/profile/:uid` | ProfileScreen (other) | auth |
| `/profile/edit` | EditProfileScreen | auth |
| `/eco` | EcoDashboardScreen | auth |
| `/eco/leaderboard` | LeaderboardScreen | auth |

**Redirect logic in `routerProvider`:** watches `authStateProvider`; unauth on protected route → `/login`; auth on `/login` or `/signup` → `/home`; role mismatch → `/home` with snackbar.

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

Box `app_prefs` opened in `main.dart`. **Only dedicated services may write** to specific key families:

| Service | Key family | Purpose |
|---|---|---|
| `FeedCacheService` | `feed_v1_{filterHash}` | Last fetched feed, 50 items max, 1h TTL |
| `DraftPostService` | `draft_post` | Single in-progress new-post draft (survives kill) |
| `RecentChatsService` | `recent_chat_ids` | LRU chat list, cap 20 |

**Offline degradation:**
- Feed shows cached posts with "offline — last updated Xm ago" banner.
- New post → queue write, retry on reconnect.
- Chat → outbox queue, mark messages "sending" until ack.
- Crashlytics + structured log on every queue flush.

---

## 10. AI cost estimator (feature-flagged)

**Flow:**
1. Customer in `NewPostScreen` taps "Get AI estimate"
2. Photo uploaded to Supabase Storage temp path (`photo/tmp/{uid}/{file}`) → URL passed to Supabase Edge Function `estimate-repair-cost`
3. Edge Function calls Gemini with imageUrl + category + title
4. Returns `{ min, max, confidence }`
5. Customer chooses to adopt or override

**Two implementations in `lib/features/ai_estimator/data/estimator_client.dart`:**
- `SupabaseEstimatorClient` — real path; calls the Edge Function.
- `StubEstimatorClient` — returns randomized estimates with 800 ms delay; used when flag is off or function unavailable.

**Gated by flag `ai_cost_estimator_enabled` (default true, 1h TTL).**
**Rollback plan:** flip flag off in Remote Config console → client checks on next fetch (≤1h) → UI hides "Get AI estimate" button. No redeploy needed.

**Why server-side:** Gemini API key lives in Supabase Edge Function env vars only (`supabase secrets set GEMINI_API_KEY=...`). Never in Dart code or GitHub secrets (R1 compliance).

---

## 11. Eco impact computation

**Derive-on-read (no counters, no Cloud Function).** `EcoFirestoreDatasource.watchEcoForUid()` in `lib/features/eco/data/eco_firestore_datasource.dart` streams two Firestore queries and merges/dedupes by post ID:
- `posts where ownerUid == uid and status == done`
- `posts where matchedMechanicUid == uid and status == done`

- **CO₂ saved:** `kEcoCo2PerItemKg` tag-based lookup map (e.g. phone = 70 kg, laptop = 200 kg). No writes to Firestore.
- **No counters on `users` doc** — `itemsSavedCount` and `co2SavedKg` were removed when eco aggregation moved off Cloud Functions.
- **Eco badges:** computed client-side from item count thresholds (5, 10, 25, 50).
- **Leaderboard:** Firestore query `users where role==mechanic order by jobsCompleted desc limit 20`.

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
- `pr.yml` — on PR to main, five parallel jobs:
  - `analyze-and-test`: `flutter pub get` → `dart format --set-exit-if-changed` → `flutter analyze` → `flutter test --coverage --exclude-tags golden` → `python3 scripts/domain_coverage.py` (domain ≥ 80%) → upload `coverage-lcov` artifact
  - `web-smoke`: pub get → `nanasess/setup-chromedriver` → chromedriver on :4444 → `flutter drive feature_smoke_test` (headless Chrome) → `flutter drive app_smoke_test` (headless Chrome)
  - `functions-lint`: `npm ci` → `npm run build` (TypeScript compile check, not deployed)
  - `deps-audit`: `flutter pub outdated` (warn-only) + `npm audit --audit-level=high`
  - `secrets-scan`: gitleaks on full history
- `build.yml` — on push to main: build APK + Web bundle, upload artifacts
- `deploy.yml` — manual trigger: deploy web to Firebase Hosting, deploy Firestore rules + indexes

**Secrets in GitHub:**
- `FIREBASE_TOKEN` (for hosting deploy)
- `FIREBASE_SERVICE_ACCOUNT` (for Firebase Admin SDK in deploy workflows)
- Gemini key is **not** a GitHub secret — it lives in Supabase Edge Function env vars (`supabase secrets set GEMINI_API_KEY=...`) when the Edge Function is built

---

## 15. Pre-existing decisions (locked, do not relitigate without team approval)

- One account = one role at signup. **No** role switching in MVP.
- Sell flow = meet-up only. **No** shipping integration.
- Repair flow = on-site only. **No** drop-off shops.
- Photos max 5 per post, ≤2 MB each (client-side compressed).
- Location = manual lat/lng + label string. **No** map picker in MVP — use Google Places autocomplete later.
- Payment is **out of scope** for MVP — cash on completion. Note in onboarding.
- Reports go to a `reports` collection, reviewed manually by an admin via console. No in-app moderation UI.
