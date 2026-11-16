import assert from "node:assert/strict";
import test from "node:test";

import { sampleActivity } from "../../src/modules/ai/activity_story";
import { callerFromAuthToken } from "../../src/modules/ai/contract";
import { createGeminiGenerator } from "../../src/modules/ai/gemini_client";
import {
  clientView,
  handleGenerateAi,
  type AiGenerator,
} from "../../src/modules/ai/generate_handler";
import { MemoryAiQuota } from "../../src/modules/ai/quota";
import { sampleTeacherLesson } from "../../src/modules/ai/lesson_plan";
import {
  buildLessonSystemInstruction,
  buildModelSystemInstruction,
  EDUCATIONAL_SAFETY_INSTRUCTIONS,
} from "../../src/modules/ai/safety";

const teacher = () =>
  callerFromAuthToken("teacher_uid", { role: "teacher", nurseryId: "nursery_a" });

function valid(overrides: Record<string, unknown> = {}) {
  return {
    feature: "teacherCopilot",
    prompt: "Plan a fun counting lesson for circle time",
    ageBand: "3\u20134 years",
    ...overrides,
  };
}

function countingGenerator(output = sampleTeacherLesson()): AiGenerator {
  return {
    async generate() {
      return { modelUsed: "gemini-3.8-flash", output };
    },
  };
}

test("rejects an unauthenticated caller", async () => {
  const result = await handleGenerateAi({
    data: valid(),
    caller: null,
    appCheckPresent: true,
    secretPresent: true,
    generator: countingGenerator(),
    createRequestId: () => "ai_req_signed_out",
  });
  assert.equal(result.ok, false);
  if (!result.ok) {
    assert.equal(result.code, "unauthenticated");
    assert.equal(result.reason, "unauthenticated");
    assert.equal(result.requestId, "ai_req_signed_out");
    assert.equal(result.safetyInstructions, EDUCATIONAL_SAFETY_INSTRUCTIONS);
  }
});

test("rejects the wrong role for a feature", async () => {
  const result = await handleGenerateAi({
    data: valid({ feature: "parentCoaching" }),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: countingGenerator(),
    createRequestId: () => "ai_req_role",
  });
  assert.equal(result.ok, false);
  if (!result.ok) {
    assert.equal(result.reason, "unauthorized_feature");
    assert.equal(result.code, "permission-denied");
    assert.equal(result.requestId, "ai_req_role");
  }
});

test("rejects an invalid payload", async () => {
  const result = await handleGenerateAi({
    data: valid({ prompt: "no", nurseryId: "nursery_a" }),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: countingGenerator(),
    createRequestId: () => "ai_req_bad",
  });
  assert.equal(result.ok, false);
  if (!result.ok) {
    assert.equal(result.reason, "unexpected_field");
    assert.equal(result.code, "invalid-argument");
    assert.equal(result.requestId, "ai_req_bad");
  }
});

test("rejects a missing secret before quota or generation", async () => {
  let calls = 0;
  const quota = new MemoryAiQuota(1, 60_000);
  const missing = await handleGenerateAi({
    data: valid(),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: false,
    quota,
    nowMs: 1_000,
    generator: {
      async generate() {
        calls += 1;
        return { modelUsed: "gemini-3.8-flash", output: "should not run" };
      },
    },
    createRequestId: () => "ai_req_no_secret",
  });
  const after = await handleGenerateAi({
    data: valid(),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    quota,
    nowMs: 1_100,
    generator: countingGenerator(),
    createRequestId: () => "ai_req_after",
  });

  assert.equal(calls, 0);
  assert.equal(missing.ok, false);
  if (!missing.ok) {
    assert.equal(missing.reason, "missing_secret");
    assert.equal(missing.requestId, "ai_req_no_secret");
    assert.equal(JSON.stringify(missing).includes("GEMINI_API_KEY"), false);
  }
  assert.equal(after.ok, true);
});

test("rejects a request without App Check", async () => {
  let calls = 0;
  const result = await handleGenerateAi({
    data: valid(),
    caller: teacher(),
    appCheckPresent: false,
    secretPresent: true,
    generator: {
      async generate() {
        calls += 1;
        return { modelUsed: "gemini-3.8-flash", output: "should not run" };
      },
    },
  });
  assert.equal(calls, 0);
  assert.equal(result.ok, false);
  if (!result.ok) assert.equal(result.reason, "app_check_required");
});

test("enforces a per-user quota and leaves another user unaffected", async () => {
  const quota = new MemoryAiQuota(2, 60_000);
  const base = {
    data: valid(),
    appCheckPresent: true,
    secretPresent: true,
    quota,
    nowMs: 5_000,
    generator: countingGenerator(),
  };
  const first = await handleGenerateAi({ ...base, caller: teacher() });
  const second = await handleGenerateAi({ ...base, caller: teacher() });
  const blocked = await handleGenerateAi({ ...base, caller: teacher() });
  const other = await handleGenerateAi({
    ...base,
    caller: callerFromAuthToken("teacher_two", {
      role: "teacher",
      nurseryId: "nursery_a",
    }),
  });

  assert.equal(first.ok, true);
  assert.equal(second.ok, true);
  assert.equal(blocked.ok, false);
  if (!blocked.ok) {
    assert.equal(blocked.reason, "quota_exceeded");
    assert.equal(blocked.code, "resource-exhausted");
    assert.equal(blocked.safetyInstructions, EDUCATIONAL_SAFETY_INSTRUCTIONS);
  }
  assert.equal(other.ok, true);
});

test("a completed payload carries the curated safety instructions", async () => {
  let systemInstruction = "";
  const result = await handleGenerateAi({
    data: valid(),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    createRequestId: () => "ai_req_safe",
    generator: {
      async generate(input) {
        systemInstruction = input.systemInstruction;
        assert.equal(input.model, "gemini-3.8-flash");
        return { modelUsed: input.model, output: sampleTeacherLesson() };
      },
    },
  });
  assert.equal(
    systemInstruction,
    buildLessonSystemInstruction("teacherCopilot", "3\u20134 years"),
  );
  assert.equal(systemInstruction.includes(EDUCATIONAL_SAFETY_INSTRUCTIONS), true);
  assert.equal(result.ok, true);
  if (result.ok) {
    assert.equal(result.response.requestId, "ai_req_safe");
    assert.equal(result.response.safetyInstructions, EDUCATIONAL_SAFETY_INSTRUCTIONS);
    const view = clientView(result);
    assert.equal(view.status, "success");
    if (view.status === "success") {
      assert.equal(view.body.output, sampleTeacherLesson());
    }
  }
});

test("provider failures stay redacted in the client view", async () => {
  const result = await handleGenerateAi({
    data: valid(),
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    createRequestId: () => "ai_req_redacted",
    generator: {
      async generate() {
        throw new Error("AQ.super-secret-value was rejected");
      },
    },
  });
  const view = clientView(result);
  const encoded = JSON.stringify(view);
  assert.equal(view.status, "failure");
  assert.equal(encoded.includes("super-secret-value"), false);
  assert.equal(encoded.includes("AQ."), false);
  if (view.status === "failure") {
    assert.equal(view.details.requestId, "ai_req_redacted");
    assert.equal(view.details.safetyInstructions, EDUCATIONAL_SAFETY_INSTRUCTIONS);
    assert.equal(view.message, "The assistant could not finish that request.");
  }
});

test("the GenAI adapter sends the safety instruction and not the key", async () => {
  let seen:
    | {
        model: string;
        contents: string;
        systemInstruction?: string;
      }
    | undefined;
  const generator = createGeminiGenerator({
    models: {
      async list() {
        return [{ name: "models/gemini-3.8-flash", supportedActions: ["generateContent"] }];
      },
      async generateContent(params) {
        seen = {
          model: params.model,
          contents: params.contents,
          systemInstruction: params.config?.systemInstruction,
        };
        return { text: sampleActivity("3\u20134 years") };
      },
    },
  });
  const result = await generator.generate({
    feature: "activityGeneration",
    prompt: "Suggest a listening game",
    ageBand: "3\u20134 years",
    requestId: "ai_req_adapter",
    model: "gemini-3.8-flash",
    systemInstruction: buildModelSystemInstruction(),
  });
  assert.equal(seen?.model, "gemini-3.8-flash");
  assert.equal(seen?.systemInstruction, buildModelSystemInstruction());
  assert.equal(seen?.contents.includes("Suggest a listening game"), true);
  assert.equal(seen?.contents.includes("3\u20134 years"), true);
  assert.equal(JSON.stringify(seen).includes("apiKey"), false);
  assert.equal(result.modelUsed, "gemini-3.8-flash");
  assert.equal(result.output, sampleActivity("3\u20134 years"));
});
