import assert from "node:assert/strict";
import { test } from "node:test";

import type Anthropic from "@anthropic-ai/sdk";

import { tutorSystemPrompt } from "./prompts.js";
import { quotaDay } from "./quota.js";
import { askTutor, gradeAnswer, toMessages } from "./tutor.js";
import { GradeRequest, TutorRequest } from "./validation.js";

const config = { model: "claude-opus-5-5", effort: "medium" as const };

function fakeClient(reply: Record<string, unknown>) {
  const calls: Record<string, unknown>[] = [];
  const client = {
    beta: { messages: { create: async (p: Record<string, unknown>) => (calls.push(p), reply) } },
    messages: { parse: async (p: Record<string, unknown>) => (calls.push(p), reply) },
  } as unknown as Anthropic;
  return { client, calls };
}

const baseReq = {
  stage: "elementary",
  locale: "zh-Hant",
  turns: [{ role: "user", text: "1/2 + 1/3 等於多少？" }],
};

test("validation accepts a normal request and rejects bad ones", () => {
  assert.equal(TutorRequest.safeParse(baseReq).success, true);
  assert.equal(TutorRequest.safeParse({ ...baseReq, stage: "toddler" }).success, false);
  assert.equal(TutorRequest.safeParse({ ...baseReq, turns: [] }).success, false);
  assert.equal(
    TutorRequest.safeParse({ ...baseReq, turns: [{ role: "assistant", text: "hi" }] }).success,
    false,
    "last turn must be the learner's",
  );
  assert.equal(
    TutorRequest.safeParse({ ...baseReq, turns: [{ role: "user", text: "x".repeat(4001) }] }).success,
    false,
  );
  assert.equal(
    TutorRequest.safeParse({ ...baseReq, image: { mediaType: "image/bmp", base64: "AA" } }).success,
    false,
  );
});

test("the image is attached to the last learner turn only", () => {
  const req = TutorRequest.parse({
    ...baseReq,
    turns: [
      { role: "user", text: "first" },
      { role: "assistant", text: "ok" },
      { role: "user", text: "see photo" },
    ],
    image: { mediaType: "image/png", base64: "AAAA" },
  });
  const m = toMessages(req);
  assert.equal(m[0].content, "first");
  assert.ok(Array.isArray(m[2].content));
  assert.equal((m[2].content as { type: string }[])[0].type, "image");
});

test("askTutor sends a cached, age-aware system prompt with fallbacks", async () => {
  const { client, calls } = fakeClient({
    stop_reason: "end_turn",
    content: [{ type: "thinking", thinking: "" }, { type: "text", text: "先通分：3/6 + 2/6 = 5/6" }],
  });
  const r = await askTutor(client, config, TutorRequest.parse(baseReq));
  assert.deepEqual(r, { kind: "reply", text: "先通分：3/6 + 2/6 = 5/6" });
  const p = calls[0] as Record<string, any>;
  assert.equal(p.model, "claude-opus-5-5");
  assert.equal(p.fallbacks, "default");
  assert.deepEqual(p.betas, ["server-side-fallback-2026-07-01"]);
  assert.equal(p.output_config.effort, "medium");
  assert.equal(p.system[0].cache_control.type, "ephemeral");
  assert.match(p.system[0].text, /elementary-school child/);
  assert.match(p.system[0].text, /Traditional Chinese/);
  assert.equal(p.thinking, undefined, "Opus 5.5 rejects disabled thinking; leave it unset");
});

test("a refusal becomes a gentle decline", async () => {
  const { client } = fakeClient({ stop_reason: "refusal", content: [] });
  assert.deepEqual(await askTutor(client, config, TutorRequest.parse(baseReq)), { kind: "declined" });
});

test("gradeAnswer returns the parsed verdict, or null on refusal", async () => {
  const req = GradeRequest.parse({
    stage: "elementary",
    locale: "zh-Hant",
    question: "為什麼異分母不能直接相加？",
    reference: "每一份大小不同，要先通分。",
    answer: "因為每份不一樣大",
  });
  const ok = fakeClient({ stop_reason: "end_turn", parsed_output: { correct: true, feedback: "對！" } });
  assert.deepEqual(await gradeAnswer(ok.client, config, req), { correct: true, feedback: "對！" });
  const no = fakeClient({ stop_reason: "refusal", parsed_output: null });
  assert.equal(await gradeAnswer(no.client, config, req), null);
});

test("system prompt forbids asking for personal data in every stage", () => {
  for (const stage of ["elementary", "junior", "senior", "adult"] as const) {
    assert.match(tutorSystemPrompt(stage, "en"), /Never ask for passwords/);
  }
});

test("quota day rolls over at midnight Taiwan time", () => {
  assert.equal(quotaDay(new Date("2026-12-04T15:59:00Z")), "2026-12-04");
  assert.equal(quotaDay(new Date("2026-12-04T16:00:00Z")), "2026-12-05");
});
