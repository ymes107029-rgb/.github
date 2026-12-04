import type { Firestore } from "firebase-admin/firestore";

/**
 * Counts AI requests per learner per day and refuses past [limit], to keep
 * the free service within budget (plan section 13). Returns how many
 * requests remain today, or -1 if the limit is already reached.
 */
export async function consumeQuota(
  db: Firestore,
  uid: string,
  day: string,
  limit: number,
): Promise<number> {
  const ref = db.collection("aiUsage").doc(`${uid}_${day}`);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const used = (snap.get("count") as number | undefined) ?? 0;
    if (used >= limit) return -1;
    tx.set(ref, { uid, day, count: used + 1 }, { merge: true });
    return limit - used - 1;
  });
}

/** "2026-12-04" in Taiwan time, where the day resets for most learners. */
export function quotaDay(now: Date = new Date()): string {
  return new Date(now.getTime() + 8 * 3600_000).toISOString().slice(0, 10);
}
