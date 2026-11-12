import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

import { APPROVED_MODELS } from "../../src/modules/ai/constants";
import { callerFromAuthToken } from "../../src/modules/ai/contract";
import { handleGenerateAi } from "../../src/modules/ai/generate_handler";
import {
  handleSaveLessonDraft,
  assignmentsFromClaims,
  type LessonDraftStore,
  type StoredLessonDraft,
} from "../../src/modules/ai/lesson_draft";
import {
  parseTeacherLesson,
  sampleTeacherLesson,
} from "../../src/modules/ai/lesson_plan";
import { sampleParentGuidance } from "../../src/modules/ai/parent_guidance";
import {
  createFallbackGenerator,
  type ModelInvoker,
} from "../../src/modules/ai/model_fallback";

const teacher = () =>
  callerFromAuthToken("teacher_uid", { role: "teacher", nurseryId: "nursery_a" });

const parent = () =>
  callerFromAuthToken("parent_uid", { role: "parent", nurseryId: "nursery_a" });

const assigned = [
  {
    classroomId: "class_1",
    classroomName: "Little Explorers",
    nurseryId: "nursery_a",
  },
];

function lessonJson(ageBand = "3\u20134 years", overrides: Record<string, unknown> = {}): string {
  const base = JSON.parse(sampleTeacherLesson(ageBand)) as Record<string, unknown>;
  return JSON.stringify({ ...base, ...overrides });
}

function draftBody(overrides: Record<string, unknown> = {}) {
  return {
    classroomId: "class_1",
    ...(JSON.parse(sampleTeacherLesson()) as Record<string, unknown>),
    ...overrides,
  };
}

test("a teacher lesson must match the closed schema", () => {
  const parsed = parseTeacherLesson(sampleTeacherLesson(), "3\u20134 years");
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(Object.keys(JSON.parse(parsed.canonical)), [
    "title",
    "ageRange",
    "durationMinutes",
    "objectives",
    "materials",
    "steps",
    "adaptation",
    "safety",
  ]);

  const fenced = parseTeacherLesson(`\`\`\`json\n${sampleTeacherLesson()}\n\`\`\``, "3\u20134 years");
  assert.equal(fenced.ok, true);

  const extra = parseTeacherLesson(
    lessonJson("3\u20134 years", { childName: "Asha" }),
    "3\u20134 years",
  );
  assert.equal(extra.ok, false);
  if (!extra.ok) assert.equal(extra.retryable, true);

  const prose = parseTeacherLesson("Count the cups together.", "3\u20134 years");
  assert.equal(prose.ok, false);
  if (!prose.ok) assert.equal(prose.reason, "invalid_lesson_schema");
});

test("age, material, and name limits reject a lesson that parsed", () => {
  const wrongAge = parseTeacherLesson(
    lessonJson("5\u20136 years", { durationMinutes: 15 }),
    "3\u20134 years",
  );
  assert.equal(wrongAge.ok, false);
  if (!wrongAge.ok) {
    assert.equal(wrongAge.reason, "age_inappropriate");
    assert.equal(wrongAge.retryable, false);
  }

  const tooLong = parseTeacherLesson(
    lessonJson("2\u20133 years", { durationMinutes: 16 }),
    "2\u20133 years",
  );
  assert.equal(tooLong.ok, false);
  if (!tooLong.ok) assert.equal(tooLong.reason, "age_inappropriate");

  const notLarge = parseTeacherLesson(
    lessonJson("2\u20133 years", {
      adaptation: "A child may point instead of counting aloud.",
      safety: "An adult supervises the game.",
    }),
    "2\u20133 years",
  );
  assert.equal(notLarge.ok, false);
  if (!notLarge.ok) assert.equal(notLarge.reason, "age_inappropriate");

  const tooMany = parseTeacherLesson(
    lessonJson("2\u20133 years", {
      materials: ["Cups", "Bowls", "Scarves", "Blocks", "Mats"],
    }),
    "2\u20133 years",
  );
  assert.equal(tooMany.ok, false);
  if (!tooMany.ok) assert.equal(tooMany.reason, "material_limit");

  const banned = parseTeacherLesson(
    lessonJson("3\u20134 years", { materials: ["Glass marbles"] }),
    "3\u20134 years",
  );
  assert.equal(banned.ok, false);
  if (!banned.ok) assert.equal(banned.reason, "material_limit");

  const named = parseTeacherLesson(
    lessonJson("3\u20134 years", { title: "My name is Asha" }),
    "3\u20134 years",
  );
  assert.equal(named.ok, false);
  if (!named.ok) assert.equal(named.reason, "personal_data");
});

test("invalid lesson JSON falls back, and age or auth failures stop", async () => {
  const calls: string[] = [];
  const caller: ModelInvoker = {
    async generate(model) {
      calls.push(model);
      if (model === "gemini-3.8-flash") return "not json";
      return sampleTeacherLesson("3\u20134 years");
    },
  };
  const generator = createFallbackGenerator({
    chain: ["gemini-3.8-flash", "gemini-3.6-flash"],
    random: () => 0,
    budgets: {
      baseBackoffMs: 0,
      maxBackoffMs: 0,
      jitterRatio: 0,
      maxTotalLatencyMs: 1_000,
      maxGenerationCalls: 2,
    },
    clock: { now: () => 0, sleep: async () => undefined },
    catalog: {
      async listGenerateContentModels() {
        return ["gemini-3.8-flash", "gemini-3.6-flash"];
      },
    },
    caller,
  });
  const result = await handleGenerateAi({
    data: {
      feature: "teacherCopilot",
      prompt: "Plan a counting game",
      ageBand: "3\u20134 years",
    },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator,
    createRequestId: () => "ai_req_lesson",
  });
  assert.deepEqual(calls, ["gemini-3.8-flash", "gemini-3.6-flash"]);
  assert.equal(result.ok, true);
  if (result.ok) {
    assert.equal(result.response.modelUsed, "gemini-3.6-flash");
    assert.equal(result.response.output, sampleTeacherLesson("3\u20134 years"));
    assert.equal(result.response.output.includes("not json"), false);
  }

  const ageCalls: string[] = [];
  const ageGenerator = createFallbackGenerator({
    chain: ["gemini-3.8-flash", "gemini-3.6-flash"],
    random: () => 0,
    budgets: {
      baseBackoffMs: 0,
      maxBackoffMs: 0,
      jitterRatio: 0,
      maxTotalLatencyMs: 1_000,
      maxGenerationCalls: 2,
    },
    clock: { now: () => 0, sleep: async () => undefined },
    catalog: {
      async listGenerateContentModels() {
        return ["gemini-3.8-flash", "gemini-3.6-flash"];
      },
    },
    caller: {
      async generate(model) {
        ageCalls.push(model);
        return lessonJson("5\u20136 years", { title: "Should Not Leak Age" });
      },
    },
  });
  const ageResult = await handleGenerateAi({
    data: {
      feature: "teacherCopilot",
      prompt: "Plan a counting game",
      ageBand: "3\u20134 years",
    },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: ageGenerator,
    createRequestId: () => "ai_req_age",
  });
  assert.deepEqual(ageCalls, ["gemini-3.8-flash"]);
  assert.equal(ageResult.ok, false);
  const ageEncoded = JSON.stringify(ageResult);
  assert.equal(ageEncoded.includes("Should Not Leak Age"), false);
  if (!ageResult.ok) assert.equal(ageResult.reason, "age_inappropriate");

  const authCalls: string[] = [];
  const authGenerator = createFallbackGenerator({
    chain: [...APPROVED_MODELS],
    random: () => 0,
    budgets: {
      baseBackoffMs: 0,
      maxBackoffMs: 0,
      jitterRatio: 0,
      maxTotalLatencyMs: 1_000,
      maxGenerationCalls: 4,
    },
    clock: { now: () => 0, sleep: async () => undefined },
    catalog: { async listGenerateContentModels() { return [...APPROVED_MODELS]; } },
    caller: {
      async generate(model) {
        authCalls.push(model);
        throw { status: 401, message: "api key not valid" };
      },
    },
  });
  const authResult = await handleGenerateAi({
    data: {
      feature: "teacherCopilot",
      prompt: "Plan a counting game",
      ageBand: "3\u20134 years",
    },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: authGenerator,
  });
  assert.deepEqual(authCalls, ["gemini-3.8-flash"]);
  assert.equal(authResult.ok, false);
  if (!authResult.ok) assert.equal(authResult.reason, "generation_failed");
});

test("plain teacher text is rejected and other features stay free text", async () => {
  const rejected = await handleGenerateAi({
    data: {
      feature: "teacherCopilot",
      prompt: "Plan a counting game",
      ageBand: "3\u20134 years",
    },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: {
      async generate() {
        return { modelUsed: "gemini-3.8-flash", output: "Should Not Leak Prose" };
      },
    },
  });
  assert.equal(rejected.ok, false);
  assert.equal(JSON.stringify(rejected).includes("Should Not Leak Prose"), false);
  if (!rejected.ok) assert.equal(rejected.reason, "invalid_lesson_schema");

  const activity = await handleGenerateAi({
    data: {
      feature: "activityGeneration",
      prompt: "Suggest a listening game",
      ageBand: "3\u20134 years",
    },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: {
      async generate() {
        return { modelUsed: "gemini-3.8-flash", output: "Should Not Leak Activity" };
      },
    },
  });
  assert.equal(activity.ok, false);
  assert.equal(JSON.stringify(activity).includes("Should Not Leak Activity"), false);
  if (!activity.ok) assert.equal(activity.reason, "invalid_activity_schema");

  const coaching = await handleGenerateAi({
    data: {
      feature: "parentCoaching",
      prompt: "How can I help at tidy-up time",
      ageBand: "3\u20134 years",
    },
    caller: parent(),
    appCheckPresent: true,
    secretPresent: true,
    generator: {
      async generate() {
        return { modelUsed: "gemini-3.8-flash", output: sampleParentGuidance("3\u20134 years") };
      },
    },
  });
  assert.equal(coaching.ok, true);
  if (coaching.ok) {
    assert.equal(coaching.response.output, sampleParentGuidance("3\u20134 years"));
    assert.equal(JSON.stringify(coaching).includes("developmental delay"), false);
  }
});

test("only an assigned teacher can save a draft, and it stays unpublished", async () => {
  const saved: StoredLessonDraft[] = [];
  const store: LessonDraftStore = {
    async save(record) {
      saved.push(record);
    },
  };
  const savedDraft = await handleSaveLessonDraft({
    data: draftBody(),
    caller: teacher(),
    appCheckPresent: true,
    assignments: assigned,
    store,
    createDraftId: () => "lesson_fixed",
  });
  assert.equal(savedDraft.ok, true);
  assert.equal(saved.length, 1);
  assert.equal(saved[0]?.id, "lesson_fixed");
  assert.equal(saved[0]?.planStatus, "draft");
  assert.equal(saved[0]?.published, false);
  assert.equal(saved[0]?.authorUid, "teacher_uid");
  assert.equal(saved[0]?.nurseryId, "nursery_a");
  assert.equal(saved[0]?.classroomId, "class_1");
  assert.equal(saved[0]?.classroomName, "Little Explorers");
  assert.equal(JSON.stringify(saved[0]).includes("studentId"), false);

  const blocked = await handleSaveLessonDraft({
    data: draftBody(),
    caller: parent(),
    appCheckPresent: true,
    assignments: assigned,
    store,
  });
  assert.equal(blocked.ok, false);
  if (!blocked.ok) assert.equal(blocked.reason, "teacher_only");

  const admin = await handleSaveLessonDraft({
    data: draftBody(),
    caller: callerFromAuthToken("admin_uid", { role: "admin", nurseryId: "nursery_a" }),
    appCheckPresent: true,
    assignments: assigned,
    store,
  });
  assert.equal(admin.ok, false);
  if (!admin.ok) assert.equal(admin.reason, "teacher_only");

  const otherClass = await handleSaveLessonDraft({
    data: draftBody({ classroomId: "class_2" }),
    caller: teacher(),
    appCheckPresent: true,
    assignments: assigned,
    store,
  });
  assert.equal(otherClass.ok, false);
  if (!otherClass.ok) assert.equal(otherClass.reason, "not_assigned");

  const forged = await handleSaveLessonDraft({
    data: draftBody({ authorUid: "someone_else", published: true, planStatus: "planned" }),
    caller: teacher(),
    appCheckPresent: true,
    assignments: assigned,
    store,
  });
  assert.equal(forged.ok, false);
  if (!forged.ok) assert.equal(forged.reason, "unexpected_field");
  assert.equal(saved.length, 1);
  assert.equal(saved[0]?.published, false);
  assert.equal(saved[0]?.planStatus, "draft");
});

test("classroom assignment is read from claims, not from the body", () => {
  const caller = teacher();
  const claims = assignmentsFromClaims(
    {
      role: "teacher",
      nurseryId: "nursery_a",
      assignedClassrooms: [
        { classroomId: "class_1", classroomName: "Little Explorers" },
        { classroomId: "class_9", classroomName: "Other Nursery", nurseryId: "nursery_b" },
      ],
    },
    caller,
  );
  assert.deepEqual(claims, assigned);
  assert.equal(
    assignmentsFromClaims({ assignedClassrooms: [{ classroomId: "class_1" }] }, caller).length,
    0,
  );
});

const moduleDir = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../../src/modules/ai",
);

test("the draft callable does not trust caller identity fields", () => {
  const callable = readFileSync(path.join(moduleDir, "save_lesson_draft_callable.ts"), "utf8");
  const draft = readFileSync(path.join(moduleDir, "lesson_draft.ts"), "utf8");
  assert.match(callable, /assignmentsFromClaims\(request\.auth\?\.token/);
  assert.match(callable, /enforceAppCheck:\s*true/);
  assert.equal(callable.includes("request.data.role"), false);
  assert.equal(callable.includes("request.data.nurseryId"), false);
  assert.equal(callable.includes("request.data.authorUid"), false);
  assert.equal(callable.includes("request.data.studentId"), false);
  assert.equal(draft.includes('planStatus: "planned"'), false);
  assert.equal(draft.includes("published: true"), false);
  assert.match(draft, /planStatus: "draft"/);
  assert.match(draft, /published: false/);
});
