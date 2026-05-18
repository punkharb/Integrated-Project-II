// Edge Function: estimate-repair-cost
//
// Flow:
//   1. Verify caller is authenticated (Supabase auto-injects JWT verification).
//   2. Read { imageUrl, category?, title? } from body.
//   3. SSRF guard: imageUrl must live on the project's own Supabase Storage host.
//   4. Download the image, ship it to Gemini Vision with a structured prompt.
//   5. Return { min, max, confidence } JSON, clamped to a sane range.
//
// Gemini API key: server-side only via Deno.env.get('GEMINI_API_KEY').
// NEVER ship the key in the Flutter client.

import { serve } from "https://deno.land/std@0.224.0/http/server.ts";

interface EstimateRequest {
  imageUrl?: string;
  category?: string;
  title?: string;
}

interface EstimateResponse {
  min: number;
  max: number;
  confidence: number;
}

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

// Lock down the allowed image host so this function can't be tricked into
// fetching arbitrary URLs (SSRF). Defaults to the project's Supabase Storage
// host; override via ALLOWED_IMAGE_HOST when running against another project.
const ALLOWED_IMAGE_HOST =
  Deno.env.get("ALLOWED_IMAGE_HOST") ??
  "ocyoevgeawjelaxlqhmm.supabase.co";

function safeHost(url: string): boolean {
  try {
    const u = new URL(url);
    return u.hostname === ALLOWED_IMAGE_HOST && u.protocol === "https:";
  } catch {
    return false;
  }
}

async function fetchImageAsBase64(url: string): Promise<{
  data: string;
  mimeType: string;
}> {
  const resp = await fetch(url);
  if (!resp.ok) {
    throw new Error(`image fetch failed: ${resp.status}`);
  }
  const mimeType = resp.headers.get("content-type") ?? "image/jpeg";
  const buf = new Uint8Array(await resp.arrayBuffer());
  let bin = "";
  for (let i = 0; i < buf.length; i++) bin += String.fromCharCode(buf[i]);
  return { data: btoa(bin), mimeType };
}

function buildPrompt(category?: string, title?: string): string {
  const parts: string[] = [
    "You are a repair-cost / resale-value estimator for a Thai/Southeast-Asia second-hand + repair marketplace.",
    "Look at the photo and return a realistic price range in USD that a customer could expect to pay.",
  ];
  if (category) parts.push(`Listing category: ${category}.`);
  if (title) parts.push(`Listing title: "${title}".`);
  parts.push(
    'Respond with ONLY a JSON object on a single line: {"min": <number>, "max": <number>, "confidence": <0..1>}.',
    "No prose, no markdown, no backticks. min <= max. confidence between 0 and 1."
  );
  return parts.join(" ");
}

function clampEstimate(raw: Partial<EstimateResponse>): EstimateResponse {
  let min = Number(raw.min ?? 0);
  let max = Number(raw.max ?? 0);
  let conf = Number(raw.confidence ?? 0);
  if (!Number.isFinite(min) || min < 0) min = 0;
  if (!Number.isFinite(max) || max < 0) max = 0;
  if (min > max) [min, max] = [max, min];
  if (!Number.isFinite(conf)) conf = 0;
  if (conf < 0) conf = 0;
  if (conf > 1) conf = 1;
  return { min, max, confidence: conf };
}

function extractJson(text: string): Partial<EstimateResponse> {
  // Gemini sometimes wraps the JSON in ```json fences or stray prose.
  // Pluck the first {...} block, then parse.
  const match = text.match(/\{[\s\S]*\}/);
  if (!match) throw new Error(`Gemini returned no JSON object: ${text}`);
  return JSON.parse(match[0]);
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json(405, { error: "method not allowed" });
  }

  // Supabase verifies the JWT before this handler runs by default, but we
  // double-check the header is present to give a clearer 401 if the
  // function is ever deployed with --no-verify-jwt by accident.
  if (!req.headers.get("authorization")) {
    return json(401, { error: "missing authorization header" });
  }

  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) {
    return json(500, { error: "GEMINI_API_KEY not configured" });
  }

  let body: EstimateRequest;
  try {
    body = await req.json();
  } catch {
    return json(400, { error: "invalid json body" });
  }
  const imageUrl = body.imageUrl;
  if (!imageUrl || typeof imageUrl !== "string") {
    return json(400, { error: "imageUrl is required" });
  }
  if (!safeHost(imageUrl)) {
    return json(400, { error: "imageUrl must be on the project Supabase host" });
  }

  let image: { data: string; mimeType: string };
  try {
    image = await fetchImageAsBase64(imageUrl);
  } catch (e) {
    return json(400, { error: `image fetch failed: ${(e as Error).message}` });
  }

  const prompt = buildPrompt(body.category, body.title);
  const geminiUrl =
    `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`;
  const geminiResp = await fetch(geminiUrl, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [
        {
          parts: [
            { text: prompt },
            { inline_data: { mime_type: image.mimeType, data: image.data } },
          ],
        },
      ],
      generationConfig: {
        responseMimeType: "application/json",
        temperature: 0.2,
      },
    }),
  });

  if (!geminiResp.ok) {
    const text = await geminiResp.text();
    return json(502, { error: `gemini ${geminiResp.status}: ${text}` });
  }

  const geminiJson = await geminiResp.json();
  const text: string | undefined =
    geminiJson?.candidates?.[0]?.content?.parts?.[0]?.text;
  if (!text) {
    return json(502, { error: "gemini returned no text" });
  }

  try {
    const parsed = extractJson(text);
    return json(200, clampEstimate(parsed));
  } catch (e) {
    return json(502, {
      error: `parse failed: ${(e as Error).message}`,
      raw: text,
    });
  }
});
