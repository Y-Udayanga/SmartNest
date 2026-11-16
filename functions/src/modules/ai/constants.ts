/**
 * Shared limits for the AI callable. Keep the Dart contract in
 * lib/features/ai/data/contracts/ai_callable_contract.dart aligned with this file.
 */

export const GEMINI_SECRET_NAME = "GEMINI_API_KEY";

export const MAX_PROMPT_LENGTH = 800;
export const MIN_MEANINGFUL_CHARACTERS = 3;
export const MAX_OUTPUT_LENGTH = 8000;

export const ALLOWED_REQUEST_FIELDS = ["feature", "prompt", "ageBand"] as const;

export const AI_FEATURES = [
  "teacherCopilot",
  "activityGeneration",
  "storyGeneration",
  "parentCoaching",
  "adminInsights",
  "assistantChat",
] as const;

export type AiFeature = (typeof AI_FEATURES)[number];

export type AiRole = "parent" | "teacher" | "admin";

/**
 * Mirrors AIFeatureAccess. Administrators can request nursery insights. A missing or unknown claim is not treated as parent.
 */
export const FEATURES_BY_ROLE: Record<AiRole, readonly AiFeature[]> = {
  parent: ["assistantChat", "activityGeneration", "storyGeneration", "parentCoaching"],
  teacher: ["assistantChat", "teacherCopilot", "activityGeneration", "storyGeneration"],
  admin: ["assistantChat", "adminInsights"],
};

/** Closed age-band set used by the assistant screens, en dash form. */
export const AGE_BANDS = [
  "2\u20133 years",
  "3\u20134 years",
  "3\u20135 years",
  "4\u20135 years",
  "4\u20136 years",
  "5\u20136 years",
] as const;

/**
 * Ordered fallback chain. A bare third-generation flash id is not a candidate;
 * the preview id is the verified replacement. `modelUsed` must be the model
 * that actually returned text.
 */
export const REQUESTED_MODEL_ORDER = [
  "gemini-3.8-flash",
  "gemini-3.6-flash",
  "gemini-3.7-flash",
  "gemini-3.5-flash",
  "gemini-3.5-flash-lite",
  "gemini-2.5-flash-lite",
  "gemini-3-flash",
  "gemini-3.1-flash-lite",
] as const;

export const APPROVED_MODELS = [
  ...REQUESTED_MODEL_ORDER,
  "gemini-3-flash-preview", // Published Vertex ID for the requested alias.
  "gemini-2.5-flash", // Existing result compatibility.
  "gemini-3.1-flash-lite-preview",
] as const;

export type ApprovedModel = (typeof APPROVED_MODELS)[number];

/** First candidate. Later models are used only after a classified availability failure. */
export const PRIMARY_MODEL: ApprovedModel = APPROVED_MODELS[0];

export const FALLBACK_BASE_BACKOFF_MS = 200;
export const FALLBACK_MAX_BACKOFF_MS = 4_000;
export const FALLBACK_JITTER_RATIO = 0.2;
export const FALLBACK_MAX_LATENCY_MS = 20_000;
export const FALLBACK_MAX_CALLS = APPROVED_MODELS.length;
export const CIRCUIT_FAILURE_THRESHOLD = 3;
export const CIRCUIT_OPEN_MS = 60_000;

/** Per signed-in user, inside one function instance until a shared store is configured. */
export const QUOTA_MAX_REQUESTS = 8;
export const QUOTA_WINDOW_MS = 60_000;
export const QUOTA_DAILY_MAX = 40;
export const QUOTA_DAILY_CHAR_BUDGET = 80_000;
export const PROMPT_SUMMARY_LENGTH = 80;

export const HEALTH_TERMS = [
  "diagnos",
  "disorder",
  "adhd",
  "autism",
  "syndrome",
  "medication",
  "medicine",
  "therapy",
  "allergy",
  "allergies",
  "fever",
  "symptom",
  "vaccine",
  "prescription",
  "dosage",
  "hospital",
  "asthma",
  "seizure",
  "epilepsy",
  "medical",
  "illness",
] as const;

export type AiErrorCode =
  | "invalid-argument"
  | "unauthenticated"
  | "permission-denied"
  | "resource-exhausted"
  | "failed-precondition";

export type AiGenerationState = "completed" | "unavailable";
