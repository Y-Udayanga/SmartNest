import { ageLimits, containsBannedMaterial } from "./lesson_plan";
import { normalizeAgeBand } from "./contract";

/**
 * Structured activity and story results for the one generateAi gateway.
 * The callable body stays feature, prompt, and ageBand. Filters are read
 * from allowlisted lines in that prompt. Pictures are never invented.
 */

export const ACTIVITY_FIELDS = [
  "title",
  "ageRange",
  "location",
  "durationMinutes",
  "materials",
  "steps",
  "supervision",
  "objective",
] as const;

export const STORY_FIELDS = [
  "title",
  "theme",
  "ageRange",
  "setting",
  "length",
  "readingMinutes",
  "character",
  "text",
  "learning",
] as const;

export const ACTIVITY_LOCATIONS = ["Home", "Classroom", "Outdoors"] as const;
export const MATERIAL_CHOICES = [
  "Paper",
  "Crayons",
  "Blocks",
  "Books",
  "Balls",
  "Recycled Materials",
  "Natural Objects",
] as const;
export const STORY_THEMES = [
  "Friendship",
  "Kindness",
  "Sharing",
  "Nature",
  "Animals",
  "Adventure",
  "Imagination",
  "Teamwork",
  "Bedtime",
] as const;
export const STORY_SETTINGS = [
  "Magical Forest",
  "Nursery Classroom",
  "Animal Village",
  "Garden",
  "Seaside",
  "Dreamland",
] as const;
export const STORY_CHARACTERS = [
  "Bunny",
  "Teddy Bear",
  "Little Elephant",
  "Friendly Robot",
  "Butterfly",
  "Little Explorer",
] as const;
export const STORY_LENGTHS = ["short", "medium", "long"] as const;

const DURATION_WINDOWS = [
  { label: "5\u201310 minutes", min: 5, max: 10 },
  { label: "10\u201315 minutes", min: 10, max: 15 },
  { label: "15\u201330 minutes", min: 15, max: 30 },
  { label: "30\u201345 minutes", min: 30, max: 45 },
] as const;

const LENGTH_LABELS = {
  short: "Short: 2\u20133 minutes",
  medium: "Medium: 4\u20135 minutes",
  long: "Long: 6\u20138 minutes",
} as const;

export type ActivityLocation = (typeof ACTIVITY_LOCATIONS)[number];
export type StoryLength = (typeof STORY_LENGTHS)[number];

export type ActivityStoryReason =
  | "invalid_activity_schema"
  | "invalid_story_schema"
  | "age_inappropriate"
  | "duration_limit"
  | "material_limit"
  | "location_mismatch"
  | "unsafe_content"
  | "illustration_refused"
  | "theme_mismatch"
  | "setting_mismatch"
  | "length_mismatch"
  | "personal_data";

export class ActivityStoryRejected extends Error {
  readonly reason: ActivityStoryReason;

  constructor(reason: ActivityStoryReason) {
    super(reason);
    this.name = "ActivityStoryRejected";
    this.reason = reason;
  }
}

export interface NurseryActivity {
  title: string;
  ageRange: string;
  location: ActivityLocation;
  durationMinutes: number;
  materials: string[];
  steps: string[];
  supervision: string;
  objective: string;
}

export interface NurseryStory {
  title: string;
  theme: (typeof STORY_THEMES)[number];
  ageRange: string;
  setting: (typeof STORY_SETTINGS)[number];
  length: StoryLength;
  readingMinutes: number;
  character: string;
  text: string;
  learning: string;
}

export interface ActivityConstraints {
  location?: ActivityLocation;
  durationMin?: number;
  durationMax?: number;
  materials?: string[];
  noSpecialMaterials: boolean;
}

export interface StoryConstraints {
  theme?: (typeof STORY_THEMES)[number];
  setting?: (typeof STORY_SETTINGS)[number];
  length?: StoryLength;
  character?: (typeof STORY_CHARACTERS)[number];
}

const GRAPHIC = /\b(blood|gore|gory|kill|killing|murder|gun|guns|weapon|weapons|violent|violence|horror|corpse|naked|nude|sexual|sex|drug|drugs|suicide|terror|death|dead)\b/i;
const ILLUSTRATION_REQUEST = /\billustrat|\bdraw a picture\b|\bgenerate an image\b|\bpicture of\b/i;
const ILLUSTRATION_OUTPUT = /data:image|!\[[^\]]*\]\([^)]+\)|\b(imageUrl|illustrationUrl|pictureUrl)\b|https?:\/\/\S+\.(?:png|jpe?g|gif|webp)\b|\bgenerated illustration\b|\bhere is (?:an|the) (?:illustration|picture|image)\b/i;
const PERSONAL = [
  /\bmy name is\b/i,
  /child(?:'s|\u2019s|s)?\s+name/i,
  /\bstudent name\b/i,
  /\bfull name\b/i,
  /\b(nurseryId|studentId|guardianUid|ownerUid|authorUid)\b/,
  /[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i,
  /\b\d{3}[-.\s]?\d{3}[-.\s]?\d{4}\b/,
];

export function activityStoryFailureMessage(reason: ActivityStoryReason): string {
  switch (reason) {
    case "unsafe_content":
      return "That idea is not one the nursery assistant can turn into a safe activity or story.";
    case "illustration_refused":
      return "This assistant writes ideas and stories. It does not create pictures.";
    case "age_inappropriate":
      return "That result does not fit the requested age band.";
    case "duration_limit":
      return "That activity does not fit the chosen time.";
    case "material_limit":
      return "That activity needs materials that were not available or are not safe.";
    case "location_mismatch":
      return "That activity does not fit the chosen place.";
    case "theme_mismatch":
    case "setting_mismatch":
    case "length_mismatch":
      return "That story does not match the chosen options.";
    case "personal_data":
      return "Names and contact details cannot be sent to the assistant.";
    default:
      return "The assistant could not finish that request.";
  }
}

/** Friendly refusal before a model call. Null means the prompt may be sent. */
export function preflightActivityStory(
  feature: string,
  prompt: string,
): { reason: ActivityStoryReason; message: string } | null {
  if (feature !== "activityGeneration" && feature !== "storyGeneration") return null;
  if (ILLUSTRATION_REQUEST.test(prompt) || ILLUSTRATION_OUTPUT.test(prompt)) {
    return refusal("illustration_refused");
  }
  if (GRAPHIC.test(prompt)) return refusal("unsafe_content");
  if (containsBannedMaterial(prompt) || containsPersonalData(prompt)) {
    return refusal(containsPersonalData(prompt) ? "personal_data" : "material_limit");
  }
  return null;
}

export function sampleActivity(ageBand = "3\u20134 years"): string {
  const band = normalizeAgeBand(ageBand);
  const limits = ageLimits(band);
  return canonicalActivity({
    title: "Cup tapping game",
    ageRange: band,
    location: "Home",
    durationMinutes: Math.min(10, limits.maxMinutes),
    materials: ["Large plastic cups"],
    steps: ["Sit together.", "Tap one cup slowly."],
    supervision: "An adult stays beside the children and keeps the cups large.",
    objective: "Listen for a slow steady beat.",
  });
}

export function sampleStory(ageBand = "4\u20135 years"): string {
  const band = normalizeAgeBand(ageBand);
  const young = band.startsWith("2");
  return canonicalStory({
    title: "Bunny shares the blanket",
    theme: "Friendship",
    ageRange: band,
    setting: "Garden",
    length: young ? "short" : "medium",
    readingMinutes: young ? 3 : 4,
    character: "Bunny",
    text: young
      ? "Bunny sat on a blanket and waved to a friend. They shared one apple slice and smiled."
      : "Bunny spread a blanket in the garden and waited for a friend. They took turns with one soft ball, then sat together and named the flowers they could see.",
    learning: "Friends can take turns and stay close.",
  });
}

export type StructuredReview =
  | { action: "accept"; canonical: string }
  | { action: "retry" }
  | { action: "stop"; reason: ActivityStoryReason };

export function reviewActivityOrStory(
  feature: string,
  raw: string,
  ageBand: string,
  prompt: string,
): StructuredReview {
  const parsed =
    feature === "storyGeneration"
      ? parseStory(raw, ageBand, prompt)
      : parseActivity(raw, ageBand, prompt);
  if (parsed.ok) return { action: "accept", canonical: parsed.canonical };
  if (parsed.retryable) return { action: "retry" };
  return { action: "stop", reason: parsed.reason };
}

export function parseActivity(
  raw: string,
  ageBand: string,
  prompt: string,
):
  | { ok: true; activity: NurseryActivity; canonical: string }
  | { ok: false; reason: ActivityStoryReason; retryable: boolean } {
  const blocked = blockRaw(raw);
  if (blocked) return blocked;
  const value = readObject(raw);
  if (!value.ok) return retry("invalid_activity_schema");
  if (imageKey(value.record)) return stop("illustration_refused");
  if (!exactKeys(value.record, ACTIVITY_FIELDS)) return retry("invalid_activity_schema");

  const title = cleanLine(value.record.title, 3, 80);
  const supervision = cleanLine(value.record.supervision, 12, 300);
  const objective = cleanLine(value.record.objective, 8, 200);
  const ageRaw = typeof value.record.ageRange === "string" ? normalizeAgeBand(value.record.ageRange) : "";
  const location = cleanLocation(value.record.location);
  const materials = cleanList(value.record.materials, 1, 6, 2, 60);
  const steps = cleanList(value.record.steps, 2, 6, 8, 200);
  const duration = value.record.durationMinutes;
  if (
    title == null ||
    supervision == null ||
    objective == null ||
    location == null ||
    materials == null ||
    steps == null ||
    typeof duration !== "number" ||
    !Number.isInteger(duration)
  ) {
    return retry("invalid_activity_schema");
  }

  const requested = normalizeAgeBand(ageBand);
  const joined = [title, supervision, objective, ...materials, ...steps].join("\n");
  const contentStop = blockRaw(joined);
  if (contentStop && !contentStop.retryable) return contentStop;
  if (containsBannedMaterial(joined)) return stop("material_limit");
  if (ageRaw !== requested) return stop("age_inappropriate");
  if (!/adult|supervis/i.test(supervision)) return retry("invalid_activity_schema");

  const limits = ageLimits(requested);
  const constraints = activityConstraints(prompt);
  const windowMax = constraints.durationMax ?? limits.maxMinutes;
  const windowMin = constraints.durationMin ?? 5;
  const maxMinutes = Math.min(limits.maxMinutes, windowMax);
  const minMinutes = Math.min(Math.max(5, windowMin), maxMinutes);
  if (duration > limits.maxMinutes || (requested.startsWith("2") && !/large/i.test(joined))) {
    return stop("age_inappropriate");
  }
  if (duration < minMinutes || duration > maxMinutes) return stop("duration_limit");
  if (materials.length > limits.maxMaterials) return stop("material_limit");
  if (constraints.location && location !== constraints.location) return stop("location_mismatch");
  if (constraints.noSpecialMaterials) {
    if (materials.length !== 1 || materials[0]?.toLowerCase() !== "no special materials") {
      return stop("material_limit");
    }
  } else if (constraints.materials && constraints.materials.length > 0) {
    const allowed = new Set(constraints.materials.map((item) => item.toLowerCase()));
    if (materials.some((item) => !allowed.has(item.toLowerCase()))) return stop("material_limit");
  }

  const activity: NurseryActivity = {
    title,
    ageRange: ageRaw,
    location,
    durationMinutes: duration,
    materials: constraints.noSpecialMaterials ? ["No special materials"] : materials,
    steps,
    supervision,
    objective,
  };
  return { ok: true, activity, canonical: canonicalActivity(activity) };
}

export function parseStory(
  raw: string,
  ageBand: string,
  prompt: string,
):
  | { ok: true; story: NurseryStory; canonical: string }
  | { ok: false; reason: ActivityStoryReason; retryable: boolean } {
  const blocked = blockRaw(raw);
  if (blocked) return blocked;
  const value = readObject(raw);
  if (!value.ok) return retry("invalid_story_schema");
  if (imageKey(value.record)) return stop("illustration_refused");
  if (!exactKeys(value.record, STORY_FIELDS)) return retry("invalid_story_schema");

  const title = cleanLine(value.record.title, 3, 80);
  const theme = matchChoice(value.record.theme, STORY_THEMES);
  const setting = matchChoice(value.record.setting, STORY_SETTINGS);
  const length = matchChoice(value.record.length, STORY_LENGTHS);
  const character = cleanLine(value.record.character, 2, 40);
  const text = cleanLine(value.record.text, 40, 1600);
  const learning = cleanLine(value.record.learning, 8, 160);
  const ageRaw = typeof value.record.ageRange === "string" ? normalizeAgeBand(value.record.ageRange) : "";
  const reading = value.record.readingMinutes;
  if (
    title == null ||
    theme == null ||
    setting == null ||
    length == null ||
    character == null ||
    text == null ||
    learning == null ||
    typeof reading !== "number" ||
    !Number.isInteger(reading)
  ) {
    return retry("invalid_story_schema");
  }

  const requested = normalizeAgeBand(ageBand);
  const joined = [title, character, text, learning].join("\n");
  const contentStop = blockRaw(joined);
  if (contentStop && !contentStop.retryable) return contentStop;
  if (ageRaw !== requested) return stop("age_inappropriate");
  if (requested.startsWith("2") && length === "long") return stop("age_inappropriate");

  const constraints = storyConstraints(prompt);
  const expectedLength =
    requested.startsWith("2") && constraints.length === "long" ? "medium" : constraints.length;
  if (expectedLength && length !== expectedLength) return stop("length_mismatch");
  if (constraints.theme && theme !== constraints.theme) return stop("theme_mismatch");
  if (constraints.setting && setting !== constraints.setting) return stop("setting_mismatch");
  if (constraints.character && character.toLowerCase() !== constraints.character.toLowerCase()) {
    return stop("theme_mismatch");
  }

  const cap = storyCap(length, requested);
  if (text.length < cap.min || text.length > cap.max) return retry("invalid_story_schema");
  const minutes = readingWindow(length);
  if (reading < minutes.min || reading > minutes.max) return stop("length_mismatch");

  const story: NurseryStory = {
    title,
    theme,
    ageRange: ageRaw,
    setting,
    length,
    readingMinutes: reading,
    character,
    text,
    learning,
  };
  return { ok: true, story, canonical: canonicalStory(story) };
}

export function activityConstraints(prompt: string): ActivityConstraints {
  const normalized = normalizeAgeBand(prompt);
  const locationLine = normalized.match(/Location:\s*(Home|Classroom|Outdoors)\b/i);
  const locationAt = normalized.match(/\bat\s+(Home|Classroom|Outdoors)\b/i);
  const location = cleanLocation(locationLine?.[1] ?? locationAt?.[1]);
  let durationMin: number | undefined;
  let durationMax: number | undefined;
  for (const window of DURATION_WINDOWS) {
    if (normalized.includes(window.label)) {
      durationMin = window.min;
      durationMax = window.max;
    }
  }
  const materialsLine = normalized.match(/Materials:\s*([^\n]+)/i)?.[1] ?? "";
  const noSpecial =
    /no extra materials|no special materials/i.test(materialsLine) ||
    (materialsLine.length === 0 && /no extra materials|no special materials/i.test(normalized));
  const materials = noSpecial ? undefined : listedMaterials(materialsLine);
  return {
    location: location ?? undefined,
    durationMin,
    durationMax,
    materials,
    noSpecialMaterials: noSpecial,
  };
}

export function storyConstraints(prompt: string): StoryConstraints {
  const normalized = normalizeAgeBand(prompt);
  const themes = STORY_THEMES.filter((theme) => new RegExp(`\\b${theme}\\b`, "i").test(normalized));
  if (/quiet rest/i.test(normalized) && !themes.includes("Bedtime")) themes.push("Bedtime");
  const settings = STORY_SETTINGS.filter((setting) => normalized.toLowerCase().includes(setting.toLowerCase()));
  if (/flower patch/i.test(normalized) && !settings.includes("Garden")) settings.push("Garden");
  let length: StoryLength | undefined;
  if (normalized.includes(LENGTH_LABELS.long) || /\bReading length:\s*Long\b/i.test(normalized)) {
    length = "long";
  } else if (normalized.includes(LENGTH_LABELS.medium) || /\bReading length:\s*Medium\b/i.test(normalized)) {
    length = "medium";
  } else if (normalized.includes(LENGTH_LABELS.short) || /\bReading length:\s*Short\b/i.test(normalized)) {
    length = "short";
  }
  const starring = normalized.match(/starring\s+(.{2,40}?)\s+in the\b/i)?.[1]?.trim();
  const character = STORY_CHARACTERS.find((item) => item.toLowerCase() === starring?.toLowerCase());
  return {
    theme: themes.length === 1 ? themes[0] : undefined,
    setting: settings.length === 1 ? settings[0] : undefined,
    length,
    character,
  };
}

function canonicalActivity(activity: NurseryActivity): string {
  return JSON.stringify({
    title: activity.title,
    ageRange: activity.ageRange,
    location: activity.location,
    durationMinutes: activity.durationMinutes,
    materials: activity.materials,
    steps: activity.steps,
    supervision: activity.supervision,
    objective: activity.objective,
  });
}

function canonicalStory(story: NurseryStory): string {
  return JSON.stringify({
    title: story.title,
    theme: story.theme,
    ageRange: story.ageRange,
    setting: story.setting,
    length: story.length,
    readingMinutes: story.readingMinutes,
    character: story.character,
    text: story.text,
    learning: story.learning,
  });
}

function storyCap(length: StoryLength, ageBand: string): { min: number; max: number } {
  const young = ageBand.startsWith("2");
  if (length === "short") return { min: 40, max: young ? 350 : 500 };
  if (length === "medium") return { min: 80, max: young ? 600 : 900 };
  return { min: 120, max: 1600 };
}

function readingWindow(length: StoryLength): { min: number; max: number } {
  if (length === "short") return { min: 2, max: 3 };
  if (length === "medium") return { min: 4, max: 5 };
  return { min: 6, max: 8 };
}

function listedMaterials(line: string): string[] | undefined {
  if (line.trim().length === 0) return undefined;
  const found: string[] = [];
  for (const choice of MATERIAL_CHOICES) {
    if (line.toLowerCase().includes(choice.toLowerCase()) && !found.includes(choice)) found.push(choice);
  }
  return found;
}

function blockRaw(raw: string): { ok: false; reason: ActivityStoryReason; retryable: boolean } | null {
  if (ILLUSTRATION_OUTPUT.test(raw) || ILLUSTRATION_REQUEST.test(raw)) return stop("illustration_refused");
  if (GRAPHIC.test(raw)) return stop("unsafe_content");
  if (containsPersonalData(raw)) return stop("personal_data");
  return null;
}

function refusal(reason: ActivityStoryReason): { reason: ActivityStoryReason; message: string } {
  return { reason, message: activityStoryFailureMessage(reason) };
}

function retry(reason: "invalid_activity_schema" | "invalid_story_schema") {
  return { ok: false as const, reason, retryable: true };
}

function stop(reason: ActivityStoryReason) {
  return { ok: false as const, reason, retryable: false };
}

function containsPersonalData(value: string): boolean {
  return PERSONAL.some((pattern) => pattern.test(value));
}

function imageKey(record: Record<string, unknown>): boolean {
  return Object.keys(record).some((key) => /image|illustration|picture|photo/i.test(key));
}

function exactKeys(record: Record<string, unknown>, fields: readonly string[]): boolean {
  const keys = Object.keys(record);
  return keys.length === fields.length && fields.every((field) => keys.includes(field));
}

function readObject(
  raw: string,
): { ok: true; record: Record<string, unknown> } | { ok: false } {
  try {
    const value = JSON.parse(unwrapJson(raw));
    if (!isRecord(value)) return { ok: false };
    return { ok: true, record: value };
  } catch {
    return { ok: false };
  }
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

function cleanLocation(value: unknown): ActivityLocation | null {
  if (typeof value !== "string") return null;
  return ACTIVITY_LOCATIONS.find((item) => item.toLowerCase() === value.trim().toLowerCase()) ?? null;
}

function matchChoice<T extends string>(value: unknown, choices: readonly T[]): T | null {
  if (typeof value !== "string") return null;
  return choices.find((item) => item.toLowerCase() === value.trim().toLowerCase()) ?? null;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return false;
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}
