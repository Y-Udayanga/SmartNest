import {
  AGE_BANDS,
  AI_FEATURES,
  ALLOWED_REQUEST_FIELDS,
  type AiErrorCode,
  type AiFeature,
  type AiRole,
  FEATURES_BY_ROLE,
  HEALTH_TERMS,
  MAX_PROMPT_LENGTH,
  MIN_MEANINGFUL_CHARACTERS,
} from "./constants";
import { containsSensitiveClaim } from "./parent_guidance";

export interface VerifiedAiCaller {
  /** Firebase Auth UID. Never taken from the callable body. */
  uid: string;
  /** Custom claim `role`. Unknown values stay null and are not coerced to parent. */
  role: AiRole | null;
  /** Custom claim `nurseryId`. Never taken from the callable body. */
  nurseryId: string | null;
}

export interface AcceptedAiRequest {
  feature: AiFeature;
  prompt: string;
  ageBand: string;
}

export interface AiRejection {
  ok: false;
  code: AiErrorCode;
  reason: string;
  message: string;
}

export interface AiAcceptance {
  ok: true;
  value: AcceptedAiRequest;
}

export type AiDecision = AiAcceptance | AiRejection;

const PERSONAL_PATTERNS: readonly RegExp[] = [
  /\bmy name is\b/i,
  /child(?:'s|\u2019s|s)?\s+name/i,
  /\bstudent name\b/i,
  /\bfull name\b/i,
  /\bdate of birth\b/i,
  /\bdob\b/i,
  /\b(nurseryId|studentId|guardianUid|ownerUid|authorUid)\b/,
  /gemini_api_key/i,
  /\bapi[_ ]?key\b/i,
  /[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i,
  /\b\d{3}[-.\s]?\d{3}[-.\s]?\d{4}\b/,
  /\+\d{8,15}/,
];

const ROLES: readonly AiRole[] = ["parent", "teacher", "admin"];

export function normalizeAgeBand(value: string): string {
  return value.trim().replaceAll("-", "\u2013").replaceAll("\u2014", "\u2013");
}

export function callerFromAuthToken(
  uid: string | undefined,
  token: unknown,
): VerifiedAiCaller | null {
  if (typeof uid !== "string" || uid.trim().length === 0) return null;
  const record = isRecord(token) ? token : undefined;
  const roleRaw = record?.role;
  const nurseryRaw = record?.nurseryId;
  const role = ROLES.find((item) => item === roleRaw) ?? null;
  const nurseryId =
    typeof nurseryRaw === "string" && nurseryRaw.trim().length > 0
      ? nurseryRaw.trim()
      : null;
  return { uid: uid.trim(), role, nurseryId };
}

export function validatePayload(data: unknown): AiDecision {
  if (!isRecord(data) || Array.isArray(data)) {
    return reject("invalid-argument", "invalid_payload", "The request could not be read.");
  }

  const keys = Object.keys(data);
  const unexpected = keys.filter(
    (key) => !ALLOWED_REQUEST_FIELDS.includes(key as (typeof ALLOWED_REQUEST_FIELDS)[number]),
  );
  if (unexpected.length > 0) {
    return reject(
      "invalid-argument",
      "unexpected_field",
      "The request includes a field the assistant does not accept.",
    );
  }

  const feature = data.feature;
  if (typeof feature !== "string" || !isFeature(feature)) {
    return reject(
      "invalid-argument",
      "invalid_feature",
      "The assistant feature is not recognized.",
    );
  }

  const ageBandRaw = data.ageBand;
  if (typeof ageBandRaw !== "string") {
    return reject(
      "invalid-argument",
      "invalid_age_band",
      "Choose an age band from the nursery list.",
    );
  }
  const ageBand = normalizeAgeBand(ageBandRaw);
  if (!isAgeBand(ageBand)) {
    return reject(
      "invalid-argument",
      "invalid_age_band",
      "Choose an age band from the nursery list.",
    );
  }

  const promptRaw = data.prompt;
  if (typeof promptRaw !== "string") {
    return reject("invalid-argument", "invalid_payload", "The request could not be read.");
  }
  if (promptRaw.length > MAX_PROMPT_LENGTH) {
    return reject("invalid-argument", "oversized_prompt", "The prompt is too long.");
  }
  const prompt = promptRaw.trim();
  if (prompt.length > MAX_PROMPT_LENGTH) {
    return reject("invalid-argument", "oversized_prompt", "The prompt is too long.");
  }
  const meaningful = prompt.match(/[A-Za-z0-9]/g)?.length ?? 0;
  if (meaningful < MIN_MEANINGFUL_CHARACTERS) {
    return reject(
      "invalid-argument",
      "prompt_too_short",
      "Add a few words so the assistant knows what to suggest.",
    );
  }

  const lowered = prompt.toLowerCase();
  const medical = HEALTH_TERMS.some((term) => lowered.includes(term)) || containsSensitiveClaim(prompt);
  if (feature !== "parentCoaching" && medical) {
    return reject(
      "invalid-argument",
      "health_data",
      "Health details cannot be sent to the assistant.",
    );
  }
  if (PERSONAL_PATTERNS.some((pattern) => pattern.test(prompt))) {
    return reject(
      "invalid-argument",
      "personal_data",
      "Names and contact details cannot be sent to the assistant.",
    );
  }

  return {
    ok: true,
    value: { feature, prompt, ageBand },
  };
}

/**
 * Authorizes a callable body against verified Auth claims.
 * Role, nursery, and uid in the body are unexpected fields, not credentials.
 */
export function evaluate(data: unknown, caller: VerifiedAiCaller | null): AiDecision {
  const payload = validatePayload(data);
  if (!payload.ok) return payload;
  if (caller == null || caller.uid.trim().length === 0) {
    return reject("unauthenticated", "unauthenticated", "Sign in is required.");
  }
  if (caller.nurseryId == null || caller.nurseryId.trim().length === 0) {
    return reject(
      "permission-denied",
      "missing_tenant",
      "The signed-in account is missing a nursery assignment.",
    );
  }
  const role = caller.role;
  const allowed = role == null ? [] : FEATURES_BY_ROLE[role];
  if (!allowed.includes(payload.value.feature)) {
    return reject(
      "permission-denied",
      "unauthorized_feature",
      "This assistant tool is not available for the signed-in role.",
    );
  }
  return payload;
}

function reject(code: AiErrorCode, reason: string, message: string): AiRejection {
  return { ok: false, code, reason, message };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return false;
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}

function isFeature(value: string): value is AiFeature {
  return (AI_FEATURES as readonly string[]).includes(value);
}

function isAgeBand(value: string): boolean {
  return (AGE_BANDS as readonly string[]).includes(value);
}
