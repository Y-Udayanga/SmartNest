import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const moduleDir = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  "../../src/modules/ai",
);

function source(name: string): string {
  return readFileSync(path.join(moduleDir, name), "utf8");
}

test("Vertex generation uses runtime ADC and retains App Check enforcement", () => {
  const secret = source("gemini_secret.ts");
  const constants = source("constants.ts");
  const callable = source("generate_callable.ts");
  const handler = source("generate_handler.ts");
  const client = source("gemini_client.ts");
  const safety = source("safety.ts");
  const combined = [
    secret,
    constants,
    callable,
    handler,
    client,
    safety,
    source("contract.ts"),
    source("quota.ts"),
    source("model_fallback.ts"),
    source("lesson_plan.ts"),
    source("lesson_draft.ts"),
    source("save_lesson_draft_callable.ts"),
    source("activity_story.ts"),
    source("parent_guidance.ts"),
    source("observation_summary.ts"),
    source("summarize_observation_callable.ts"),
    source("ai_result_store.ts"),
    source("ai_result_callable.ts"),
  ].join("\n");

  assert.match(secret, /defineSecret\(GEMINI_SECRET_NAME\)/);
  assert.match(constants, /GEMINI_API_KEY/);
  assert.match(callable, /createGoogleVertexGenerator/);
  assert.equal(callable.includes("geminiApiKey"), false);
  assert.match(source("vertex_client.ts"), /vertexai: true/);
  assert.match(callable, /enforceAppCheck:\s*true/);
  assert.match(source("vertex_client.ts"), /location: 'global'/);
  assert.match(client, /@google\/genai/);
  assert.match(client, /new loaded\.GoogleGenAI\(\{ apiKey: trimmed \}\)/);
  assert.match(secret, /functions\/\.secret\.local/);
  assert.equal(combined.includes("console."), false);
  assert.equal(combined.includes("--dart-define"), false);
  assert.equal(combined.includes("fromEnvironment"), false);
  assert.equal(combined.includes("google_generative_ai"), false);
  assert.equal(combined.includes("gemini-1.5-flash"), false);
  assert.equal(/AIza[0-9A-Za-z_-]{10,}/.test(combined), false);
  assert.equal(/AQ\.[0-9A-Za-z_-]{10,}/.test(combined), false);
});

test("the callable does not read role or tenant from the request body", () => {
  const callable = source("generate_callable.ts");
  assert.match(callable, /callerFromAuthToken\(request\.auth\?\.uid/);
  assert.equal(callable.includes("request.data.role"), false);
  assert.equal(callable.includes("request.data.nurseryId"), false);
  assert.equal(callable.includes("request.data.studentId"), false);
});
