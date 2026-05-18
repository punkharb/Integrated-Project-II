-- Run in Supabase SQL editor.
-- Allows any authenticated user to read/write under the `photo` bucket.
-- MVP demo only — tighten per CLAUDE.md "Supabase RLS + bucket policies"
-- once Firebase UID-claim verification is wired.

-- Read
drop policy if exists "photo_public_read" on storage.objects;
create policy "photo_public_read"
on storage.objects for select
using (bucket_id = 'photo');

-- Authenticated writes
drop policy if exists "photo_authed_insert" on storage.objects;
create policy "photo_authed_insert"
on storage.objects for insert
to authenticated, anon
with check (bucket_id = 'photo');

drop policy if exists "photo_authed_update" on storage.objects;
create policy "photo_authed_update"
on storage.objects for update
to authenticated, anon
using (bucket_id = 'photo')
with check (bucket_id = 'photo');

drop policy if exists "photo_authed_delete" on storage.objects;
create policy "photo_authed_delete"
on storage.objects for delete
to authenticated, anon
using (bucket_id = 'photo');

-- =============================================================================
-- OPTIONAL: more conservative per-path alternative
-- =============================================================================
-- The block below is a tighter alternative that scopes writes to the known
-- path prefixes used by the app (posts/, portfolio/, tmp/, chats/). It still
-- grants the `anon` role because the Flutter client authenticates with
-- Firebase Auth, not Supabase Auth, and therefore talks to Supabase using
-- the anon key. Once Firebase-UID-claim verification is wired into a custom
-- JWT, swap `anon` for `authenticated` and add a `(auth.jwt() ->> 'uid')`
-- check on the path segment.
--
-- To use this instead of the broad MVP policy above:
--   1. Remove (or comment out) the four broad policies above.
--   2. Uncomment the per-path block below.
--   3. Re-run the file.
--
-- -- Read stays public (public bucket).
-- drop policy if exists "photo_public_read" on storage.objects;
-- create policy "photo_public_read"
-- on storage.objects for select
-- using (bucket_id = 'photo');
--
-- -- Writes restricted to known prefixes.
-- drop policy if exists "photo_prefix_insert" on storage.objects;
-- create policy "photo_prefix_insert"
-- on storage.objects for insert
-- to authenticated, anon
-- with check (
--   bucket_id = 'photo'
--   and (
--     name like 'posts/%'
--     or name like 'portfolio/%'
--     or name like 'tmp/%'
--     or name like 'chats/%'
--   )
-- );
--
-- drop policy if exists "photo_prefix_update" on storage.objects;
-- create policy "photo_prefix_update"
-- on storage.objects for update
-- to authenticated, anon
-- using (
--   bucket_id = 'photo'
--   and (
--     name like 'posts/%'
--     or name like 'portfolio/%'
--     or name like 'tmp/%'
--     or name like 'chats/%'
--   )
-- )
-- with check (
--   bucket_id = 'photo'
--   and (
--     name like 'posts/%'
--     or name like 'portfolio/%'
--     or name like 'tmp/%'
--     or name like 'chats/%'
--   )
-- );
--
-- drop policy if exists "photo_prefix_delete" on storage.objects;
-- create policy "photo_prefix_delete"
-- on storage.objects for delete
-- to authenticated, anon
-- using (
--   bucket_id = 'photo'
--   and (
--     name like 'posts/%'
--     or name like 'portfolio/%'
--     or name like 'tmp/%'
--     or name like 'chats/%'
--   )
-- );
