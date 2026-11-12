import { AGE_BANDS } from "./constants";
import { normalizeAgeBand } from "./contract";

/**
 * Closed lesson object for teacher copilot.
 * The age band is the request parameter. Child names and private records are rejected.
 */

export const LESSON_FIELDS = [
  "title",
  "ageRange",
  "durationMinutes",
  "objectives",
  "materials",
  "steps",
  "adaptation",
  "safety",
] as const;

export type LessonReason =
  | "invalid_lesson_schema"
  | "age_inappropriate"
  | "material_limit"
  | "personal_data";

export class LessonPlanRejected extends Error {
  readonly reason: LessonReason;

  constructor(reason: LessonReason) {
    super(reason);
    this.name = "LessonPlanRejected";
    this.reason = reason;
  }
}

export interface TeacherLesson {
  title: string;
  ageRange: string;
  durationMinutes: number;
  objectives: string[];
  materials: string[];
  steps: string[];
  adaptation: string;
  safety: string;
}

interface AgeLimit {
  maxMinutes: number;
  maxMaterials: number;
  maxSteps: number;
}

const MIN_MINUTES = 5;
const MIN_STEPS = 2;
const MAX_OBJECTIVES = 4;

const LIMITS: Record<string, AgeLimit> = {
  "2\u20133 years": { maxMinutes: 15, maxMaterials: 4, maxSteps: 4 },
  "3\u20134 years": { maxMinutes: 20, maxMaterials: 5, maxSteps: 5 },
  "3\u20135 years": { maxMinutes: 20, maxMaterials: 6, maxSteps: 6 },
  "4\u20135 years": { maxMinutes: 25, maxMaterials: 6, maxSteps: 6 },
  "4\u20136 years": { maxMinutes: 30, maxMaterials: 8, maxSteps: 8 },
  "5\u20136 years": { maxMinutes: 40, maxMaterials: 8, maxSteps: 8 },
};

const BANNED_MATERIAL = [
  /\bbeads?\b/i,
  /\bmarbles?\b/i,
  /\bmagnets?\b/i,
  /\bballoons?\b/i,
  /\bcandles?\b/i,
  /\bbleach\b/i,
  /\bslime\b/i,
  /glue gun/i,
  /hot glue/i,
  /\bknives?\b/i,
  /\bscissors\b/i,
  /\bbatter(?:y|ies)\b/i,
  /\bcoins?\b/i,
  /\bbuttons?\b/i,
  /\boven\b/i,
  /\bmicrowave\b/i,
  /small parts/i,
  /open flame/i,
  /\bchemicals?\b/i,
];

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

export function ageLimits(ageBand: string): AgeLimit {
  return LIMITS[normalizeAgeBand(ageBand)] ?? LIMITS["2\u20133 years"];
}

export function canonicalLesson(lesson: TeacherLesson): string {
  return JSON.stringify({
    title: lesson.title,
    ageRange: lesson.ageRange,
    durationMinutes: lesson.durationMinutes,
    objectives: lesson.objectives,
    materials: lesson.materials,
    steps: lesson.steps,
    adaptation: lesson.adaptation,
    safety: lesson.safety,
  });
}

/** A schema-valid lesson for tests. Built from the age band, not from a child record. */
export function sampleTeacherLesson(ageBand = "3\u20134 years"): string {
  const band = normalizeAgeBand(ageBand);
  const limits = ageLimits(band);
  return canonicalLesson({
    title: "Counting with cups",
    ageRange: band,
    durationMinutes: Math.min(15, limits.maxMinutes),
    objectives: ["Hear numbers one to three"],
    materials: ["Large plastic cups"],
    steps: ["Show one cup.", "Count two cups together."],
    adaptation: band.startsWith("2")
      ? "Offer a large cup to point at instead of counting aloud."
      : "A child may point instead of counting aloud.",
    safety: "An adult supervises and keeps the cups large.",
  });
}

export type LessonReview =
  | { action: "accept"; canonical: string; lesson: TeacherLesson }
  | { action: "retry" }
  | { action: "stop"; reason: LessonReason };

export function reviewTeacherLessonOutput(raw: string, requestedAgeBand: string): LessonReview {
  const parsed = parseTeacherLesson(raw, requestedAgeBand);
  if (parsed.ok) {
    return { action: "accept", canonical: parsed.canonical, lesson: parsed.lesson };
  }
  if (parsed.retryable) return { action: "retry" };
  return { action: "stop", reason: parsed.reason };
}

export function parseTeacherLesson(
  raw: string,
  requestedAgeBand: string,
):
  | { ok: true; lesson: TeacherLesson; canonical: string }
  | { ok: false; reason: LessonReason; retryable: boolean } {
  const requested = normalizeAgeBand(requestedAgeBand);
  const unwrapped = unwrapJson(raw);
  if (containsPersonalData(unwrapped)) {
    return stop("personal_data");
  }

  let value: unknown;
  try {
    value = JSON.parse(unwrapped);
  } catch {
    return retry();
  }
  if (!isRecord(value)) return retry();

  const keys = Object.keys(value);
  if (keys.length !== LESSON_FIELDS.length || LESSON_FIELDS.some((field) => !keys.includes(field))) {
    return retry();
  }

  const title = cleanLine(value.title, 3, 80);
  const adaptation = cleanLine(value.adaptation, 12, 400);
  const safety = cleanLine(value.safety, 12, 400);
  const ageRaw = typeof value.ageRange === "string" ? normalizeAgeBand(value.ageRange) : "";
  const objectives = cleanList(value.objectives, 1, MAX_OBJECTIVES, 8, 160);
  const steps = cleanList(value.steps, MIN_STEPS, 8, 8, 240);
  const materials = cleanList(value.materials, 1, 8, 2, 80);
  const duration = value.durationMinutes;
  if (
    title == null ||
    adaptation == null ||
    safety == null ||
    objectives == null ||
    steps == null ||
    materials == null ||
    typeof duration !== "number" ||
    !Number.isInteger(duration)
  ) {
    return retry();
  }
  if (!(AGE_BANDS as readonly string[]).includes(ageRaw)) return retry();

  const lessonText = [title, adaptation, safety, ...objectives, ...steps, ...materials].join("\n");
  if (containsPersonalData(lessonText)) return stop("personal_data");
  if (BANNED_MATERIAL.some((pattern) => pattern.test(lessonText))) return stop("material_limit");
  if (ageRaw !== requested) return stop("age_inappropriate");

  const limits = ageLimits(requested);
  if (duration < MIN_MINUTES || duration > limits.maxMinutes) return stop("age_inappropriate");
  if (materials.length > limits.maxMaterials) return stop("material_limit");
  if (steps.length > limits.maxSteps) return stop("age_inappropriate");
  if (!/adult|supervis/i.test(safety)) return retry();
  if (requested.startsWith("2") && !/large/i.test(`${adaptation}\n${safety}`)) {
    return stop("age_inappropriate");
  }

  const lesson: TeacherLesson = {
    title,
    ageRange: ageRaw,
    durationMinutes: duration,
    objectives,
    materials,
    steps,
    adaptation,
    safety,
  };
  return { ok: true, lesson, canonical: canonicalLesson(lesson) };
}

export function lessonFailureMessage(reason: LessonReason): string {
  switch (reason) {
    case "age_inappropriate":
      return "That lesson does not fit the requested age band.";
    case "material_limit":
      return "That lesson uses materials the nursery does not allow.";
    case "personal_data":
      return "Names and contact details cannot be sent to the assistant.";
    default:
      return "The assistant could not finish that request.";
  }
}

function retry(): { ok: false; reason: LessonReason; retryable: boolean } {
  return { ok: false, reason: "invalid_lesson_schema", retryable: true };
}

function stop(reason: LessonReason): { ok: false; reason: LessonReason; retryable: boolean } {
  return { ok: false, reason, retryable: false };
}

function unwrapJson(raw: string): string {
  const trimmed = raw.trim();
  const fenced = trimmed.match(/^```(?:json)?\s*([\s\S]*?)\s*```$/i);
  return (fenced?.[1] ?? trimmed).trim();
}

function cleanLine(value: unknown, min: number, max: number): string | null {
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
    const line = cleanLine(entry, minItem, maxItem);
    if (line == null) return null;
    items.push(line);
  }
  return items;
}

function containsPersonalData(value: string): boolean {
  return PERSONAL_PATTERNS.some((pattern) => pattern.test(value));
}

export function containsBannedMaterial(value: string): boolean {
  return BANNED_MATERIAL.some((pattern) => pattern.test(value));
}

function isRecord(value: unknown): value is Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return false;
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}
