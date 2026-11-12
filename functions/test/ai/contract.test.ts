import assert from "node:assert/strict";
import test from "node:test";

import { APPROVED_MODELS } from "../../src/modules/ai/constants";
import { callerFromAuthToken } from "../../src/modules/ai/contract";
import {
  createAiRequestId,
  handleGenerateAi,
  type AiGenerator,
} from "../../src/modules/ai/generate_handler";
import { sampleTeacherLesson } from "../../src/modules/ai/lesson_plan";

const teacher = () =>
  callerFromAuthToken("teacher_uid", { role: "teacher", nurseryId: "nursery_a" });

const parent = () =>
  callerFromAuthToken("parent_uid", { role: "parent", nurseryId: "nursery_a" });

function valid(overrides: Record<string, unknown> = {}) {
  return {
    feature: "teacherCopilot",
    prompt: "Plan a fun counting lesson for circle time",
    ageBand: "3\u20134 years",
    ...overrides,
  };
}

test("rejects an oversized prompt", async () => {
  const result = await handleGenerateAi({
    data: valid({ prompt: "a".repeat(801) }),
    caller: teacher(),
    secretPresent: true,
  });
  assert.equal(result.ok, false);
  if (!result.ok) {
    assert.equal(result.reason, "oversized_prompt");
    assert.equal(result.code, "invalid-argument");
  }
});

test("accepts a prompt at the 800 character bound when the caller is allowed", async () => {
  const result = await handleGenerateAi({
    data: valid({ prompt: "a".repeat(800) }),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    createRequestId: () => "ai_req_fixed",
    generator: {
      async generate() {
        return { modelUsed: "gemini-3.8-flash", output: sampleTeacherLesson() };
      },
    },
  });
  assert.equal(result.ok, true);
  if (result.ok) {
    assert.equal(result.response.requestId, "ai_req_fixed");
    assert.equal(result.response.modelUsed, "gemini-3.8-flash");
    assert.equal(result.response.generationState, "completed");
    assert.equal(result.response.output, sampleTeacherLesson());
  }
});

test("rejects unexpected fields, including privileged identity fields", async () => {
  const fields = [
    "role",
    "nurseryId",
    "studentId",
    "ownerUid",
    "authorUid",
    "uid",
    "apiKey",
    "childName",
    "setting",
    "requestId",
  ];
  for (const field of fields) {
    const result = await handleGenerateAi({
      data: valid({ [field]: "caller-supplied" }),
      caller: teacher(),
      secretPresent: true,
    });
    assert.equal(result.ok, false, field);
    if (!result.ok) {
      assert.equal(result.reason, "unexpected_field", field);
      assert.equal(result.code, "invalid-argument", field);
    }
  }
});

test("does not treat a body role as authority", async () => {
  const result = await handleGenerateAi({
    data: valid({ feature: "teacherCopilot", role: "teacher" }),
    caller: parent(),
    secretPresent: true,
  });
  assert.equal(result.ok, false);
  if (!result.ok) assert.equal(result.reason, "unexpected_field");
});

test("rejects unauthorized role and feature combinations", async () => {
  const cases = [
    { caller: parent(), feature: "teacherCopilot" },
    { caller: teacher(), feature: "parentCoaching" },
    {
      caller: callerFromAuthToken("admin_uid", {
        role: "admin",
        nurseryId: "nursery_a",
      }),
      feature: "activityGeneration",
    },
    {
      caller: callerFromAuthToken("admin_uid", {
        role: "administrator",
        nurseryId: "nursery_a",
      }),
      feature: "storyGeneration",
    },
  ];
  for (const entry of cases) {
    const result = await handleGenerateAi({
      data: valid({ feature: entry.feature }),
      caller: entry.caller,
      secretPresent: true,
    });
    assert.equal(result.ok, false, entry.feature);
    if (!result.ok) {
      assert.equal(result.reason, "unauthorized_feature", entry.feature);
      assert.equal(result.code, "permission-denied", entry.feature);
    }
  }
});

test("rejects a signed-in caller with no nursery claim", async () => {
  const result = await handleGenerateAi({
    data: valid({ feature: "activityGeneration" }),
    caller: callerFromAuthToken("parent_uid", { role: "parent" }),
    secretPresent: true,
  });
  assert.equal(result.ok, false);
  if (!result.ok) assert.equal(result.reason, "missing_tenant");
});

test("rejects an unauthenticated caller after the payload is valid", async () => {
  const result = await handleGenerateAi({
    data: valid({ feature: "activityGeneration" }),
    caller: null,
    secretPresent: true,
  });
  assert.equal(result.ok, false);
  if (!result.ok) {
    assert.equal(result.reason, "unauthenticated");
    assert.equal(result.code, "unauthenticated");
  }
});

test("rejects health details and personal data before generation", async () => {
  let calls = 0;
  const generator: AiGenerator = {
    async generate() {
      calls += 1;
      return { modelUsed: "gemini-3.8-flash", output: "unused" };
    },
  };
  const health = await handleGenerateAi({
    data: valid({ prompt: "Plan a lesson about medication safety" }),
    caller: teacher(),
    secretPresent: true,
    generator,
  });
  const named = await handleGenerateAi({
    data: valid({ prompt: "My name is Asha and I want a song" }),
    caller: teacher(),
    secretPresent: true,
    generator,
  });
  assert.equal(health.ok, false);
  assert.equal(named.ok, false);
  if (!health.ok) assert.equal(health.reason, "health_data");
  if (!named.ok) assert.equal(named.reason, "personal_data");
  assert.equal(calls, 0);
});

test("normalizes a hyphen age band and trims the prompt sent to the generator", async () => {
  let seen: { prompt: string; ageBand: string } | undefined;
  const result = await handleGenerateAi({
    data: valid({
      prompt: "  Plan a counting game  ",
      ageBand: "3-4 years",
    }),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    createRequestId: () => "ai_req_fixed",
    generator: {
      async generate(input) {
        seen = { prompt: input.prompt, ageBand: input.ageBand };
        return { modelUsed: "gemini-3.8-flash", output: sampleTeacherLesson() };
      },
    },
  });
  assert.equal(seen?.prompt, "Plan a counting game");
  assert.equal(seen?.ageBand, "3\u20134 years");
  assert.equal(result.ok, true);
  if (result.ok) {
    assert.equal(result.response.modelUsed, "gemini-3.8-flash");
    assert.equal(result.response.generationState, "completed");
    assert.equal(result.response.output, sampleTeacherLesson());
    assert.deepEqual(Object.keys(result.response).sort(), [
      "generationState",
      "modelUsed",
      "output",
      "requestId",
      "safetyInstructions",
    ]);
  }
});

test("does not call the generator when the secret is absent", async () => {
  let calls = 0;
  const result = await handleGenerateAi({
    data: valid(),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: false,
    createRequestId: () => "ai_req_fixed",
    generator: {
      async generate() {
        calls += 1;
        return { modelUsed: "gemini-3.8-flash", output: "should not run" };
      },
    },
  });
  assert.equal(calls, 0);
  assert.equal(result.ok, false);
  if (!result.ok) {
    assert.equal(result.reason, "missing_secret");
    assert.equal(result.requestId, "ai_req_fixed");
    assert.equal(result.message.includes("GEMINI_API_KEY"), false);
  }
});

test("fails closed for gemini-1.5-flash and does not report that model", async () => {
  const result = await handleGenerateAi({
    data: valid(),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: {
      async generate() {
        return { modelUsed: "gemini-1.5-flash", output: "old model text" };
      },
    },
  });
  assert.equal(result.ok, false);
  const encoded = JSON.stringify(result);
  assert.equal(encoded.includes("gemini-1.5-flash"), false);
  assert.equal(encoded.includes("old model text"), false);
  if (!result.ok) assert.equal(result.reason, "unapproved_model");
  assert.equal(APPROVED_MODELS.includes("gemini-1.5-flash" as never), false);
});

test("generator failures do not leak secret material", async () => {
  const result = await handleGenerateAi({
    data: valid(),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: {
      async generate() {
        throw new Error("GEMINI_API_KEY=super-secret-value");
      },
    },
  });
  assert.equal(result.ok, false);
  const encoded = JSON.stringify(result);
  assert.equal(encoded.includes("super-secret-value"), false);
  assert.equal(encoded.includes("GEMINI_API_KEY"), false);
  if (!result.ok) assert.equal(result.reason, "generation_failed");
});

test("request ids are server generated and are not timestamps", () => {
  const id = createAiRequestId();
  assert.match(
    id,
    /^ai_req_[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i,
  );
});

test("unknown claim names are not coerced to parent", async () => {
  const caller = callerFromAuthToken("uid_1", {
    role: "Parent",
    nurseryId: "nursery_a",
  });
  assert.equal(caller?.role, null);
  const result = await handleGenerateAi({
    data: valid({ feature: "parentCoaching" }),
    caller,
    secretPresent: false,
  });
  assert.equal(result.ok, false);
  if (!result.ok) assert.equal(result.reason, "unauthorized_feature");
});
