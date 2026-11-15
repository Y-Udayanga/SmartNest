import { randomUUID } from "node:crypto";

import {
  AI_FEATURES,
  type AiErrorCode,
  type AiFeature,
  MAX_OUTPUT_LENGTH,
  PROMPT_SUMMARY_LENGTH,
} from "./constants";
import type { VerifiedAiCaller } from "./contract";
import { containsSensitiveClaim } from "./parent_guidance";
import { estimateCostUnits, type UsageEvent, type UsageLedger, type UsageOutcome } from "./quota";
import { containsSensitiveMaterial } from "./safety";

/**
 * Owner-scoped `ai_results` records. The prompt body is not stored.
 * Publishing is a teacher approval of that teacher's own draft.
 */

const EMAIL = /[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i;
const PHONE = /\b\d{3}[-.\s]?\d{3}[-.\s]?\d{4}\b/;
const CLAIM = /\bdevelopmental delay\b|\bintelligence (?:score|quotient)\b|\biq\b/i;
const PUBLISHABLE: readonly AiFeature[] = ["teacherCopilot", "activityGeneration", "storyGeneration"];

export interface StoredAiResult {
  id: string;
  ownerUid: string;
  nurseryId: string;
  sourceFeature: AiFeature;
  promptSummary: string;
  output: string;
  modelUsed: string;
  generationState: "completed";
  reviewStatus: "unreviewed" | "approved";
  visibility: "draft" | "published";
  createdAtMs: number;
  updatedAtMs: number;
  requestId: string;
}

export interface AiResultStore {
  save(record: StoredAiResult): Promise<void>;
  list(ownerUid: string): Promise<readonly StoredAiResult[]>;
  get(id: string): Promise<StoredAiResult | null>;
  delete(id: string): Promise<void>;
}

export function promptSummary(prompt: string): string {
  const cleaned = prompt
    .replace(new RegExp(EMAIL.source, "gi"), "")
    .replace(new RegExp(PHONE.source, "g"), "")
    .replace(new RegExp(CLAIM.source, "gi"), "")
    .replace(/\s+/g, " ")
    .trim();
  if (cleaned.length < 8) return "Nursery request";
  return cleaned.slice(0, PROMPT_SUMMARY_LENGTH);
}

export function outputIsStorable(output: string): boolean {
  if (output.length === 0 || output.length > MAX_OUTPUT_LENGTH) return false;
  if (containsSensitiveMaterial(output)) return false;
  if (containsSensitiveClaim(output) || CLAIM.test(output)) return false;
  if (PHONE.test(output) || EMAIL.test(output)) return false;
  return true;
}

export function buildStoredResult(input: {
  ownerUid: string;
  nurseryId: string;
  sourceFeature: string;
  prompt: string;
  output: string;
  modelUsed: string;
  requestId: string;
  nowMs: number;
  createId?: () => string;
}): StoredAiResult | null {
  if (!isFeature(input.sourceFeature) || !outputIsStorable(input.output)) return null;
  const summary = promptSummary(input.prompt);
  return {
    id: (input.createId ?? (() => `ai_res_${randomUUID()}`))(),
    ownerUid: input.ownerUid,
    nurseryId: input.nurseryId,
    sourceFeature: input.sourceFeature,
    promptSummary: summary,
    output: input.output,
    modelUsed: input.modelUsed,
    generationState: "completed",
    reviewStatus: "unreviewed",
    visibility: "draft",
    createdAtMs: input.nowMs,
    updatedAtMs: input.nowMs,
    requestId: input.requestId,
  };
}

export function usageEvent(input: {
  requestId: string;
  caller: VerifiedAiCaller;
  sourceFeature: string;
  modelUsed: string;
  promptChars: number;
  outputChars: number;
  outcome: UsageOutcome;
  nowMs: number;
}): UsageEvent {
  return {
    requestId: input.requestId,
    ownerUid: input.caller.uid,
    nurseryId: input.caller.nurseryId ?? "",
    sourceFeature: input.sourceFeature,
    modelUsed: input.modelUsed,
    promptChars: input.promptChars,
    outputChars: input.outputChars,
    estimatedCostUnits: estimateCostUnits(input.modelUsed, input.promptChars, input.outputChars),
    outcome: input.outcome,
    createdAtMs: input.nowMs,
  };
}

export async function handleListAiResults(input: {
  data: unknown;
  caller: VerifiedAiCaller | null;
  appCheckPresent?: boolean;
  store: AiResultStore;
}): Promise<
  | { ok: true; results: StoredAiResult[] }
  | { ok: false; code: AiErrorCode; reason: string; message: string }
> {
  const gate = gateOwner(input.data, input.caller, input.appCheckPresent, new Set());
  if (!gate.ok) return gate;
  const rows = await input.store.list(gate.caller.uid);
  return {
    ok: true,
    results: rows
      .filter((row) => row.ownerUid === gate.caller.uid && row.nurseryId === gate.caller.nurseryId)
      .map(publicResult),
  };
}

export async function handleDeleteAiResult(input: {
  data: unknown;
  caller: VerifiedAiCaller | null;
  appCheckPresent?: boolean;
  store: AiResultStore;
}): Promise<{ ok: true } | { ok: false; code: AiErrorCode; reason: string; message: string }> {
  const gate = gateOwner(input.data, input.caller, input.appCheckPresent, new Set(["resultId"]));
  if (!gate.ok) return gate;
  const resultId = resultIdOf(input.data);
  if (resultId == null) return reject("invalid-argument", "invalid_result", "The result could not be found.");
  const current = await input.store.get(resultId);
  if (current == null || current.ownerUid !== gate.caller.uid || current.nurseryId !== gate.caller.nurseryId) {
    return reject("permission-denied", "result_unavailable", "The result could not be found.");
  }
  if (current.visibility !== "draft") {
    return reject("failed-precondition", "published_locked", "A published result cannot be deleted here.");
  }
  await input.store.delete(resultId);
  return { ok: true };
}

export async function handleApproveAiResult(input: {
  data: unknown;
  caller: VerifiedAiCaller | null;
  appCheckPresent?: boolean;
  store: AiResultStore;
  nowMs?: number;
}): Promise<
  | { ok: true; result: StoredAiResult }
  | { ok: false; code: AiErrorCode; reason: string; message: string }
> {
  const gate = gateOwner(input.data, input.caller, input.appCheckPresent, new Set(["resultId"]));
  if (!gate.ok) return gate;
  if (gate.caller.role !== "teacher") {
    return reject("permission-denied", "teacher_only", "Only a teacher can approve publishing.");
  }
  const resultId = resultIdOf(input.data);
  if (resultId == null) return reject("invalid-argument", "invalid_result", "The result could not be found.");
  const current = await input.store.get(resultId);
  if (current == null || current.ownerUid !== gate.caller.uid || current.nurseryId !== gate.caller.nurseryId) {
    return reject("permission-denied", "result_unavailable", "The result could not be found.");
  }
  if (!PUBLISHABLE.includes(current.sourceFeature) || !outputIsStorable(current.output)) {
    return reject("failed-precondition", "publish_refused", "This result cannot be published.");
  }
  const approved: StoredAiResult = {
    ...publicResult(current),
    reviewStatus: "approved",
    visibility: "published",
    updatedAtMs: input.nowMs ?? current.updatedAtMs,
  };
  await input.store.save(approved);
  return { ok: true, result: approved };
}

export async function handleCancelAiRequest(input: {
  data: unknown;
  caller: VerifiedAiCaller | null;
  appCheckPresent?: boolean;
  cancellation: { cancel(requestId: string, uid: string): boolean };
}): Promise<{ ok: true } | { ok: false; code: AiErrorCode; reason: string; message: string }> {
  const gate = gateOwner(input.data, input.caller, input.appCheckPresent, new Set(["requestId"]));
  if (!gate.ok) return gate;
  const requestId = isRecord(input.data) ? input.data.requestId : null;
  if (typeof requestId !== "string" || !/^ai_req_[A-Za-z0-9-]{8,80}$/.test(requestId)) {
    return reject("invalid-argument", "invalid_request", "That request could not be cancelled.");
  }
  if (!input.cancellation.cancel(requestId, gate.caller.uid)) {
    return reject("permission-denied", "request_unavailable", "That request could not be cancelled.");
  }
  return { ok: true };
}

export function recordUsage(ledger: UsageLedger | undefined, event: UsageEvent): void {
  ledger?.record(event);
}

export async function aiResultStoreFromAdmin(): Promise<AiResultStore | null> {
  try {
    const admin = (await import("firebase-admin")) as {
      apps?: readonly unknown[];
      firestore?: () => {
        collection: (name: string) => {
          doc: (id: string) => {
            get: () => Promise<{ exists: boolean; data: () => Record<string, unknown> | undefined }>;
            set: (data: Record<string, unknown>) => Promise<void>;
            delete: () => Promise<void>;
          };
          where: (field: string, op: string, value: string) => {
            get: () => Promise<{ docs: ReadonlyArray<{ id: string; data: () => Record<string, unknown> }> }>;
          };
        };
      };
    };
    if (!admin.apps || admin.apps.length === 0 || typeof admin.firestore !== "function") return null;
    const db = admin.firestore();
    return {
      async save(record) {
        await db.collection("ai_results").doc(record.id).set(publicResult(record) as unknown as Record<string, unknown>);
      },
      async list(ownerUid) {
        const snap = await db.collection("ai_results").where("ownerUid", "==", ownerUid).get();
        return snap.docs.map((doc) => readResult(doc.id, doc.data())).filter((row): row is StoredAiResult => row != null);
      },
      async get(id) {
        const snap = await db.collection("ai_results").doc(id).get();
        if (!snap.exists) return null;
        return readResult(id, snap.data());
      },
      async delete(id) {
        await db.collection("ai_results").doc(id).delete();
      },
    };
  } catch {
    return null;
  }
}

function publicResult(record: StoredAiResult): StoredAiResult {
  return {
    id: record.id,
    ownerUid: record.ownerUid,
    nurseryId: record.nurseryId,
    sourceFeature: record.sourceFeature,
    promptSummary: record.promptSummary,
    output: record.output,
    modelUsed: record.modelUsed,
    generationState: "completed",
    reviewStatus: record.reviewStatus,
    visibility: record.visibility,
    createdAtMs: record.createdAtMs,
    updatedAtMs: record.updatedAtMs,
    requestId: record.requestId,
  };
}

function readResult(id: string, data: Record<string, unknown> | undefined): StoredAiResult | null {
  if (data == null || !isFeature(data.sourceFeature)) return null;
  if (typeof data.output !== "string" || !outputIsStorable(data.output)) return null;
  return {
    id,
    ownerUid: text(data.ownerUid),
    nurseryId: text(data.nurseryId),
    sourceFeature: data.sourceFeature,
    promptSummary: text(data.promptSummary).slice(0, PROMPT_SUMMARY_LENGTH),
    output: data.output,
    modelUsed: text(data.modelUsed),
    generationState: "completed",
    reviewStatus: data.reviewStatus === "approved" ? "approved" : "unreviewed",
    visibility: data.visibility === "published" ? "published" : "draft",
    createdAtMs: typeof data.createdAtMs === "number" ? data.createdAtMs : 0,
    updatedAtMs: typeof data.updatedAtMs === "number" ? data.updatedAtMs : 0,
    requestId: text(data.requestId),
  };
}

function gateOwner(
  data: unknown,
  caller: VerifiedAiCaller | null,
  appCheckPresent: boolean | undefined,
  allowed: Set<string>,
): { ok: true; caller: VerifiedAiCaller } | { ok: false; code: AiErrorCode; reason: string; message: string } {
  if (!isRecord(data) || Object.keys(data).some((key) => !allowed.has(key))) {
    return reject("invalid-argument", "unexpected_field", "The request includes a field the assistant does not accept.");
  }
  if (caller == null || caller.uid.trim().length === 0) {
    return reject("unauthenticated", "unauthenticated", "Sign in is required.");
  }
  if (caller.nurseryId == null || caller.nurseryId.trim().length === 0) {
    return reject("permission-denied", "missing_tenant", "The signed-in account is missing a nursery assignment.");
  }
  if (appCheckPresent !== true) {
    return reject("unauthenticated", "app_check_required", "The app could not be verified.");
  }
  return { ok: true, caller };
}

function resultIdOf(data: unknown): string | null {
  if (!isRecord(data)) return null;
  const resultId = data.resultId;
  if (typeof resultId !== "string" || !/^ai_res_[A-Za-z0-9-]{8,80}$/.test(resultId)) return null;
  return resultId;
}

function isFeature(value: unknown): value is AiFeature {
  return typeof value === "string" && (AI_FEATURES as readonly string[]).includes(value);
}

function reject(code: AiErrorCode, reason: string, message: string) {
  return { ok: false as const, code, reason, message };
}

function text(value: unknown): string {
  return typeof value === "string" ? value : "";
}

function isRecord(value: unknown): value is Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return false;
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}
