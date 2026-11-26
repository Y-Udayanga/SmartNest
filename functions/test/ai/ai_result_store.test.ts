import assert from "node:assert/strict";
import test from "node:test";

import {
  handleApproveAiResult,
  handleCancelAiRequest,
  handleDeleteAiResult,
  handleListAiResults,
  promptSummary,
  type AiResultStore,
  type StoredAiResult,
} from "../../src/modules/ai/ai_result_store";
import { callerFromAuthToken } from "../../src/modules/ai/contract";
import { handleGenerateAi } from "../../src/modules/ai/generate_handler";
import { sampleTeacherLesson } from "../../src/modules/ai/lesson_plan";
import { MemoryAiBudget, MemoryAiQuota, MemoryCancellation, MemoryUsageLedger } from "../../src/modules/ai/quota";

const teacher = (uid = "teacher_uid", nurseryId = "nursery_a") =>
  callerFromAuthToken(uid, { role: "teacher", nurseryId });

const parent = () => callerFromAuthToken("parent_uid", { role: "parent", nurseryId: "nursery_a" });

const tail = "UNIQUE-TAIL-77";
const prompt = `Plan a counting game for circle time with large cups and a tidy song. ${tail} ${"again ".repeat(12)}`.trim();

function memoryStore() {
  const saved: StoredAiResult[] = [];
  const store: AiResultStore = {
    async save(record) {
      const index = saved.findIndex((item) => item.id === record.id);
      if (index >= 0) saved[index] = record;
      else saved.push(record);
    },
    async list() {
      return saved;
    },
    async get(id) {
      return saved.find((item) => item.id === id) ?? null;
    },
    async delete(id) {
      const index = saved.findIndex((item) => item.id === id);
      if (index >= 0) saved.splice(index, 1);
    },
  };
  return { saved, store };
}

function generator(output: string, onCall?: () => void) {
  let calls = 0;
  return {
    calls: () => calls,
    async generate() {
      calls += 1;
      onCall?.();
      return { modelUsed: "gemini-3.8-flash", output };
    },
  };
}

test("a saved result keeps a short summary and the usage record omits the prompt", async () => {
  const { saved, store } = memoryStore();
  const usage = new MemoryUsageLedger();
  const summary = promptSummary(`Mail parent@example.com about a developmental delay and IQ 120. ${prompt}`);
  assert.equal(summary.includes("parent@example.com"), false);
  assert.equal(summary.includes("developmental delay"), false);
  assert.equal(summary.includes("IQ"), false);
  assert.ok(summary.length <= 80);

  const created = await handleGenerateAi({
    data: { feature: "teacherCopilot", prompt, ageBand: "3\u20134 years" },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: generator(sampleTeacherLesson("3\u20134 years")),
    results: store,
    usage,
    nowMs: 1_700_000_000_000,
    createResultId: () => "ai_res_testdraft1",
  });
  assert.equal(created.ok, true);
  assert.equal(saved.length, 1);
  assert.equal(saved[0]?.ownerUid, "teacher_uid");
  assert.equal(saved[0]?.sourceFeature, "teacherCopilot");
  assert.equal(saved[0]?.modelUsed, "gemini-3.8-flash");
  assert.equal(saved[0]?.visibility, "draft");
  assert.equal(saved[0]?.reviewStatus, "unreviewed");
  assert.ok((saved[0]?.promptSummary.length ?? 0) <= 80);
  assert.equal(saved[0]?.promptSummary.includes(tail), false);
  assert.equal(Object.hasOwn(saved[0] ?? {}, "prompt"), false);
  const recorded = usage.forOwner("teacher_uid");
  assert.equal(recorded.length, 1);
  assert.equal(recorded[0]?.outcome, "completed");
  assert.equal(recorded[0]?.promptChars, prompt.length);
  assert.equal(Object.keys(recorded[0] ?? {}).includes("prompt"), false);
  assert.equal(JSON.stringify(recorded).includes(tail), false);

  const other = await handleGenerateAi({
    data: { feature: "teacherCopilot", prompt: "Plan a second counting game", ageBand: "3\u20134 years" },
    caller: teacher("other_teacher"),
    appCheckPresent: true,
    secretPresent: true,
    generator: generator(sampleTeacherLesson("3\u20134 years")),
    results: store,
    nowMs: 1_700_000_000_100,
    createResultId: () => "ai_res_otherdraft",
  });
  assert.equal(other.ok, true);
  const listed = await handleListAiResults({
    data: {},
    caller: teacher(),
    appCheckPresent: true,
    store,
  });
  assert.equal(listed.ok, true);
  if (listed.ok) {
    assert.deepEqual(listed.results.map((item) => item.id), ["ai_res_testdraft1"]);
    assert.equal(JSON.stringify(listed.results).includes(tail), false);
  }
});

test("only the owner can delete a draft, and a teacher approves publishing", async () => {
  const { saved, store } = memoryStore();
  await handleGenerateAi({
    data: { feature: "teacherCopilot", prompt: "Plan a counting game for circle time", ageBand: "3\u20134 years" },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: generator(sampleTeacherLesson("3\u20134 years")),
    results: store,
    createResultId: () => "ai_res_testdraft1",
  });

  const forged = await handleDeleteAiResult({
    data: { resultId: "ai_res_testdraft1", ownerUid: "teacher_uid", role: "admin" },
    caller: teacher("other_teacher"),
    appCheckPresent: true,
    store,
  });
  assert.equal(forged.ok, false);
  if (!forged.ok) assert.equal(forged.reason, "unexpected_field");

  const stranger = await handleDeleteAiResult({
    data: { resultId: "ai_res_testdraft1" },
    caller: teacher("other_teacher"),
    appCheckPresent: true,
    store,
  });
  assert.equal(stranger.ok, false);
  if (!stranger.ok) assert.equal(stranger.reason, "result_unavailable");
  assert.equal(saved.length, 1);

  const parentApprove = await handleApproveAiResult({
    data: { resultId: "ai_res_testdraft1" },
    caller: parent(),
    appCheckPresent: true,
    store,
  });
  assert.equal(parentApprove.ok, false);
  if (!parentApprove.ok) assert.equal(parentApprove.reason, "teacher_only");

  const otherTeacher = await handleApproveAiResult({
    data: { resultId: "ai_res_testdraft1" },
    caller: teacher("other_teacher"),
    appCheckPresent: true,
    store,
  });
  assert.equal(otherTeacher.ok, false);
  if (!otherTeacher.ok) assert.equal(otherTeacher.reason, "result_unavailable");

  const approved = await handleApproveAiResult({
    data: { resultId: "ai_res_testdraft1" },
    caller: teacher(),
    appCheckPresent: true,
    store,
    nowMs: 50,
  });
  assert.equal(approved.ok, true);
  if (approved.ok) {
    assert.equal(approved.result.visibility, "published");
    assert.equal(approved.result.reviewStatus, "approved");
    assert.equal(approved.result.ownerUid, "teacher_uid");
  }

  const locked = await handleDeleteAiResult({
    data: { resultId: "ai_res_testdraft1" },
    caller: teacher(),
    appCheckPresent: true,
    store,
  });
  assert.equal(locked.ok, false);
  if (!locked.ok) assert.equal(locked.reason, "published_locked");
});

test("daily quota, output budget, cancellation, and sensitive output do not keep the text", async () => {
  const daily = new MemoryAiBudget(1, 80_000);
  const first = generator(sampleTeacherLesson("3\u20134 years"));
  const once = await handleGenerateAi({
    data: { feature: "teacherCopilot", prompt: "Plan a counting game for circle time", ageBand: "3\u20134 years" },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: first,
    budget: daily,
    quota: new MemoryAiQuota(8, 60_000),
  });
  assert.equal(once.ok, true);
  const blocked = await handleGenerateAi({
    data: { feature: "teacherCopilot", prompt: "Plan another counting game", ageBand: "3\u20134 years" },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: first,
    budget: daily,
    quota: new MemoryAiQuota(8, 60_000),
  });
  assert.equal(blocked.ok, false);
  if (!blocked.ok) assert.equal(blocked.reason, "daily_quota");
  assert.equal(first.calls(), 1);

  const tight = generator(sampleTeacherLesson("3\u20134 years"));
  const sized = await handleGenerateAi({
    data: { feature: "teacherCopilot", prompt: "Plan a counting game for circle time", ageBand: "3\u20134 years" },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    generator: tight,
    budget: new MemoryAiBudget(10, 100),
  });
  assert.equal(sized.ok, false);
  if (!sized.ok) assert.equal(sized.reason, "output_budget");
  assert.equal(tight.calls(), 0);

  const cancellation = new MemoryCancellation();
  const requestId = "ai_req_fixed-cancel";
  cancellation.register(requestId, "teacher_uid");
  cancellation.cancel(requestId, "teacher_uid");
  let earlyCalls = 0;
  const early = await handleGenerateAi({
    data: { feature: "teacherCopilot", prompt, ageBand: "3\u20134 years" },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    cancellation,
    createRequestId: () => requestId,
    generator: {
      async generate() {
        earlyCalls += 1;
        return { modelUsed: "gemini-3.8-flash", output: sampleTeacherLesson("3\u20134 years") };
      },
    },
  });
  assert.equal(early.ok, false);
  assert.equal(earlyCalls, 0);
  if (!early.ok) {
    assert.equal(early.reason, "cancelled");
    assert.equal(JSON.stringify(early).includes(tail), false);
  }

  const { saved, store } = memoryStore();
  const usage = new MemoryUsageLedger();
  const running = new MemoryCancellation();
  const mid = await handleGenerateAi({
    data: { feature: "teacherCopilot", prompt, ageBand: "3\u20134 years" },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    cancellation: running,
    results: store,
    usage,
    generator: {
      async generate(input) {
        running.cancel(input.requestId, "teacher_uid");
        return { modelUsed: "gemini-3.8-flash", output: `secret draft ${tail}` };
      },
    },
  });
  assert.equal(mid.ok, false);
  assert.equal(saved.length, 0);
  if (!mid.ok) assert.equal(mid.reason, "cancelled");
  assert.equal(JSON.stringify(mid).includes(tail), false);
  assert.equal(JSON.stringify(usage.forOwner("teacher_uid")).includes(tail), false);

  const stranger = await handleCancelAiRequest({
    data: { requestId: "ai_req_fixed-cancel", role: "admin" },
    caller: teacher("other_teacher"),
    appCheckPresent: true,
    cancellation,
  });
  assert.equal(stranger.ok, false);
  if (!stranger.ok) assert.equal(stranger.reason, "unexpected_field");

  const filteredUsage = new MemoryUsageLedger();
  const filteredStore = memoryStore();
  const filtered = await handleGenerateAi({
    data: { feature: "teacherCopilot", prompt: "Plan a counting game for circle time", ageBand: "3\u20134 years" },
    caller: teacher(),
    appCheckPresent: true,
    secretPresent: true,
    results: filteredStore.store,
    usage: filteredUsage,
    generator: {
      async generate() {
        return {
          modelUsed: "gemini-3.8-flash",
          output: "This child has a developmental delay and IQ 120.",
        };
      },
    },
  });
  assert.equal(filtered.ok, false);
  assert.equal(filteredStore.saved.length, 0);
  if (!filtered.ok) {
    assert.equal(filtered.reason, "sensitive_output");
    const body = JSON.stringify(filtered);
    assert.equal(body.includes("developmental delay"), false);
    assert.equal(body.includes("IQ"), false);
  }
  const filteredEvent = filteredUsage.forOwner("teacher_uid")[0];
  assert.equal(filteredEvent?.outcome, "filtered");
  assert.equal(JSON.stringify(filteredUsage.forOwner("teacher_uid")).includes("developmental delay"), false);
});
