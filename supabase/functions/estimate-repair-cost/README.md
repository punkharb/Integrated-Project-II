# estimate-repair-cost

Supabase Edge Function that proxies the Flutter client to Google Gemini Vision
so the API key never leaves the server.

## Contract

`POST` (JWT-authed) with JSON body:

```json
{
  "imageUrl": "https://ocyoevgeawjelaxlqhmm.supabase.co/storage/v1/object/public/photo/tmp/{uid}/{file}.jpg",
  "category": "repair",
  "title": "Cracked iPhone screen"
}
```

Returns:

```json
{ "min": 35, "max": 80, "confidence": 0.72 }
```

`imageUrl` must be on the project's own Supabase Storage host (SSRF guard).
`category` and `title` are optional context hints — they sharpen the estimate
but the function will still work without them.

## Set the Gemini key

**Local (only your machine, gitignored):**

```bash
$EDITOR supabase/functions/estimate-repair-cost/.env.local
# GEMINI_API_KEY=AIza...
```

Get a key from <https://aistudio.google.com/apikey>.

**Live (encrypted secret on the Supabase project):**

```bash
supabase secrets set GEMINI_API_KEY=AIza...
```

You can verify it with `supabase secrets list`. The CLI never prints the value
back; it only confirms the key exists.

## Run locally

This app uses Firebase Auth (not Supabase Auth), so the Supabase platform's
default JWT verifier would reject the anon-key Bearer header that
`supabase_flutter` sends. Pass `--no-verify-jwt` so the function actually
runs — our own SSRF guard + Firebase-side auth in the rest of the app are
the real defense.

```bash
supabase functions serve estimate-repair-cost \
  --env-file supabase/functions/estimate-repair-cost/.env.local \
  --no-verify-jwt
```

That starts the function at `http://127.0.0.1:54321/functions/v1/estimate-repair-cost`.

Test with `curl` (anon key as Bearer is fine because we're serving with
`--no-verify-jwt`):

```bash
curl -X POST http://127.0.0.1:54321/functions/v1/estimate-repair-cost \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiIs..."  \
  -H "Content-Type: application/json" \
  -d '{"imageUrl":"https://ocyoevgeawjelaxlqhmm.supabase.co/storage/v1/object/public/photo/tmp/UID/test.jpg","category":"repair","title":"cracked phone"}'
```

(Anon key comes from `lib/core/config/supabase_config.dart` — safe to use,
it's the same one the Flutter app ships.)

To make the running Flutter app hit your *local* function instead of the
deployed one, you'd need to override the Supabase URL at app startup. For
MVP, easier to just deploy (step below) — the deployed function is the same
code and your live app picks it up automatically.

## Deploy

```bash
supabase login                          # one-time, opens browser
supabase link --project-ref ocyoevgeawjelaxlqhmm
supabase functions deploy estimate-repair-cost --no-verify-jwt
```

The Flutter client calls this function via `Supabase.instance.client.functions
.invoke('estimate-repair-cost', body: {...})`, which auto-attaches the caller's
JWT. No client config change is needed after deploy.

## Error responses

| Status | Body | Cause |
|---|---|---|
| 400 | `{"error":"imageUrl is required"}` | Missing field. |
| 400 | `{"error":"imageUrl must be on the project Supabase host"}` | SSRF guard triggered. |
| 401 | `{"error":"missing authorization header"}` | JWT not sent. |
| 500 | `{"error":"GEMINI_API_KEY not configured"}` | Secret not set. |
| 502 | `{"error":"gemini <code>: <body>"}` | Gemini API error. |
| 502 | `{"error":"parse failed: ...","raw":"..."}` | Gemini returned non-JSON. |
