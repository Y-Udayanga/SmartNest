import assert from "node:assert/strict";
import test from "node:test";

import { sampleActivity, sampleStory } from "../../src/modules/ai/activity_story";
import { callerFromAuthToken } from "../../src/modules/ai/contract";
import { clientView, handleGenerateAi } from "../../src/modules/ai/generate_handler";
import { sampleParentGuidance } from "../../src/modules/ai/parent_guidance";
import { sampleTeacherLesson } from "../../src/modules/ai/lesson_plan";
import { EDUCATIONAL_SAFETY_INSTRUCTIONS } from "../../src/modules/ai/safety";

const teacher = () =>
  callerFromAuthToken("teacher_uid", { role: "teacher", nurseryId: "nursery_a" });
const parent = () =>
  callerFromAuthToken("parent_uid", { role: "parent", nurseryId: "nursery_a" });

const successFields = ["requestId", "modelUsed", "generationState", "output", "safetyInstructions"];

async function respond(input: {
  feature: string;
  prompt: string;
  ageBand: string;
  caller: ReturnType<typeof teacher>;
  output: string;
}) {
  const result = await handleGenerateAi({
    data: { feature: input.feature, prompt: input.prompt, ageBand: input.ageBand },
    caller: input.caller,
    appCheckPresent: true,
    secretPresent: true,
    createRequestId: () => "ai_req_screen-contract",
    generator: {
      async generate() {
        return { modelUsed: "gemini-3.8-flash", output: input.output };
      },
    },
  });
  return clientView(result);
}

test("each screen feature returns the parser fields and no caller identity", async () => {
  const cases = [
    {
      feature: "teacherCopilot",
      prompt: "Plan a fun counting lesson for circle time",
      ageBand: "3\u20134 years",
      caller: teacher(),
      output: sampleTeacherLesson("3\u20134 years"),
    },
    {
      feature: "activityGeneration",
      prompt: "Plan a cup tapping game",
      ageBand: "3\u20134 years",
      caller: parent(),
      output: sampleActivity("3\u20134 years"),
    },
    {
      feature: "storyGeneration",
      prompt: "Tell a gentle story for quiet play",
      ageBand: "4\u20135 years",
      caller: parent(),
      output: sampleStory("4\u20135 years"),
    },
    {
      feature: "parentCoaching",
      prompt: "How can I help at tidy-up time",
      ageBand: "3\u20134 years",
      caller: parent(),
      output: sampleParentGuidance("3\u20134 years"),
    },
  ];

  for (const item of cases) {
    const view = await respond(item);
    assert.equal(view.status, "success");
    if (view.status !== "success") continue;
    assert.deepEqual(Object.keys(view.body).sort(), [...successFields].sort());
    assert.equal(view.body.requestId, "ai_req_screen-contract");
    assert.equal(view.body.modelUsed, "gemini-3.8-flash");
    assert.equal(view.body.generationState, "completed");
    assert.equal(view.body.safetyInstructions, EDUCATIONAL_SAFETY_INSTRUCTIONS);
    const encoded = JSON.stringify(view.body);
    assert.equal(encoded.includes("teacher_uid"), false);
    assert.equal(encoded.includes("parent_uid"), false);
    assert.equal(encoded.includes("nursery_a"), false);
    assert.equal(Object.hasOwn(view.body, "prompt"), false);
  }
});

test("a server failure stays on the fixed parser fields", async () => {
  const view = await respond({
    feature: "teacherCopilot",
    prompt: "Plan a fun counting lesson for circle time",
    ageBand: "3\u20134 years",
    caller: teacher(),
    output: "not json",
  });
  assert.equal(view.status, "failure");
  if (view.status !== "failure") return;
  assert.deepEqual(Object.keys(view.details).sort(), ["reason", "requestId", "safetyInstructions"].sort());
  assert.equal(view.details.safetyInstructions, EDUCATIONAL_SAFETY_INSTRUCTIONS);
  assert.equal(JSON.stringify(view).includes("not json"), false);
});
