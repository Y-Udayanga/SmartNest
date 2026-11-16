import assert from "node:assert/strict";
import test from "node:test";

import { APPROVED_MODELS } from "../../src/modules/ai/constants";
import { callerFromAuthToken } from "../../src/modules/ai/contract";
import { handleGenerateAi } from "../../src/modules/ai/generate_handler";
import { sampleTeacherLesson } from "../../src/modules/ai/lesson_plan";
import {
  backoffDelayMs,
  createFallbackGenerator,
  FallbackStopped,
  modelsForGenerateContent,
  ModelCircuitBreaker,
  selectCandidates,
  type ModelInvoker,
} from "../../src/modules/ai/model_fallback";
import { buildModelSystemInstruction } from "../../src/modules/ai/safety";

const CHAIN = [...APPROVED_MODELS];

test("the candidate order matches the team chain", () => {
  assert.deepEqual(CHAIN, [
    "gemini-2.5-flash",
    "gemini-3.1-flash-lite-preview",
    "gemini-3.8-flash",
    "gemini-3.6-flash",
    "gemini-3.7-flash",
    "gemini-3.5-flash",
    "gemini-3.5-flash-lite",
    "gemini-2.5-flash-lite",
    "gemini-3-flash-preview",
    "gemini-3.1-flash-lite",
  ]);
  assert.equal(CHAIN.includes("gemini-3-flash"), false);
});

test("catalog intersection keeps order and drops models the key cannot call", () => {
  const selected = selectCandidates(CHAIN, [
    "models/gemini-3.1-flash-lite",
    "gemini-3.1-flash-lite-preview",
    "gemini-2.0-flash",
    "gemini-3.1-flash-lite-preview",
  ]);
  assert.deepEqual(selected, ["gemini-3.1-flash-lite-preview", "gemini-3.1-flash-lite"]);
});

test("generateContent support is required before a listed model is usable", () => {
  const usable = modelsForGenerateContent([
    { name: "models/gemini-3.8-flash", supportedActions: ["embedContent"] },
    { name: "models/gemini-3.6-flash", supportedGenerationMethods: ["generateContent"] },
    { name: "models/gemini-3.7-flash" },
  ]);
  assert.deepEqual(usable, ["gemini-3.6-flash"]);
});

function scripted(options: {
  available: readonly string[];
  onModel: (model: string) => "ok" | Record<string, unknown>;
  budgets?: Record<string, number>;
  breaker?: ModelCircuitBreaker;
  random?: () => number;
  catalogError?: unknown;
}) {
  const calls: string[] = [];
  let time = 0;
  const sleeps: number[] = [];
  const breaker = options.breaker ?? new ModelCircuitBreaker(3, 60_000);
  const generator = createFallbackGenerator({
    chain: CHAIN,
    breaker,
    random: options.random ?? (() => 0),
    budgets: {
      baseBackoffMs: 100,
      maxBackoffMs: 800,
      jitterRatio: 0,
      maxTotalLatencyMs: 10_000,
      maxGenerationCalls: 8,
      ...options.budgets,
    },
    clock: {
      now: () => time,
      sleep: async (ms: number) => {
        sleeps.push(ms);
        time += ms;
      },
    },
    catalog: {
      async listGenerateContentModels() {
        if (options.catalogError) throw options.catalogError;
        return options.available;
      },
    },
    caller: {
      async generate(model) {
        calls.push(model);
        const step = options.onModel(model);
        if (step === "ok") return `draft from ${model}`;
        throw step;
      },
    },
  });
  return { generator, calls, sleeps, breaker };
}

const input = {
  feature: "fallbackProbe",
  prompt: "Plan a counting game",
  ageBand: "3–4 years",
  requestId: "ai_req_fallback",
  model: "gemini-2.5-flash",
  systemInstruction: "safety",
};

test("429 falls back and reports the model that answered", async () => {
  const run = scripted({
    available: CHAIN,
    onModel: (model) => (model === "gemini-2.5-flash" ? { status: 429, message: "rate limit" } : "ok"),
  });
  const result = await run.generator.generate(input);
  assert.deepEqual(run.calls, ["gemini-2.5-flash", "gemini-3.1-flash-lite-preview"]);
  assert.equal(result.modelUsed, "gemini-3.1-flash-lite-preview");
  assert.equal(result.output, "draft from gemini-3.1-flash-lite-preview");
  assert.deepEqual(run.sleeps, [100]);
});

test("401 stops the chain", async () => {
  const run = scripted({
    available: CHAIN,
    onModel: () => ({ status: 401, message: "invalid api key AQ.should-not-leak" }),
  });
  await assert.rejects(run.generator.generate(input), (error: unknown) => {
    assert.ok(error instanceof FallbackStopped);
    assert.equal(error.reason, "auth");
    assert.equal(JSON.stringify(error).includes("should-not-leak"), false);
    return true;
  });
  assert.deepEqual(run.calls, ["gemini-2.5-flash"]);
});

test("404 skips the missing model", async () => {
  const run = scripted({
    available: CHAIN,
    onModel: (model) => (model === "gemini-2.5-flash" ? { status: 404, message: "model not found" } : "ok"),
  });
  const result = await run.generator.generate(input);
  assert.deepEqual(run.calls, ["gemini-2.5-flash", "gemini-3.1-flash-lite-preview"]);
  assert.equal(result.modelUsed, "gemini-3.1-flash-lite-preview");
});

test("timeouts fall back to the next verified model", async () => {
  const run = scripted({
    available: CHAIN,
    onModel: (model) => (model === "gemini-2.5-flash" ? { code: "ETIMEDOUT", message: "timed out" } : "ok"),
  });
  const result = await run.generator.generate(input);
  assert.equal(result.modelUsed, "gemini-3.1-flash-lite-preview");
  assert.deepEqual(run.calls, ["gemini-2.5-flash", "gemini-3.1-flash-lite-preview"]);
});

test("exhaustion does not name a model that failed", async () => {
  const run = scripted({
    available: CHAIN,
    onModel: () => ({ status: 503, message: "unavailable" }),
  });
  await assert.rejects(run.generator.generate(input), (error: unknown) => {
    assert.ok(error instanceof FallbackStopped);
    assert.equal(error.reason, "exhausted");
    assert.equal("modelUsed" in error, false);
    return true;
  });
  assert.equal(run.calls.length, 8);
  assert.deepEqual(run.sleeps, [100, 200, 400, 800, 800, 800, 800, 800]);
});

test("unsafe content, bad requests, and permission errors do not continue", async () => {
  const cases = [
    { status: 400, message: "blocked by safety", reason: "unsafe" },
    { status: 400, message: "invalid argument", reason: "bad_content" },
    { status: 403, message: "permission denied", reason: "permission" },
  ];
  for (const entry of cases) {
    const run = scripted({
      available: CHAIN,
      onModel: () => ({ status: entry.status, message: entry.message }),
    });
    await assert.rejects(run.generator.generate(input), (error: unknown) => {
      assert.ok(error instanceof FallbackStopped);
      assert.equal(error.reason, entry.reason);
      return true;
    });
    assert.deepEqual(run.calls, ["gemini-2.5-flash"]);
  }
});

test("a model absent from the key catalog is never called", async () => {
  const available = CHAIN.filter((model) => model !== "gemini-2.5-flash-lite");
  const run = scripted({
    available,
    onModel: (model) => (model === "gemini-3-flash-preview" ? "ok" : { status: 429 }),
  });
  const result = await run.generator.generate(input);
  assert.equal(result.modelUsed, "gemini-3-flash-preview");
  assert.equal(run.calls.includes("gemini-2.5-flash-lite"), false);
  assert.equal(run.calls.at(-1), "gemini-3-flash-preview");
});

test("latency and call budgets stop the chain", async () => {
  const latency = scripted({
    available: CHAIN,
    budgets: { maxTotalLatencyMs: 50, baseBackoffMs: 100 },
    onModel: () => ({ status: 429 }),
  });
  await assert.rejects(latency.generator.generate(input), (error: unknown) => {
    assert.ok(error instanceof FallbackStopped);
    assert.equal(error.reason, "exhausted");
    return true;
  });
  assert.deepEqual(latency.calls, ["gemini-2.5-flash"]);

  const calls = scripted({
    available: CHAIN,
    budgets: { maxGenerationCalls: 1 },
    onModel: () => ({ status: 500 }),
  });
  await assert.rejects(calls.generator.generate(input));
  assert.deepEqual(calls.calls, ["gemini-2.5-flash"]);
});

test("the circuit breaker skips a model that keeps failing", async () => {
  const breaker = new ModelCircuitBreaker(1, 60_000);
  const first = scripted({
    available: CHAIN,
    breaker,
    onModel: (model) => (model === "gemini-2.5-flash" ? { status: 429 } : "ok"),
  });
  const firstResult = await first.generator.generate(input);
  assert.equal(firstResult.modelUsed, "gemini-3.1-flash-lite-preview");

  const secondCalls: string[] = [];
  const second = createFallbackGenerator({
    chain: CHAIN,
    breaker,
    random: () => 0,
    budgets: {
      baseBackoffMs: 0,
      maxBackoffMs: 0,
      jitterRatio: 0,
      maxTotalLatencyMs: 1_000,
      maxGenerationCalls: 8,
    },
    clock: { now: () => 10, sleep: async () => undefined },
    catalog: { async listGenerateContentModels() { return CHAIN; } },
    caller: {
      async generate(model) {
        secondCalls.push(model);
        return `draft from ${model}`;
      },
    },
  });
  const secondResult = await second.generate(input);
  assert.deepEqual(secondCalls, ["gemini-3.1-flash-lite-preview"]);
  assert.equal(secondResult.modelUsed, "gemini-3.1-flash-lite-preview");
});

test("backoff grows and jitter stays inside the exponential window", () => {
  const budgets = { baseBackoffMs: 100, maxBackoffMs: 1_000, jitterRatio: 0 };
  assert.equal(backoffDelayMs(0, () => 0, budgets), 100);
  assert.equal(backoffDelayMs(1, () => 0, budgets), 200);
  assert.equal(backoffDelayMs(2, () => 0, budgets), 400);
  const jittered = { ...budgets, jitterRatio: 1 };
  assert.equal(backoffDelayMs(1, () => 0, jittered), 0);
  assert.equal(backoffDelayMs(1, () => 1, jittered), 200);
});

test("an authentication failure while listing models does not generate", async () => {
  const run = scripted({
    available: CHAIN,
    catalogError: { status: 401, message: "api key not valid" },
    onModel: () => "ok",
  });
  await assert.rejects(run.generator.generate(input), (error: unknown) => {
    assert.ok(error instanceof FallbackStopped);
    assert.equal(error.reason, "auth");
    return true;
  });
  assert.deepEqual(run.calls, []);
});

test("the handler reports the fallback model rather than the first candidate", async () => {
  const calls: string[] = [];
  const caller: ModelInvoker = {
    async generate(model) {
      calls.push(model);
      if (model === "gemini-2.5-flash") throw { status: 429 };
      return sampleTeacherLesson("3–4 years");
    },
  };
  const generator = createFallbackGenerator({
    chain: CHAIN,
    random: () => 0,
    budgets: {
      baseBackoffMs: 0,
      maxBackoffMs: 0,
      jitterRatio: 0,
      maxTotalLatencyMs: 1_000,
      maxGenerationCalls: 8,
    },
    clock: { now: () => 0, sleep: async () => undefined },
    catalog: { async listGenerateContentModels() { return CHAIN; } },
    caller,
  });
  const result = await handleGenerateAi({
    data: {
      feature: "teacherCopilot",
      prompt: "Plan a counting game",
      ageBand: "3–4 years",
    },
    caller: callerFromAuthToken("teacher_uid", { role: "teacher", nurseryId: "nursery_a" }),
    appCheckPresent: true,
    secretPresent: true,
    generator,
    createRequestId: () => "ai_req_fallback",
  });
  assert.equal(result.ok, true);
  if (result.ok) {
    assert.equal(result.response.modelUsed, "gemini-3.1-flash-lite-preview");
    assert.notEqual(result.response.modelUsed, "gemini-2.5-flash");
    assert.equal(result.response.output, sampleTeacherLesson("3–4 years"));
    assert.equal(result.response.safetyInstructions.length > 0, true);
  }
  assert.deepEqual(calls, ["gemini-2.5-flash", "gemini-3.1-flash-lite-preview"]);
  assert.equal(buildModelSystemInstruction().includes("nursery"), true);
});

 test("402 billing stops without retries or a fabricated answer", async () => {
  const run = scripted({available: CHAIN, onModel: () => ({status: 402, message: "Your prepayment credits are depleted."})});
  await assert.rejects(run.generator.generate(input), (error: unknown) => {
    assert.ok(error instanceof FallbackStopped);
    assert.equal(error.reason, "billing");
    return true;
  });
  assert.deepEqual(run.calls, [CHAIN[0]]);
  assert.deepEqual(run.sleeps, []);
  const result = await handleGenerateAi({data: {feature: "adminInsights", prompt: "Summarize current totals: 0 students, 0 staff", ageBand: "3–5 years"}, caller: callerFromAuthToken("admin_uid", {role:"admin",nurseryId:"nursery_a"}), appCheckPresent:true,secretPresent:true,generator:run.generator,createRequestId:()=>"billing_probe"});
  assert.equal(result.ok, false);
  if (!result.ok) { assert.equal(result.reason, "provider_billing"); assert.equal(result.code,"failed-precondition"); }
});
 test("nursery insights require an administrator claim", async () => {
  for (const role of ["parent", "teacher", "admin"]) {
    let generated = false;
    const result = await handleGenerateAi({data:{feature:"adminInsights",prompt:"Summarize current totals: 0 students, 0 staff",ageBand:"3–5 years"},caller:callerFromAuthToken("uid",{role,nurseryId:"nursery_a"}),appCheckPresent:true,secretPresent:true,createRequestId:()=>"admin_probe",generator:{async generate(input){generated=true;assert.match(input.systemInstruction,/never invent/i);return {modelUsed:CHAIN[0],output:"## Overview\nThere are no student records in the supplied totals."};}}});
    assert.equal(generated, role === "admin");
    assert.equal(result.ok, role === "admin");
  }
});
