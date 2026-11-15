import { randomUUID } from "node:crypto";

import type { AiErrorCode } from "./constants";
import { type VerifiedAiCaller } from "./contract";
import {
  lessonFailureMessage,
  parseTeacherLesson,
  type LessonReason,
  type TeacherLesson,
} from "./lesson_plan";

/**
 * Saves an editable teacher lesson through the teacher module's lesson document.
 * The status is always draft. Assignment, nursery, and author come from verified
 * claims, not from the callable body.
 */

export interface ClassroomAssignment {
  classroomId: string;
  classroomName: string;
  nurseryId: string;
}

export interface StoredLessonDraft {
  id: string;
  nurseryId: string;
  authorUid: string;
  classroomId: string;
  classroomName: string;
  title: string;
  ageRange: string;
  durationMinutes: number;
  objectives: string[];
  materials: string[];
  steps: string[];
  adaptation: string;
  safety: string;
  planStatus: "draft";
  published: false;
}

export interface LessonDraftStore {
  save(record: StoredLessonDraft): Promise<void>;
}

export interface SaveLessonDraftInput {
  data: unknown;
  caller: VerifiedAiCaller | null;
  appCheckPresent?: boolean;
  assignments: readonly ClassroomAssignment[];
  store?: LessonDraftStore;
  createDraftId?: () => string;
}

export type SaveLessonDraftResult =
  | { ok: true; draft: StoredLessonDraft }
  | {
      ok: false;
      code: AiErrorCode;
      reason: string;
      message: string;
    };

const DRAFT_FIELDS = [
  "classroomId",
  "title",
  "ageRange",
  "durationMinutes",
  "objectives",
  "materials",
  "steps",
  "adaptation",
  "safety",
] as const;

export function handleSaveLessonDraft(input: SaveLessonDraftInput): Promise<SaveLessonDraftResult> {
  if (!isRecord(input.data)) {
    return Promise.resolve(reject("invalid-argument", "invalid_payload", "The request could not be read."));
  }
  const keys = Object.keys(input.data);
  if (keys.some((key) => !DRAFT_FIELDS.includes(key as (typeof DRAFT_FIELDS)[number]))) {
    return Promise.resolve(
      reject(
        "invalid-argument",
        "unexpected_field",
        "The request includes a field the assistant does not accept.",
      ),
    );
  }

  const caller = input.caller;
  if (caller == null || caller.uid.trim().length === 0) {
    return Promise.resolve(reject("unauthenticated", "unauthenticated", "Sign in is required."));
  }
  if (caller.nurseryId == null || caller.nurseryId.trim().length === 0) {
    return Promise.resolve(
      reject(
        "permission-denied",
        "missing_tenant",
        "The signed-in account is missing a nursery assignment.",
      ),
    );
  }
  if (caller.role !== "teacher") {
    return Promise.resolve(
      reject(
        "permission-denied",
        "teacher_only",
        "Only an assigned teacher can save a lesson draft.",
      ),
    );
  }
  if (input.appCheckPresent !== true) {
    return Promise.resolve(
      reject("unauthenticated", "app_check_required", "The app could not be verified."),
    );
  }

  const classroomId = input.data.classroomId;
  if (typeof classroomId !== "string" || !/^[A-Za-z0-9_-]{1,64}$/.test(classroomId.trim())) {
    return Promise.resolve(
      reject("invalid-argument", "invalid_classroom", "Choose an assigned classroom."),
    );
  }

  const requested = typeof input.data.ageRange === "string" ? input.data.ageRange : "";
  const lesson = parseTeacherLesson(JSON.stringify(lessonBody(input.data)), requested);
  if (!lesson.ok) {
    return Promise.resolve(
      reject("failed-precondition", lesson.reason, lessonFailureMessage(lesson.reason)),
    );
  }

  const assignment = input.assignments.find(
    (item) =>
      item.classroomId === classroomId.trim() && item.nurseryId === caller.nurseryId,
  );
  if (assignment == null) {
    return Promise.resolve(
      reject(
        "permission-denied",
        "not_assigned",
        "That classroom is not assigned to the signed-in teacher.",
      ),
    );
  }
  if (input.store == null) {
    return Promise.resolve(
      reject(
        "failed-precondition",
        "draft_store_unavailable",
        "The lesson draft could not be saved.",
      ),
    );
  }

  const draft = toDraft(
    lesson.lesson,
    assignment,
    caller,
    (input.createDraftId ?? createLessonDraftId)(),
  );
  return input.store.save(draft).then(
    () => ({ ok: true as const, draft }),
    () =>
      reject(
        "failed-precondition",
        "draft_store_unavailable",
        "The lesson draft could not be saved.",
      ),
  );
}

export function createLessonDraftId(): string {
  return `lesson_${randomUUID()}`;
}

export function assignmentsFromClaims(
  token: unknown,
  caller: VerifiedAiCaller | null,
): ClassroomAssignment[] {
  if (caller?.nurseryId == null || !isRecord(token) || !Array.isArray(token.assignedClassrooms)) {
    return [];
  }
  const assignments: ClassroomAssignment[] = [];
  for (const entry of token.assignedClassrooms) {
    if (!isRecord(entry)) continue;
    if (typeof entry.classroomId !== "string" || typeof entry.classroomName !== "string") continue;
    const classroomId = entry.classroomId.trim();
    const classroomName = entry.classroomName.trim();
    if (!/^[A-Za-z0-9_-]{1,64}$/.test(classroomId)) continue;
    if (classroomName.length === 0 || classroomName.length > 80) continue;
    if (typeof entry.nurseryId === "string" && entry.nurseryId.trim() !== caller.nurseryId) {
      continue;
    }
    if (assignments.some((item) => item.classroomId === classroomId)) continue;
    assignments.push({
      classroomId,
      classroomName,
      nurseryId: caller.nurseryId,
    });
  }
  return assignments;
}

/**
 * Uses an already initialized Admin app. This module does not initialize Firebase.
 * Returns null when the Admin app is absent so the handler fails closed.
 */
export async function lessonDraftStoreFromAdmin(): Promise<LessonDraftStore | null> {
  try {
    const admin = (await import("firebase-admin")) as {
      apps?: readonly unknown[];
      firestore?: () => {
        collection: (name: string) => {
          doc: (id: string) => { set: (data: Record<string, unknown>) => Promise<void> };
        };
      };
    };
    if (!admin.apps || admin.apps.length === 0 || typeof admin.firestore !== "function") {
      return null;
    }
    const db = admin.firestore();
    return {
      async save(record) {
        await db.collection("lesson_plans").doc(record.id).set(firestoreDraft(record));
      },
    };
  } catch {
    return null;
  }
}

function firestoreDraft(record: StoredLessonDraft): Record<string, unknown> {
  return {
    id: record.id,
    nurseryId: record.nurseryId,
    authorUid: record.authorUid,
    classroomId: record.classroomId,
    classroomName: record.classroomName,
    title: record.title,
    ageRange: record.ageRange,
    durationMinutes: record.durationMinutes,
    objectives: record.objectives,
    materials: record.materials,
    stepActivities: record.steps,
    estimatedDurationMinutes: record.durationMinutes,
    teacherNotes: `${record.adaptation} ${record.safety}`,
    adaptation: record.adaptation,
    safety: record.safety,
    planStatus: "draft",
    published: false,
  };
}

function toDraft(
  lesson: TeacherLesson,
  assignment: ClassroomAssignment,
  caller: VerifiedAiCaller,
  id: string,
): StoredLessonDraft {
  return {
    id,
    nurseryId: caller.nurseryId ?? "",
    authorUid: caller.uid,
    classroomId: assignment.classroomId,
    classroomName: assignment.classroomName,
    title: lesson.title,
    ageRange: lesson.ageRange,
    durationMinutes: lesson.durationMinutes,
    objectives: lesson.objectives,
    materials: lesson.materials,
    steps: lesson.steps,
    adaptation: lesson.adaptation,
    safety: lesson.safety,
    planStatus: "draft",
    published: false,
  };
}

function lessonBody(data: Record<string, unknown>): Record<string, unknown> {
  return {
    title: data.title,
    ageRange: data.ageRange,
    durationMinutes: data.durationMinutes,
    objectives: data.objectives,
    materials: data.materials,
    steps: data.steps,
    adaptation: data.adaptation,
    safety: data.safety,
  };
}

function reject(code: AiErrorCode, reason: string, message: string): SaveLessonDraftResult {
  return { ok: false, code, reason, message };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  if (value === null || typeof value !== "object" || Array.isArray(value)) return false;
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}

export type { LessonReason };
