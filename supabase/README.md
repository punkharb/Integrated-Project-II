# Supabase config — RepairApp

Single project: `ocyoevgeawjelaxlqhmm` (free tier).
Single bucket: `photo` (public-read).

This directory holds **policy source-of-truth** for the Supabase side of the
backend. Firestore + Firebase Auth still live in their respective configs
(`firestore.rules`, `firestore.indexes.json`, `firebase.json`). Photo storage
is the only thing on Supabase.

## Bucket

| Bucket | Visibility | Purpose |
|---|---|---|
| `photo` | public-read | All user-uploaded images (posts, portfolio, chats, AI-estimator tmp) |

## Path prefixes in use

The Flutter client writes under these prefixes only. Anything else is a bug.

| Prefix | Writer | Example key | Code |
|---|---|---|---|
| `posts/{postId}/{idx}.jpg` | Post owner during new-post submit | `posts/abc123/0.jpg` | `SupabasePhotoUpload.uploadPostPhoto` |
| `portfolio/{uid}/{id}.jpg` | Mechanic during portfolio edit | `portfolio/uid_xyz/p1.jpg` | (planned) |
| `tmp/{uid}/{file}.jpg` | AI estimator (Edge Function input) | `tmp/uid_xyz/estimate-1.jpg` | `SupabasePhotoUpload.uploadTmp` |
| `chats/{chatId}/{epoch}-{uid}.jpg` | Chat participants | `chats/c_42/1715952000000-uid_xyz.jpg` | `SupabasePhotoUpload.uploadChatImage` |

## Policies

Source of truth lives in `supabase/policies/photo_bucket.sql`. Two flavors
are provided in the same file:

1. **Broad MVP policy (active block at the top)** — any authenticated *or*
   anon caller may insert/select/update/delete anything under the `photo`
   bucket. This matches the "pre-existing security debt" line in `CLAUDE.md`
   ("public-read, public-write until RLS policies are wired") and exists so
   the demo path (post photos + chat images) works without a Firebase-UID
   custom JWT into Supabase.

2. **Per-path alternative (commented block at the bottom)** — same write
   permissions, but scoped to the four known prefixes only. Still grants
   `anon`. Use this once you want to reject random root-level uploads but
   are not yet ready to wire UID-claim verification.

## How to apply

### Via Supabase Studio (recommended for one-off)

1. Open <https://supabase.com/dashboard/project/ocyoevgeawjelaxlqhmm/sql>.
2. Open `supabase/policies/photo_bucket.sql` in your editor.
3. Copy the entire file contents.
4. Paste into the SQL editor.
5. Click **Run**.
6. Verify: Dashboard → Storage → `photo` → Policies. You should see
   `photo_public_read`, `photo_authed_insert`, `photo_authed_update`,
   `photo_authed_delete`.

### Via Supabase CLI (if linked)

```bash
supabase db push
```

(Only works once the project is linked locally via `supabase link --project-ref ocyoevgeawjelaxlqhmm`.)

## Why this is MVP-acceptable

`CLAUDE.md` § "Pre-existing security debts" explicitly accepts:

> Supabase `photo` bucket is **public-read**, **public-write** until RLS
> policies wired. Anyone with anon key can upload until policies enforce
> Firebase UID-claim check.

The broad policy in this file is the minimum needed to unblock the chat-image
upload flow that just hit `403 row-level security` on the `chats/` prefix.
It is strictly *no looser* than the documented stance: it still scopes by
`bucket_id = 'photo'`, so other buckets are unaffected.

## Hardening path (post-MVP)

The right end-state is:

1. Wire Firebase Auth → Supabase JWT bridge so `auth.jwt() ->> 'uid'` equals
   the Firebase UID.
2. Replace the broad policies with per-prefix policies that check the path
   segment matches the JWT UID (e.g. `name like 'portfolio/' || auth.uid() || '/%'`).
3. Drop the `anon` grant entirely. Writes become `to authenticated` only.

Until then: the broad policy is the documented compromise.
