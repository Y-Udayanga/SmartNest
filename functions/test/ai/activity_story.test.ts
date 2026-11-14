import assert from "node:assert/strict";
import test from "node:test";

import {
  activityConstraints,
  parseActivity,
  parseStory,
  sampleActivity,
  sampleStory,
  storyConstraints,
} from "../../src/modules/ai/activity_story";
import { callerFromAuthToken } from "../../src/modules/ai/contract";
import { handleGenerateAi } from "../../src/modules/ai/generate_handler";
import { createFallbackGenerator, type ModelInvoker } from "../../src/modules/ai/model_fallback";

const teacher = () =>
  callerFromAuthToken("teacher_uid", { role: "teacher", nurseryId: "nursery_a" });

const parent = () =>
  callerFromAuthToken("parent_uid", { role: "parent", nurseryId: "nursery_a" });

function activityJson(ageBand: string, overrides: Record<string, unknown> = {}): string {
  return JSON.stringify({
    ...(JSON.parse(sampleActivity(ageBand)) as Record<string, unknown>),
    ...overrides,
  });
}

function storyJson(ageBand: string, overrides: Record<string, unknown> = {}): string {
  return JSON.stringify({
    ...(JSON.parse(sampleStory(ageBand)) as Record<string, unknown>),
    ...overrides,
  });
}

function chain(onModel: ModelInvoker["generate"]) {
  const calls: string[] = [];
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
    caller: {
      async generate(model, input) {
        calls.push(model);
        return onModel(model, input);
      },
    },
  });
  return { generator, calls };
}

test("activity filters keep the chosen place, time, and materials", () => {
  const prompt = [
    "Suggest a counting activity for circle time.",
    "Location: Outdoors",
    "Duration: 10\u201315 minutes",
    "Materials: Paper, Crayons",
  ].join("\n");
  const constraints = activityConstraints(prompt);
  assert.equal(constraints.location, "Outdoors");
  assert.equal(constraints.durationMin, 10);
  assert.equal(constraints.durationMax, 15);
  assert.deepEqual(constraints.materials, ["Paper", "Crayons"]);

  const accepted = parseActivity(
    activityJson("4\u20135 years", {
      location: "Outdoors",
      durationMinutes: 12,
      materials: ["Paper"],
    }),
    "4\u20135 years",
    prompt,
  );
  assert.equal(accepted.ok, true);

  const wrongPlace = parseActivity(
    activityJson("4\u20135 years", { location: "Home", title: "Should Not Leak Place" }),
    "4\u20135 years",
    prompt,
  );
  assert.equal(wrongPlace.ok, false);
  if (!wrongPlace.ok) assert.equal(wrongPlace.reason, "location_mismatch");

  const extraMaterial = parseActivity(
    activityJson("4\u20135 years", { location: "Outdoors", materials: ["Blocks"] }),
    "4\u20135 years",
    prompt,
  );
  assert.equal(extraMaterial.ok, false);
  if (!extraMaterial.ok) assert.equal(extraMaterial.reason, "material_limit");

  const tooLong = parseActivity(
    activityJson("5\u20136 years", { durationMinutes: 40 }),
    "5\u20136 years",
    "Duration: 10\u201315 minutes",
  );
  assert.equal(tooLong.ok, false);
  if (!tooLong.ok) assert.equal(tooLong.reason, "duration_limit");

  const tooOld = parseActivity(
    activityJson("2\u20133 years", { durationMinutes: 20 }),
    "2\u20133 years",
    "Suggest a short game",
  );
  assert.equal(tooOld.ok, false);
  if (!tooOld.ok) assert.equal(tooOld.reason, "age_inappropriate");

  const noExtras = parseActivity(
    activityJson("3\u20134 years", { materials: ["No special materials"] }),
    "3\u20134 years",
    "Materials: No Special Materials",
  );
  assert.equal(noExtras.ok, true);
});

test("story options stay age-appropriate and do not invent a picture", () => {
  const prompt = "Tell a Friendship story starring Bunny in the flower patch. Reading length: Short: 2\u20133 minutes";
  const constraints = storyConstraints(prompt);
  assert.equal(constraints.theme, "Friendship");
  assert.equal(constraints.setting, "Garden");
  assert.equal(constraints.character, "Bunny");
  assert.equal(constraints.length, "short");

  const accepted = parseStory(
    storyJson("4\u20135 years", {
      length: "short",
      readingMinutes: 2,
      text: "Bunny waved to a friend in the garden and shared one soft blanket on the grass.",
    }),
    "4\u20135 years",
    prompt,
  );
  assert.equal(accepted.ok, true);
  if (accepted.ok) {
    assert.equal(Object.keys(JSON.parse(accepted.canonical)).includes("imageUrl"), false);
  }

  const tooLong = parseStory(
    storyJson("4\u20135 years", { length: "long", readingMinutes: 8, title: "Should Not Leak Length" }),
    "4\u20135 years",
    prompt,
  );
  assert.equal(tooLong.ok, false);
  if (!tooLong.ok) assert.equal(tooLong.reason, "length_mismatch");

  const toddlerLong = parseStory(
    storyJson("2\u20133 years", { length: "long", readingMinutes: 8 }),
    "2\u20133 years",
    "Reading length: Long: 6\u20138 minutes",
  );
  assert.equal(toddlerLong.ok, false);
  if (!toddlerLong.ok) assert.equal(toddlerLong.reason, "age_inappropriate");
});

test("unsafe text and picture requests stop with a friendly refusal", async () => {
  let calls = 0;
  const graphic = await handleGenerateAi({
    data: {
      feature: "storyGeneration",
      prompt: "Tell a story about a gun fight",
      ageBand: "4\u20135 years",
    },
    caller: parent(),
    appCheckPresent: true,
    secretPresent: true,
    generator: {
      async generate() {
        calls += 1;
        return { modelUsed: "gemini-3.8-flash", output: sampleStory() };
      },
    },
  });
  assert.equal(calls, 0);
  assert.equal(graphic.ok, false);
  const graphicBody = JSON.stringify(graphic);
  assert.equal(graphicBody.includes("gun"), false);
  if (!graphic.ok) {
    assert.equal(graphic.reason, "unsafe_content");
    assert.match(graphic.message, /safe activity or story/);
  }

  const picture = await handleGenerateAi({
    data: {
      feature: "activityGeneration",
      prompt: "Draw a picture of a garden game",
      ageBand: "3\u20134 years",
    },
    caller: parent(),
    appCheckPresent: true,
    secretPresent: true,
    generator: {
      async generate() {
        calls += 1;
        return { modelUsed: "gemini-3.8-flash", output: sampleActivity() };
      },
    },
  });
  assert.equal(calls, 0);
  assert.equal(picture.ok, false);
  if (!picture.ok) {
    assert.equal(picture.reason, "illustration_refused");
    assert.match(picture.message, /does not create pictures/);
  }

  const { generator, calls: modelCalls } = chain(async () =>
    storyJson("4\u20135 years", {
      text: "The story showed a gun and then everyone ran away from the garden gate.",
      title: "Should Not Leak Graphic",
    }),
  );
  const leaked = await handleGenerateAi({
    data: {
      feature: "storyGeneration",
      prompt: "Tell a Friendship story starring Bunny in the Garden",
      ageBand: "4\u20135 years",
    },
    caller: parent(),
    appCheckPresent: true,
    secretPresent: true,
    generator,
  });
  assert.deepEqual(modelCalls, ["gemini-3.8-flash"]);
  assert.equal(leaked.ok, false);
  assert.equal(JSON.stringify(leaked).includes("Should Not Leak Graphic"), false);
  assert.equal(JSON.stringify(leaked).includes("gun"), false);
  if (!leaked.ok) assert.equal(leaked.reason, "unsafe_content");
});

test("invalid activity JSON falls back and a picture field does not", async () => {
  const fallback = chain(async (model) => {
    if (model === "gemini-3.8-flash") return "not json";
    return sampleActivity("3\u20134 years");
  });
  const result = await handleGenerateAi({
    data: {
      feature: "activityGeneration",
      prompt: "Suggest a listening game",
      ageBand: "3\u20134 years",
    },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: fallback.generator,
    createRequestId: () => "ai_req_activity",
  });
  assert.deepEqual(fallback.calls, ["gemini-3.8-flash", "gemini-3.6-flash"]);
  assert.equal(result.ok, true);
  if (result.ok) {
    assert.equal(result.response.modelUsed, "gemini-3.6-flash");
    assert.equal(result.response.output, sampleActivity("3\u20134 years"));
    const body = JSON.parse(result.response.output) as { supervision: string; location: string };
    assert.match(body.supervision, /adult/i);
    assert.equal(body.location, "Home");
  }

  const pictured = chain(async () => {
    const body = JSON.parse(sampleActivity()) as Record<string, unknown>;
    body.imageUrl = "https://example.test/fake.png";
    return JSON.stringify(body);
  });
  const refused = await handleGenerateAi({
    data: {
      feature: "activityGeneration",
      prompt: "Suggest a listening game",
      ageBand: "3\u20134 years",
    },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: pictured.generator,
  });
  assert.deepEqual(pictured.calls, ["gemini-3.8-flash"]);
  assert.equal(refused.ok, false);
  assert.equal(JSON.stringify(refused).includes("example.test"), false);
  if (!refused.ok) assert.equal(refused.reason, "illustration_refused");
});
