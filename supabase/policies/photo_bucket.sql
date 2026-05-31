-- photo bucket RLS policies
-- Applied to: storage.objects on the `photo` bucket
-- Deployment: paste into Supabase SQL editor, or via supabase db push.
--
-- Enforcement model (after firebase-token-exchange is deployed):
--   Reads   → public (bucket is public-read by design)
--   Writes  → `authenticated` role only — the Firebase UID is the Supabase
--             auth.uid() after the Flutter client exchanges its Firebase ID
--             token via the firebase-token-exchange Edge Function.
--   UID check on upload path:
--     portfolio/{uid}/ and tmp/{uid}/ → split_part must equal auth.uid()
--     posts/ and chats/              → any authenticated user is allowed
--             (postId / chatId encodes no UID; ownership is enforced by
--              Firestore rules on the related post / chat document)

-- Read: public
drop policy if exists "photo_public_read"    on storage.objects;
create policy "photo_public_read"
on storage.objects for select
using (bucket_id = 'photo');

-- Insert: authenticated + known path prefixes + UID check on portfolio/tmp
drop policy if exists "photo_insert"         on storage.objects;
drop policy if exists "photo_authed_insert"  on storage.objects;
drop policy if exists "photo_prefix_insert"  on storage.objects;
create policy "photo_insert"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'photo' and (
    name like 'posts/%/%'
    or (name like 'portfolio/%/%'
        and split_part(name, '/', 2) = (select auth.uid()))
    or (name like 'tmp/%/%'
        and split_part(name, '/', 2) = (select auth.uid()))
    or name like 'chats/%/%'
  )
);

-- Update: authenticated + same restrictions (satisfies upsert=true uploads)
drop policy if exists "photo_update"         on storage.objects;
drop policy if exists "photo_authed_update"  on storage.objects;
drop policy if exists "photo_prefix_update"  on storage.objects;
create policy "photo_update"
on storage.objects for update
to authenticated
using (
  bucket_id = 'photo' and (
    name like 'posts/%/%'
    or (name like 'portfolio/%/%'
        and split_part(name, '/', 2) = (select auth.uid()))
    or (name like 'tmp/%/%'
        and split_part(name, '/', 2) = (select auth.uid()))
    or name like 'chats/%/%'
  )
)
with check (bucket_id = 'photo');

-- Delete: authenticated users may only delete their own portfolio and tmp files
drop policy if exists "photo_delete"         on storage.objects;
drop policy if exists "photo_authed_delete"  on storage.objects;
drop policy if exists "photo_prefix_delete"  on storage.objects;
create policy "photo_delete"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'photo' and (
    (name like 'portfolio/%/%'
     and split_part(name, '/', 2) = (select auth.uid()))
    or (name like 'tmp/%/%'
        and split_part(name, '/', 2) = (select auth.uid()))
  )
);
