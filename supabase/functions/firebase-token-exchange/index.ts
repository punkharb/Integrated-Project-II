// Edge Function: firebase-token-exchange
//
// Exchanges a Firebase ID token for a Supabase-compatible JWT so that
// Supabase Storage RLS can identify the caller via auth.uid().
//
// Flow:
//   1. POST { idToken: "<Firebase ID token>" } (anon-key auth is fine)
//   2. Verify the Firebase token against Google's JWKS
//   3. Sign a new HS256 JWT with SUPABASE_JWT_SECRET
//   4. Return { access_token, expires_in }
//
// Required secrets (set via `supabase secrets set`):
//   SUPABASE_JWT_SECRET  — from Supabase Project Settings → API → JWT Secret
//   FIREBASE_PROJECT_ID  — defaults to the project ID hard-coded below

import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import {
  createRemoteJWKSet,
  jwtVerify,
  SignJWT,
} from "https://esm.sh/jose@5.9.6";

const FIREBASE_PROJECT_ID =
  Deno.env.get("FIREBASE_PROJECT_ID") ?? "integrated-project-ii-group-iv";
const SUPABASE_JWT_SECRET = Deno.env.get("SUPABASE_JWT_SECRET");

const FIREBASE_JWKS = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") return json(405, { error: "method not allowed" });

  if (!SUPABASE_JWT_SECRET) {
    return json(500, { error: "SUPABASE_JWT_SECRET not configured" });
  }

  let idToken: string;
  try {
    const body = await req.json();
    idToken = body.idToken;
    if (!idToken || typeof idToken !== "string") throw new Error("missing idToken");
  } catch (e) {
    return json(400, { error: `bad request: ${(e as Error).message}` });
  }

  // Verify the Firebase ID token against Google's JWKS.
  let uid: string;
  let email: string;
  try {
    const { payload } = await jwtVerify(idToken, FIREBASE_JWKS, {
      issuer: `https://securetoken.google.com/${FIREBASE_PROJECT_ID}`,
      audience: FIREBASE_PROJECT_ID,
    });
    uid = payload.sub!;
    email = (payload["email"] as string | undefined) ?? "";
  } catch (e) {
    return json(401, {
      error: `invalid Firebase token: ${(e as Error).message}`,
    });
  }

  // Issue a Supabase-compatible JWT:
  //   sub=Firebase UID  → auth.uid() returns the Firebase UID in RLS
  //   role=authenticated → satisfies `to authenticated` storage policies
  const secret = new TextEncoder().encode(SUPABASE_JWT_SECRET);
  const accessToken = await new SignJWT({ sub: uid, email, role: "authenticated" })
    .setProtectedHeader({ alg: "HS256" })
    .setIssuedAt()
    .setExpirationTime("1h")
    .setIssuer("supabase")
    .setAudience("authenticated")
    .sign(secret);

  return json(200, { access_token: accessToken, expires_in: 3600 });
});
