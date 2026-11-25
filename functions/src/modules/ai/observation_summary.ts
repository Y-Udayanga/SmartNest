import { randomUUID } from "node:crypto";

import type { AiErrorCode } from "./constants";
import type { VerifiedAiCaller } from "./contract";
import type { AiGenerator } from "./generate_handler";
import { containsSensitiveClaim, parentFailureMessage } from "./parent_guidance";

/**
 * Observation summaries use only excerpts the server has already authorized
 * and a teacher has approved. The result stays unpublished until that teacher
 * approves the summary and then publishes it.
 */

export interface ApprovedExcerpt {
  id: string;
  nurseryId: string;
  classroomId: string;
  studentId: string;
  teacherUid: string;
  text: string;
  authorized: boolean;
  approved: boolean;
}

export interface ExcerptDirectory {
  load(ids: readonly string[]): Promise<readonly ApprovedExcerpt[]>;
}

export interface ObservationSummary {
  id: string;
  nurseryId: string;
  authorUid: string;
  studentId: string;
  classroomId: string;
  excerptIds: string[];
  summary: string;
  limitations: string;
  approvedByTeacher: boolean;
  publishedToParents: boolean;
  parentUids: string[];
}

export interface SummaryStore {
  save(record: ObservationSummary): Promise<void>;
  get(id: string): Promise<ObservationSummary | null>;
}

export interface ParentLinkDirectory {
  parentUidsFor(studentId: string, nurseryId: string): Promise<readonly string[]>;
}

const SUMMARY_FIELDS = ["summary", "sourceExcerptIds", "limitations"] as const;
const PHONE = /\b\d{3}[-.\s]?\d{3}[-.\s]?\d{4}\b/;
const EMAIL = /[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/i;

export function redactExcerpt(text: string): { text: string; removed: boolean } {
  const cleaned = text
    .replace(PHONE, "")
    .replace(EMAIL, "")
    .replace(/\bdevelopmental delay\b/gi, "")
    .replace(/\bintelligence (?:score|quotient)\b/gi, "")
    .replace(/\biq\b[^.]*/gi, "")
    .replace(/\b(?:diagnos\w*|disorder|adhd|autism|allergy|allergies|medication)\b/gi, "")
    .replace(/\s+/g, " ")
    .trim();
  return { text: cleaned, removed: cleaned !== text.trim() };
}

export function handleSummarizeObservations(input: {
  data: unknown;
  caller: VerifiedAiCaller | null;
  appCheckPresent?: boolean;
  excerpts: ExcerptDirectory;
  store?: SummaryStore;
  generator?: AiGenerator;
  createId?: () => string;
}): Promise<
  | { ok: true; summary: ObservationSummary }
  | { ok: false; code: AiErrorCode; reason: string; message: string }
> {
  if (!isRecord(input.data) || Object.keys(input.data).some((key) => key !== "excerptIds")) {
    return Promise.resolve(reject("invalid-argument", "unexpected_field", "The request includes a field the assistant does not accept."));
  }
  const caller = input.caller;
  if (caller == null || caller.uid.trim().length === 0) {
    return Promise.resolve(reject("unauthenticated", "unauthenticated", "Sign in is required."));
  }
  if (caller.nurseryId == null) {
    return Promise.resolve(reject("permission-denied", "missing_tenant", "The signed-in account is missing a nursery assignment."));
  }
  if (caller.role !== "teacher") {
    return Promise.resolve(reject("permission-denied", "teacher_only", "Only an assigned teacher can summarize approved observations."));
  }
  if (input.appCheckPresent !== true) {
    return Promise.resolve(reject("unauthenticated", "app_check_required", "The app could not be verified."));
  }
  const ids = input.data.excerptIds;
  if (!Array.isArray(ids) || ids.length < 1 || ids.length > 5 || ids.some((id) => typeof id !== "string" || !/^excerpt_[A-Za-z0-9_-]{4,40}$/.test(id))) {
    return Promise.resolve(reject("invalid-argument", "invalid_excerpt", "Choose approved observation excerpts."));
  }
  const unique = [...new Set(ids)];
  return input.excerpts.load(unique).then(async (loaded) => {
    const byId = new Map(loaded.map((item) => [item.id, item]));
    const chosen: ApprovedExcerpt[] = [];
    for (const id of unique) {
      const excerpt = byId.get(id);
      if (
        excerpt == null ||
        !excerpt.authorized ||
        !excerpt.approved ||
        excerpt.nurseryId !== caller.nurseryId ||
        excerpt.teacherUid !== caller.uid
      ) {
        return reject(
          "permission-denied",
          "excerpt_unavailable",
          "That observation is not an approved excerpt for this teacher.",
        );
      }
      chosen.push(excerpt);
    }
    const studentId = chosen[0]?.studentId;
    if (chosen.some((item) => item.studentId !== studentId || item.classroomId !== chosen[0]?.classroomId)) {
      return reject("invalid-argument", "mixed_students", "Summarize one child's approved excerpts at a time.");
    }
    const redacted = chosen.map((item) => ({ id: item.id, text: redactExcerpt(item.text).text }));
    if (redacted.some((item) => item.text.length < 20)) {
      return reject("permission-denied", "excerpt_unavailable", "That observation is not an approved excerpt for this teacher.");
    }
    if (input.generator == null || input.store == null) {
      return reject("failed-precondition", "summary_unavailable", "The observation summary could not be prepared.");
    }
    let generated: string;
    try {
      const result = await input.generator.generate({
        feature: "observationSummary",
        prompt: redacted.map((item) => `Excerpt ${item.id}: ${item.text}`).join("\n"),
        ageBand: "3\u20134 years",
        requestId: "ai_req_summary",
        model: "gemini-3.8-flash",
        systemInstruction:
          "Summarize only the supplied excerpts. Do not add a diagnosis, a score, a name, or a private detail. Return JSON with summary, sourceExcerptIds, and limitations.",
      });
      generated = result.output;
    } catch {
      return reject("failed-precondition", "summary_unavailable", "The observation summary could not be prepared.");
    }
    const parsed = parseSummary(generated, unique);
    if (!parsed.ok) {
      return reject(
        "failed-precondition",
        parsed.reason,
        parsed.reason === "sensitive_claim"
          ? parentFailureMessage("sensitive_claim")
          : "The observation summary could not be prepared.",
      );
    }
    const summary: ObservationSummary = {
      id: (input.createId ?? (() => `summary_${randomUUID()}`))(),
      nurseryId: caller.nurseryId ?? "",
      authorUid: caller.uid,
      studentId: studentId ?? "",
      classroomId: chosen[0]?.classroomId ?? "",
      excerptIds: unique,
      summary: parsed.summary,
      limitations: parsed.limitations,
      approvedByTeacher: false,
      publishedToParents: false,
      parentUids: [],
    };
    await input.store.save(summary);
    return { ok: true as const, summary };
  });
}

export async function handleApproveObservationSummary(input: {
  data: unknown;
  caller: VerifiedAiCaller | null;
  appCheckPresent?: boolean;
  store: SummaryStore;
}): Promise<{ ok: true; summary: ObservationSummary } | { ok: false; code: AiErrorCode; reason: string; message: string }> {
  const loaded = await loadOwnDraft(input);
  if (!loaded.ok) return loaded;
  const summary = { ...loaded.summary, approvedByTeacher: true, publishedToParents: false };
  await input.store.save(summary);
  return { ok: true, summary };
}

export async function handlePublishObservationSummary(input: {
  data: unknown;
  caller: VerifiedAiCaller | null;
  appCheckPresent?: boolean;
  store: SummaryStore;
  parents: ParentLinkDirectory;
}): Promise<{ ok: true; summary: ObservationSummary } | { ok: false; code: AiErrorCode; reason: string; message: string }> {
  const loaded = await loadOwnDraft(input);
  if (!loaded.ok) return loaded;
  if (!loaded.summary.approvedByTeacher) {
    return reject("failed-precondition", "approval_required", "A teacher must approve this summary before parents can see it.");
  }
  const parentUids = await input.parents.parentUidsFor(loaded.summary.studentId, loaded.summary.nurseryId);
  if (parentUids.length === 0) {
    return reject("failed-precondition", "no_linked_parent", "This summary is not ready to share.");
  }
  const summary = {
    ...loaded.summary,
    approvedByTeacher: true,
    publishedToParents: true,
    parentUids: [...parentUids],
  };
  await input.store.save(summary);
  return { ok: true, summary };
}

export function viewObservationSummary(
  summary: ObservationSummary,
  caller: VerifiedAiCaller | null,
): { ok: true; summary: string; limitations: string } | { ok: false; reason: string } {
  if (caller == null || caller.nurseryId !== summary.nurseryId) return { ok: false, reason: "not_visible" };
  if (caller.role === "teacher" && caller.uid === summary.authorUid) {
    return { ok: true, summary: summary.summary, limitations: summary.limitations };
  }
  if (caller.role === "parent" && summary.publishedToParents && summary.parentUids.includes(caller.uid)) {
    return { ok: true, summary: summary.summary, limitations: summary.limitations };
  }
  return { ok: false, reason: "not_visible" };
}

export async function observationStoresFromAdmin(): Promise<{
  excerpts: ExcerptDirectory;
  summaries: SummaryStore;
  parents: ParentLinkDirectory;
} | null> {
  try {
    const admin = (await import("firebase-admin")) as {
      apps?: readonly unknown[];
      firestore?: () => {
        collection: (name: string) => {
          doc: (id: string) => {
            get: () => Promise<{ exists: boolean; data: () => Record<string, unknown> | undefined }>;
            set: (data: Record<string, unknown>) => Promise<void>;
          };
        };
      };
    };
    if (!admin.apps || admin.apps.length === 0 || typeof admin.firestore !== "function") {
      return null;
    }
    const db = admin.firestore();
    return {
      excerpts: {
        async load(ids) {
          const loaded: ApprovedExcerpt[] = [];
          for (const id of ids) {
            const snap = await db.collection("observation_excerpts").doc(id).get();
            if (!snap.exists) continue;
            const data = snap.data();
            if (data == null) continue;
            loaded.push({
              id,
              nurseryId: text(data.nurseryId),
              classroomId: text(data.classroomId),
              studentId: text(data.studentId),
              teacherUid: text(data.teacherUid),
              text: text(data.text),
              authorized: data.authorized === true,
              approved: data.approved === true,
            });
          }
          return loaded;
        },
      },
      summaries: {
        async save(record) {
          await db.collection("observation_summaries").doc(record.id).set({
            ...record,
            approvedByTeacher: record.approvedByTeacher,
            publishedToParents: record.publishedToParents,
          });
        },
        async get(id) {
          const snap = await db.collection("observation_summaries").doc(id).get();
          if (!snap.exists) return null;
          const data = snap.data();
          if (data == null || typeof data.summary !== "string") return null;
          return {
            id,
            nurseryId: text(data.nurseryId),
            authorUid: text(data.authorUid),
            studentId: text(data.studentId),
            classroomId: text(data.classroomId),
            excerptIds: Array.isArray(data.excerptIds)
              ? data.excerptIds.filter((item): item is string => typeof item === "string")
              : [],
            summary: data.summary,
            limitations: text(data.limitations),
            approvedByTeacher: data.approvedByTeacher === true,
            publishedToParents: data.publishedToParents === true,
            parentUids: Array.isArray(data.parentUids)
              ? data.parentUids.filter((item): item is string => typeof item === "string")
              : [],
          };
        },
      },
      parents: {
        async parentUidsFor(studentId, nurseryId) {
          const snap = await db.collection("parent_links").doc(studentId).get();
          if (!snap.exists) return [];
          const data = snap.data();
          if (data == null || data.nurseryId !== nurseryId || !Array.isArray(data.parentUids)) return [];
          return data.parentUids.filter((item): item is string => typeof item === "string" && item.trim().length > 0);
        },
      },
    };
  } catch {
    return null;
  }
}

function text(value: unknown): string {
  return typeof value === "string" ? value : "";
}

function parseSummary(
  raw: string,
  allowedIds: readonly string[],
): { ok: true; summary: string; limitations: string } | { ok: false; reason: string } {
  let value: unknown;
  try {
    value = JSON.parse(raw);
  } catch {
    return { ok: false, reason: "invalid_summary" };
  }
  if (!isRecord(value)) return { ok: false, reason: "invalid_summary" };
  const keys = Object.keys(value);
  if (keys.length !== SUMMARY_FIELDS.length || SUMMARY_FIELDS.some((field) => !keys.includes(field))) {
    return { ok: false, reason: "invalid_summary" };
  }
  const summary = typeof value.summary === "string" ? value.summary.trim() : "";
  const limitations = typeof value.limitations === "string" ? value.limitations.trim() : "";
  const ids = value.sourceExcerptIds;
  if (summary.length < 20 || summary.length > 800 || limitations.length < 12) {
    return { ok: false, reason: "invalid_summary" };
  }
  if (!Array.isArray(ids) || ids.length !== allowedIds.length || allowedIds.some((id) => !ids.includes(id))) {
    return { ok: false, reason: "invalid_summary" };
  }
  const joined = `${summary}\n${limitations}`;
  if (PHONE.test(joined) || EMAIL.test(joined) || containsSensitiveClaim(joined)) {
    return { ok: false, reason: "sensitive_claim" };
  }
  if (/\b(autism|adhd|disorder|allergy|medication)\b/i.test(summary)) {
    return { ok: false, reason: "sensitive_claim" };
  }
  if (!/cannot diagnose|not a developmental assessment|not medical/i.test(limitations)) {
    return { ok: false, reason: "invalid_summary" };
  }
  return { ok: true, summary, limitations };
}

async function loadOwnDraft(input: {
  data: unknown;
  caller: VerifiedAiCaller | null;
  appCheckPresent?: boolean;
  store: SummaryStore;
}): Promise<{ ok: true; summary: ObservationSummary } | { ok: false; code: AiErrorCode; reason: string; message: string }> {
  if (!isRecord(input.data) || Object.keys(input.data).some((key) => key !== "summaryId")) {
    return reject("invalid-argument", "unexpected_field", "The request includes a field the assistant does not accept.");
  }
  const caller = input.caller;
  if (caller == null) return reject("unauthenticated", "unauthenticated", "Sign in is required.");
  if (caller.nurseryId == null) {
    return reject("permission-denied", "missing_tenant", "The signed-in account is missing a nursery assignment.");
  }
  if (caller.role !== "teacher") {
    return reject("permission-denied", "teacher_only", "Only the assigned teacher can share this summary.");
  }
  if (input.appCheckPresent !== true) {
    return reject("unauthenticated", "app_check_required", "The app could not be verified.");
  }
  const summaryId = input.data.summaryId;
  if (typeof summaryId !== "string" || !/^summary_[A-Za-z0-9-]{8,80}$/.test(summaryId)) {
    return reject("invalid-argument", "invalid_summary", "The summary could not be found.");
  }
  const summary = await input.store.get(summaryId);
  if (summary == null || summary.authorUid !== caller.uid || summary.nurseryId !== caller.nurseryId) {
    return reject("permission-denied", "summary_unavailable", "The summary could not be found.");
  }
  return { ok: true, summary };
}

function reject(code: AiErrorCode, reason: string, message: string) {
  return { ok: false as const, code, reason, message };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return false;
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}
