import {initializeApp} from "firebase-admin/app";
import {getFirestore, FieldValue} from "firebase-admin/firestore";
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
import {logger} from "firebase-functions";

initializeApp();
const db = getFirestore();

// CO2 saved estimate (kg) by repair category — placeholder table.
const co2ByCategory: Record<string, number> = {
  electronics: 70,
  appliances: 120,
  furniture: 30,
  clothing: 5,
  other: 10,
};

/**
 * HTTPS callable — AI cost estimator proxy.
 * Stub returns 501 until Gemini key is configured via:
 *   firebase functions:config:set gemini.key="..."
 */
export const estimateRepairCost = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "must be signed in");
  }
  const {imageUrl, category} = request.data as {imageUrl?: string; category?: string};
  if (!imageUrl || !category) {
    throw new HttpsError("invalid-argument", "imageUrl + category required");
  }
  logger.info("estimateRepairCost stub", {uid: request.auth.uid, category});
  throw new HttpsError(
    "unimplemented",
    "Gemini integration deferred — set GEMINI_API_KEY in functions config and replace this stub.",
  );
});

/**
 * Firestore trigger — when a job flips to status=='done', bump eco counters
 * on both customer and mechanic user docs.
 */
export const onJobComplete = onDocumentWritten("jobs/{jobId}", async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  if (!after) return;
  if (before?.status === "done" || after.status !== "done") return;

  const category = (after.category as string | undefined) ?? "other";
  const co2 = co2ByCategory[category] ?? co2ByCategory.other;

  const customerUid = after.customerUid as string | undefined;
  const mechanicUid = after.mechanicUid as string | undefined;
  if (!customerUid || !mechanicUid) return;

  const batch = db.batch();
  batch.update(db.doc(`users/${customerUid}`), {
    itemsSavedCount: FieldValue.increment(1),
    co2SavedKg: FieldValue.increment(co2),
  });
  batch.update(db.doc(`users/${mechanicUid}`), {
    itemsSavedCount: FieldValue.increment(1),
    co2SavedKg: FieldValue.increment(co2),
  });
  batch.update(db.doc(`jobs/${event.params.jobId}`), {
    co2SavedKg: co2,
    completedAt: FieldValue.serverTimestamp(),
  });
  await batch.commit();
  logger.info("onJobComplete updated eco counters", {jobId: event.params.jobId, co2});
});
