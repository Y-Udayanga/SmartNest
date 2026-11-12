/**
 * Curated text returned to the app and included in the model system instruction.
 * Keep the Dart constant `educationalSafetyInstructions` identical to this string.
 */
export const EDUCATIONAL_SAFETY_INSTRUCTIONS =
  "SmartNest ideas are for nursery play and learning. An adult should read the idea and adapt it before children try it. Keep the activity gentle and supervised, with no small parts, heat, or harsh materials. This assistant cannot diagnose, treat, or assess a child's health or development. Do not send a child's name, contact details, or health information.";

export function buildModelSystemInstruction(): string {
  return [
    "You are SmartNest's nursery assistant.",
    EDUCATIONAL_SAFETY_INSTRUCTIONS,
    "Answer only the learning request for the stated age band.",
    "Do not invent private records, names, or medical advice.",
    "Use plain sentences a teacher or parent can edit.",
  ].join(" ");
}

export function buildUserContent(input: {
  feature: string;
  ageBand: string;
  prompt: string;
}): string {
  return `Feature: ${input.feature}\nAge band: ${input.ageBand}\nRequest:\n${input.prompt}`;
}

const SENSITIVE_PATTERNS: readonly RegExp[] = [
  /GEMINI_API_KEY/i,
  /AIza[0-9A-Za-z_-]{8,}/,
  /AQ\.[0-9A-Za-z_-]{8,}/,
  /api[_ -]?key\s*[:=]\s*\S+/i,
];

/** True when text might carry a credential. Callers must drop that text. */
export function containsSensitiveMaterial(value: string): boolean {
  return SENSITIVE_PATTERNS.some((pattern) => pattern.test(value));
}
