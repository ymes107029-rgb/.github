import { z } from "zod";

/** Learner stages; the tutor adapts its language to these. */
export const Stage = z.enum(["elementary", "junior", "senior", "adult"]);
export type Stage = z.infer<typeof Stage>;

/** UI languages the app supports (plan section 10). */
export const Locale = z.enum(["zh-Hant", "zh-Hans", "en", "ja", "ko"]);
export type Locale = z.infer<typeof Locale>;

export const MAX_TURNS = 20;
export const MAX_TEXT = 4000;
/** About 5 MB of image once decoded. */
export const MAX_IMAGE_BASE64 = 7_000_000;

const Turn = z.object({
  role: z.enum(["user", "assistant"]),
  text: z.string().min(1).max(MAX_TEXT),
});

export const TutorRequest = z
  .object({
    stage: Stage,
    locale: Locale,
    turns: z.array(Turn).min(1).max(MAX_TURNS),
    image: z
      .object({
        mediaType: z.enum(["image/jpeg", "image/png", "image/webp", "image/gif"]),
        base64: z.string().min(1).max(MAX_IMAGE_BASE64),
      })
      .optional(),
  })
  .refine((r) => r.turns.at(-1)?.role === "user", {
    message: "The last turn must come from the learner.",
  });
export type TutorRequest = z.infer<typeof TutorRequest>;

export const GradeRequest = z.object({
  stage: Stage,
  locale: Locale,
  question: z.string().min(1).max(MAX_TEXT),
  reference: z.string().min(1).max(MAX_TEXT),
  answer: z.string().min(1).max(MAX_TEXT),
});
export type GradeRequest = z.infer<typeof GradeRequest>;
