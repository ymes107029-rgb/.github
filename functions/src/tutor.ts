import Anthropic from "@anthropic-ai/sdk";
import { zodOutputFormat } from "@anthropic-ai/sdk/helpers/zod";
import { z } from "zod";

import { graderSystemPrompt, tutorSystemPrompt } from "./prompts.js";
import type { GradeRequest, TutorRequest } from "./validation.js";

export interface TutorConfig {
  model: string;
  /** Thinking depth; "medium" is a good balance for tutoring chat. */
  effort: "low" | "medium" | "high";
}

export type TutorResult =
  | { kind: "reply"; text: string }
  | { kind: "declined" };

/** Builds Claude messages from the app's turns; the image joins the last one. */
export function toMessages(req: TutorRequest): Anthropic.Beta.BetaMessageParam[] {
  return req.turns.map((t, i) => {
    const isLast = i === req.turns.length - 1;
    if (isLast && req.image) {
      return {
        role: t.role,
        content: [
          {
            type: "image",
            source: {
              type: "base64",
              media_type: req.image.mediaType,
              data: req.image.base64,
            },
          },
          { type: "text", text: t.text },
        ],
      };
    }
    return { role: t.role, content: t.text };
  });
}

export async function askTutor(
  client: Anthropic,
  config: TutorConfig,
  req: TutorRequest,
): Promise<TutorResult> {
  const response = await client.beta.messages.create({
    model: config.model,
    max_tokens: 16000,
    // On a safety decline, let the API retry on Anthropic's recommended
    // fallback model instead of failing the learner's question.
    betas: ["server-side-fallback-2026-07-01"],
    fallbacks: "default",
    output_config: { effort: config.effort },
    system: [
      {
        type: "text",
        text: tutorSystemPrompt(req.stage, req.locale),
        cache_control: { type: "ephemeral" },
      },
    ],
    messages: toMessages(req),
  });
  if (response.stop_reason === "refusal") return { kind: "declined" };
  const text = response.content
    .flatMap((b) => (b.type === "text" ? [b.text] : []))
    .join("\n")
    .trim();
  return text ? { kind: "reply", text } : { kind: "declined" };
}

export const Grade = z.object({
  correct: z.boolean(),
  feedback: z.string(),
});
export type Grade = z.infer<typeof Grade>;

/** Returns null when the model declines or gives no usable verdict. */
export async function gradeAnswer(
  client: Anthropic,
  config: TutorConfig,
  req: GradeRequest,
): Promise<Grade | null> {
  const response = await client.messages.parse({
    model: config.model,
    max_tokens: 4000,
    output_config: { effort: "low", format: zodOutputFormat(Grade) },
    system: graderSystemPrompt(req.stage, req.locale),
    messages: [
      {
        role: "user",
        content: [
          `Question:\n${req.question}`,
          `Reference answer:\n${req.reference}`,
          `Learner's answer:\n${req.answer}`,
        ].join("\n\n"),
      },
    ],
  });
  if (response.stop_reason === "refusal") return null;
  return response.parsed_output ?? null;
}
