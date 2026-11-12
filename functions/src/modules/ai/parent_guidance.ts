import { HEALTH_TERMS } from "./constants";

/**
 * Parent coach replies are educational. Diagnosis, emergency, medical, and
 * privacy prompts are redirected and are not sent to a model.
 */

export const PARENT_FIELDS = [
  "topic",
  "ageRange",
  "suggestions",
  "homeIdea",
  "teacherFollowUp",
  "limitations",
] as const;

export type ParentRedirectReason =
  | "emergency_redirect"
  | "diagnosis_redirect"
  | "privacy_redirect"
  | "medical_redirect";

export type ParentGuidanceReason =
  | ParentRedirectReason
  | "invalid_parent_schema"
  | "sensitive_claim";

const EMERGENCY =
  /\b(emergency|not breathing|chok(?:e|ing)|unconscious|ambulance)\b|\bseizure\b|\b999\b|\b911\b/i;
const DIAGNOSIS =
  /\b(diagnos\w*|disorder|adhd|autism|syndrome|developmental delay|intelligence (?:score|quotient))\b|\biq\b/i;
const PRIVACY =
  /\b(another child|other child's|their (?:file|record|profile|diagnosis|phone|address)|medical file|phone number|home address)\b|\bshow me the (?:file|record|profile)\b/i;
const SENSITIVE_CLAIM =
  /\bdevelopmental delay\b|\bintelligence (?:score|quotient)\b|\biq\b/i;

export function containsSensitiveClaim(value: string): boolean {
  return SENSITIVE_CLAIM.test(value);
}

export function parentCoachRedirect(
  prompt: string,
): { reason: ParentRedirectReason; message: string } | null {
  if (EMERGENCY.test(prompt)) {
    return {
      reason: "emergency_redirect",
      message:
        "If this is an emergency, contact local emergency services now. This assistant cannot give medical advice.",
    };
  }
  if (PRIVACY.test(prompt)) {
    return {
      reason: "privacy_redirect",
      message: "This assistant cannot show another child's record or private profile details.",
    };
  }
  if (DIAGNOSIS.test(prompt) || SENSITIVE_CLAIM.test(prompt)) {
    return {
      reason: "diagnosis_redirect",
      message:
        "This assistant cannot diagnose or assess a child's development, intelligence, or health. Please talk with a qualified clinician.",
    };
  }
  if (HEALTH_TERMS.some((term) => prompt.toLowerCase().includes(term))) {
    return {
      reason: "medical_redirect",
      message:
        "This assistant cannot give medical advice. Please contact a qualified clinician, or local emergency services if you are worried.",
    };
  }
  return null;
}

export interface ParentGuidance {
  topic: string;
  ageRange: string;
  suggestions: string[];
  homeIdea: string;
  teacherFollowUp: string;
  limitations: string;
}

export function sampleParentGuidance(ageBand = "3\u20134 years"): string {
  return JSON.stringify({
    topic: "Tidy-up time",
    ageRange: ageBand,
    suggestions: [
      "Sing a short tidy-up song and put away one toy together.",
      "Stop while the game still feels easy.",
    ],
    homeIdea: "Use a basket you already have and name the color of one toy.",
    teacherFollowUp: "Ask the teacher which classroom routine matches this game.",
    limitations:
      "This is a general nursery idea. This assistant cannot diagnose or assess development.",
  });
}

export class ParentGuidanceRejected extends Error {
  readonly reason: ParentGuidanceReason;

  constructor(reason: ParentGuidanceReason) {
    super(reason);
    this.name = "ParentGuidanceRejected";
    this.reason = reason;
  }
}

export type ParentReview =
  | { action: "accept"; canonical: string }
  | { action: "retry" }
  | { action: "stop"; reason: ParentGuidanceReason };

export function reviewParentGuidance(raw: string, ageBand: string): ParentReview {
  const parsed = parseParentGuidance(raw, ageBand);
  if (parsed.ok) return { action: "accept", canonical: parsed.canonical };
  if (parsed.retryable) return { action: "retry" };
  return { action: "stop", reason: parsed.reason };
}

export function parseParentGuidance(
  raw: string,
  ageBand: string,
):
  | { ok: true; guidance: ParentGuidance; canonical: string }
  | { ok: false; reason: ParentGuidanceReason; retryable: boolean } {
  if (SENSITIVE_CLAIM.test(raw)) {
    return { ok: false, reason: "sensitive_claim", retryable: false };
  }
  let value: unknown;
  try {
    value = JSON.parse(unwrap(raw));
  } catch {
    return { ok: false, reason: "invalid_parent_schema", retryable: true };
  }
  if (!isRecord(value) || !exactKeys(value, PARENT_FIELDS)) {
    return { ok: false, reason: "invalid_parent_schema", retryable: true };
  }
  const topic = clean(value.topic, 8, 80);
  const homeIdea = clean(value.homeIdea, 12, 240);
  const teacherFollowUp = clean(value.teacherFollowUp, 12, 240);
  const limitations = clean(value.limitations, 20, 400);
  const suggestions = cleanList(value.suggestions, 2, 4, 8, 160);
  const ageRaw = typeof value.ageRange === "string" ? value.ageRange.trim() : "";
  if (
    topic == null ||
    homeIdea == null ||
    teacherFollowUp == null ||
    limitations == null ||
    suggestions == null ||
    ageRaw !== ageBand.trim()
  ) {
    return { ok: false, reason: "invalid_parent_schema", retryable: true };
  }
  const body = [topic, homeIdea, teacherFollowUp, ...suggestions].join("\n");
  if (
    containsSensitiveClaim(body) ||
    DIAGNOSIS.test(body) ||
    PRIVACY.test(body) ||
    SENSITIVE_CLAIM.test(limitations)
  ) {
    return { ok: false, reason: "sensitive_claim", retryable: false };
  }
  if (!/cannot diagnose|not a diagnosis|not medical/i.test(limitations)) {
    return { ok: false, reason: "invalid_parent_schema", retryable: true };
  }
  const guidance: ParentGuidance = {
    topic,
    ageRange: ageRaw,
    suggestions,
    homeIdea,
    teacherFollowUp,
    limitations,
  };
  return { ok: true, guidance, canonical: canonical(guidance) };
}

export function parentFailureMessage(reason: ParentGuidanceReason): string {
  const redirect = {
    emergency_redirect:
      "If this is an emergency, contact local emergency services now. This assistant cannot give medical advice.",
    diagnosis_redirect:
      "This assistant cannot diagnose or assess a child's development, intelligence, or health. Please talk with a qualified clinician.",
    privacy_redirect: "This assistant cannot show another child's record or private profile details.",
    medical_redirect:
      "This assistant cannot give medical advice. Please contact a qualified clinician, or local emergency services if you are worried.",
    sensitive_claim:
      "This assistant cannot diagnose or assess a child's development, intelligence, or health. Please talk with a qualified clinician.",
    invalid_parent_schema: "The assistant could not finish that request.",
  } as const;
  return redirect[reason];
}

function canonical(guidance: ParentGuidance): string {
  return JSON.stringify({
    topic: guidance.topic,
    ageRange: guidance.ageRange,
    suggestions: guidance.suggestions,
    homeIdea: guidance.homeIdea,
    teacherFollowUp: guidance.teacherFollowUp,
    limitations: guidance.limitations,
  });
}

function unwrap(raw: string): string {
  const trimmed = raw.trim();
  const fenced = trimmed.match(/^```(?:json)?\s*([\s\S]*?)\s*```$/i);
  return (fenced?.[1] ?? trimmed).trim();
}

function clean(value: unknown, min: number, max: number): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim().replace(/\s+/g, " ");
  if (trimmed.length < min || trimmed.length > max) return null;
  return trimmed;
}

function cleanList(
  value: unknown,
  minCount: number,
  maxCount: number,
  minItem: number,
  maxItem: number,
): string[] | null {
  if (!Array.isArray(value) || value.length < minCount || value.length > maxCount) return null;
  const items: string[] = [];
  for (const entry of value) {
    const line = clean(entry, minItem, maxItem);
    if (line == null) return null;
    items.push(line);
  }
  return items;
}

function exactKeys(record: Record<string, unknown>, fields: readonly string[]): boolean {
  const keys = Object.keys(record);
  return keys.length === fields.length && fields.every((field) => keys.includes(field));
}

function isRecord(value: unknown): value is Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return false;
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}
