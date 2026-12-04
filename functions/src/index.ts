import Anthropic from "@anthropic-ai/sdk";
import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { defineInt, defineSecret, defineString } from "firebase-functions/params";
import { HttpsError, onCall, type CallableRequest } from "firebase-functions/v2/https";
import { logger } from "firebase-functions/v2";

import { consumeQuota, quotaDay } from "./quota.js";
import { askTutor, gradeAnswer, type TutorConfig } from "./tutor.js";
import { GradeRequest, TutorRequest } from "./validation.js";

initializeApp();

// The API key lives only in Secret Manager, never in the app.
const anthropicKey = defineSecret("ANTHROPIC_API_KEY");
const tutorModel = defineString("TUTOR_MODEL", { default: "claude-opus-5-5" });
const tutorEffort = defineString("TUTOR_EFFORT", { default: "medium" });
const dailyLimit = defineInt("AI_DAILY_LIMIT", { default: 30 });

const callOptions = {
  secrets: [anthropicKey],
  // Only the genuine app may call (plan section 12.2).
  enforceAppCheck: true,
  region: "asia-east1",
  timeoutSeconds: 120,
  maxInstances: 20,
};

function config(): TutorConfig {
  const effort = tutorEffort.value();
  return {
    model: tutorModel.value(),
    effort: effort === "low" || effort === "high" ? effort : "medium",
  };
}

/** Signed-in check, then one unit of the learner's daily AI quota. */
async function admit(req: CallableRequest): Promise<{ uid: string; remaining: number }> {
  const uid = req.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in to use the AI tutor.");
  const remaining = await consumeQuota(getFirestore(), uid, quotaDay(), dailyLimit.value());
  if (remaining < 0) {
    throw new HttpsError("resource-exhausted", "Daily AI limit reached. It resets tomorrow.");
  }
  return { uid, remaining };
}

function parse<T>(schema: { safeParse(v: unknown): { success: true; data: T } | { success: false } }, data: unknown): T {
  const r = schema.safeParse(data);
  if (!r.success) throw new HttpsError("invalid-argument", "Invalid request.");
  return r.data;
}

function client(): Anthropic {
  return new Anthropic({ apiKey: anthropicKey.value() });
}

function toHttpsError(e: unknown): HttpsError {
  if (e instanceof HttpsError) return e;
  if (e instanceof Anthropic.RateLimitError) {
    return new HttpsError("unavailable", "The AI tutor is busy. Please try again shortly.");
  }
  if (e instanceof Anthropic.APIError) {
    logger.error("Claude API error", { status: e.status, message: e.message });
    return new HttpsError("internal", "The AI tutor is unavailable right now.");
  }
  logger.error("Unexpected error", e);
  return new HttpsError("internal", "Something went wrong.");
}

export const tutorChat = onCall(callOptions, async (req) => {
  const input = parse(TutorRequest, req.data);
  const { uid, remaining } = await admit(req);
  try {
    const result = await askTutor(client(), config(), input);
    // Log sizes only: chat content stays out of logs for privacy.
    logger.info("tutorChat", { uid, turns: input.turns.length, image: !!input.image, kind: result.kind });
    return { ...result, remaining };
  } catch (e) {
    throw toHttpsError(e);
  }
});

export const gradeShortAnswer = onCall(callOptions, async (req) => {
  const input = parse(GradeRequest, req.data);
  const { remaining } = await admit(req);
  try {
    const grade = await gradeAnswer(client(), config(), input);
    return { grade, remaining };
  } catch (e) {
    throw toHttpsError(e);
  }
});
