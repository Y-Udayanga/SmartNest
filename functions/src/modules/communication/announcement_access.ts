/**
 * Server-side nursery announcement publication and audience access control.
 *
 * Scopes announcements/{id} by nurseryId, category, audience, and classroomIds.
 * Enforces admin-only or authorized staff publication while strictly preventing
 * clients from rewriting audience fields or expanding their access.
 */

export interface VerifiedCaller {
  uid: string;
  role: "parent" | "teacher" | "admin";
  nurseryId: string;
}

export type AnnouncementCategory =
  | "general"
  | "events"
  | "holidays"
  | "classroomUpdates"
  | "reminders"
  | "importantNotices";

export type AnnouncementAudience =
  | "allParents"
  | "allTeachers"
  | "classroomParents"
  | "classroomTeachers"
  | "everyone";

export type AnnouncementPublicationStatus = "draft" | "published" | "archived";

export interface ScopedAnnouncement {
  id: string;
  nurseryId: string;
  title: string;
  description: string;
  category: AnnouncementCategory;
  audience: AnnouncementAudience;
  classroomIds: string[];
  classroomId?: string;
  publicationStatus: AnnouncementPublicationStatus;
  publishedAt?: string | null;
  createdAt: string;
  updatedAt?: string | null;
  authorUid: string;
  publisherId?: string;
  importance?: "normal" | "important";
  imageUrl?: string;
}

export interface StudentSecurityRecord {
  id: string;
  nurseryId: string;
  classroomId: string;
  guardianUids: string[];
  status: string;
}

export interface UserSecurityRecord {
  uid: string;
  nurseryId: string;
  linkedStudentIds: string[];
  status: string;
}

export interface StaffSecurityRecord {
  staffId: string;
  authUid: string;
  nurseryId: string;
  assignedClassroomIds: string[];
  status: string;
}

export interface ClassroomSecurityRecord {
  id: string;
  nurseryId: string;
  staffUids: string[];
  status: string;
}

export interface AnnouncementSecurityDirectory {
  getStudent(studentId: string): Promise<StudentSecurityRecord | null>;
  getUser(uid: string): Promise<UserSecurityRecord | null>;
  getStaffByAuthUid(authUid: string): Promise<StaffSecurityRecord | null>;
  getClassroom(classroomId: string): Promise<ClassroomSecurityRecord | null>;
}

export interface AnnouncementSecurityStore {
  getAnnouncement(id: string): Promise<ScopedAnnouncement | null>;
  saveAnnouncement(announcement: ScopedAnnouncement): Promise<void>;
  updatePublicationStatus(params: {
    id: string;
    publicationStatus: AnnouncementPublicationStatus;
    updatedAt: string;
    publishedAt?: string;
    publisherId?: string;
  }): Promise<ScopedAnnouncement>;
  listAnnouncements(query: {
    nurseryId: string;
    publicationStatus?: AnnouncementPublicationStatus;
  }): Promise<ScopedAnnouncement[]>;
}

export class AnnouncementAccessError extends Error {
  code:
    | "unauthenticated"
    | "permission-denied"
    | "not-found"
    | "invalid-argument"
    | "failed-precondition";

  constructor(
    code:
      | "unauthenticated"
      | "permission-denied"
      | "not-found"
      | "invalid-argument"
      | "failed-precondition",
    message: string,
  ) {
    super(message);
    this.name = "AnnouncementAccessError";
    this.code = code;
  }
}

const FORBIDDEN_CLIENT_FIELDS = new Set([
  "nurseryId",
  "authorUid",
  "publisherId",
  "role",
  "guardianUids",
  "staffUids",
  "assignedClassroomIds",
  "linkedStudentIds",
]);

export function callerFromToken(token: Record<string, unknown>): VerifiedCaller {
  const uid = token.uid ?? token.user_id ?? token.sub;
  const role = token.role;
  const nurseryId = token.nurseryId;

  if (typeof uid !== "string" || !uid.trim()) {
    throw new AnnouncementAccessError(
      "unauthenticated",
      "A verified Auth UID claim is required.",
    );
  }
  if (role !== "parent" && role !== "teacher" && role !== "admin") {
    throw new AnnouncementAccessError(
      "unauthenticated",
      "A verified role claim of parent, teacher, or admin is required.",
    );
  }
  if (typeof nurseryId !== "string" || !nurseryId.trim()) {
    throw new AnnouncementAccessError(
      "unauthenticated",
      "A verified nurseryId claim is required.",
    );
  }

  return { uid, role, nurseryId };
}

export async function createAnnouncementDraft(params: {
  caller: VerifiedCaller;
  payload: Partial<ScopedAnnouncement>;
  directory: AnnouncementSecurityDirectory;
  store: AnnouncementSecurityStore;
}): Promise<ScopedAnnouncement> {
  const { caller, payload, directory, store } = params;

  if (caller.role === "parent") {
    throw new AnnouncementAccessError(
      "permission-denied",
      "Parents are not permitted to create announcements.",
    );
  }

  const title = (payload.title ?? "").trim();
  const description = (payload.description ?? "").trim();
  if (!title || !description) {
    throw new AnnouncementAccessError(
      "invalid-argument",
      "Announcement title and description are required.",
    );
  }

  const category = payload.category ?? "general";
  const audience = payload.audience ?? "everyone";
  const classroomIds = Array.isArray(payload.classroomIds)
    ? payload.classroomIds
    : payload.classroomId
      ? [payload.classroomId]
      : [];

  if (caller.role === "teacher") {
    if (audience !== "classroomParents" && audience !== "classroomTeachers") {
      throw new AnnouncementAccessError(
        "permission-denied",
        "Teachers can only create classroom-targeted announcements.",
      );
    }
    if (classroomIds.length === 0) {
      throw new AnnouncementAccessError(
        "invalid-argument",
        "Classroom audience requires at least one classroom ID.",
      );
    }

    const staff = await directory.getStaffByAuthUid(caller.uid);
    if (!staff || staff.nurseryId !== caller.nurseryId || staff.status !== "active") {
      throw new AnnouncementAccessError(
        "permission-denied",
        "Active staff record is required to draft announcements.",
      );
    }

    const assignedSet = new Set(staff.assignedClassroomIds);
    for (const cid of classroomIds) {
      if (!assignedSet.has(cid)) {
        throw new AnnouncementAccessError(
          "permission-denied",
          `Teacher is not assigned to classroom: ${cid}`,
        );
      }
    }
  }

  const now = new Date().toISOString();
  const id =
    payload.id && /^[A-Za-z0-9_\-]{1,128}$/.test(payload.id)
      ? payload.id
      : `ann_${caller.nurseryId}_${Date.now()}`;

  const draft: ScopedAnnouncement = {
    id,
    nurseryId: caller.nurseryId,
    title,
    description,
    category,
    audience,
    classroomIds,
    classroomId: classroomIds.length > 0 ? classroomIds[0] : undefined,
    publicationStatus: "draft",
    publishedAt: null,
    createdAt: now,
    updatedAt: now,
    authorUid: caller.uid,
    publisherId: caller.uid,
    importance: payload.importance ?? "normal",
    imageUrl: payload.imageUrl,
  };

  await store.saveAnnouncement(draft);
  return draft;
}

export async function publishAnnouncement(params: {
  caller: VerifiedCaller;
  announcementId: string;
  clientPayload?: Record<string, unknown>;
  directory: AnnouncementSecurityDirectory;
  store: AnnouncementSecurityStore;
}): Promise<ScopedAnnouncement> {
  const { caller, announcementId, clientPayload, directory, store } = params;

  if (!/^[A-Za-z0-9_\-]{1,128}$/.test(announcementId)) {
    throw new AnnouncementAccessError(
      "invalid-argument",
      "Invalid announcement ID format.",
    );
  }

  const existing = await store.getAnnouncement(announcementId);
  if (!existing) {
    throw new AnnouncementAccessError(
      "not-found",
      `Announcement "${announcementId}" not found.`,
    );
  }

  if (existing.nurseryId !== caller.nurseryId) {
    throw new AnnouncementAccessError(
      "permission-denied",
      "Cannot publish an announcement belonging to a different nursery.",
    );
  }

  if (existing.publicationStatus === "archived") {
    throw new AnnouncementAccessError(
      "failed-precondition",
      "Archived announcements cannot be republished.",
    );
  }

  // Prevent clients rewriting audience fields to expand access
  if (clientPayload) {
    for (const key of Object.keys(clientPayload)) {
      if (FORBIDDEN_CLIENT_FIELDS.has(key)) {
        throw new AnnouncementAccessError(
          "permission-denied",
          `Clients may not supply privileged field: "${key}".`,
        );
      }
    }

    if (
      "audience" in clientPayload &&
      clientPayload.audience !== existing.audience
    ) {
      throw new AnnouncementAccessError(
        "permission-denied",
        "Rewriting audience field during publish is strictly prohibited.",
      );
    }

    if ("classroomIds" in clientPayload) {
      const requested = Array.isArray(clientPayload.classroomIds)
        ? (clientPayload.classroomIds as string[])
        : [];
      const originalSet = new Set(existing.classroomIds);
      if (
        requested.length !== existing.classroomIds.length ||
        !requested.every((id) => originalSet.has(id))
      ) {
        throw new AnnouncementAccessError(
          "permission-denied",
          "Rewriting or expanding classroomIds during publish is strictly prohibited.",
        );
      }
    }
  }

  if (caller.role === "admin") {
    // Authorized to publish nursery-wide or classroom announcements
  } else if (caller.role === "teacher") {
    const isClassroomAudience =
      existing.audience === "classroomParents" ||
      existing.audience === "classroomTeachers";
    if (!isClassroomAudience) {
      throw new AnnouncementAccessError(
        "permission-denied",
        "Teachers are not authorized to publish nursery-wide announcements.",
      );
    }

    const staff = await directory.getStaffByAuthUid(caller.uid);
    if (!staff || staff.nurseryId !== caller.nurseryId || staff.status !== "active") {
      throw new AnnouncementAccessError(
        "permission-denied",
        "Active staff record required to publish.",
      );
    }

    const assignedSet = new Set(staff.assignedClassroomIds);
    for (const cid of existing.classroomIds) {
      if (!assignedSet.has(cid)) {
        throw new AnnouncementAccessError(
          "permission-denied",
          `Teacher is not assigned to classroom: ${cid}`,
        );
      }
    }
  } else {
    throw new AnnouncementAccessError(
      "permission-denied",
      "Caller is not authorized to publish announcements.",
    );
  }

  const now = new Date().toISOString();
  return store.updatePublicationStatus({
    id: announcementId,
    publicationStatus: "published",
    updatedAt: now,
    publishedAt: now,
    publisherId: caller.uid,
  });
}

export async function archiveAnnouncement(params: {
  caller: VerifiedCaller;
  announcementId: string;
  store: AnnouncementSecurityStore;
}): Promise<ScopedAnnouncement> {
  const { caller, announcementId, store } = params;

  if (!/^[A-Za-z0-9_\-]{1,128}$/.test(announcementId)) {
    throw new AnnouncementAccessError(
      "invalid-argument",
      "Invalid announcement ID format.",
    );
  }

  const existing = await store.getAnnouncement(announcementId);
  if (!existing) {
    throw new AnnouncementAccessError(
      "not-found",
      `Announcement "${announcementId}" not found.`,
    );
  }

  if (existing.nurseryId !== caller.nurseryId) {
    throw new AnnouncementAccessError(
      "permission-denied",
      "Cannot archive an announcement belonging to a different nursery.",
    );
  }

  if (caller.role !== "admin") {
    throw new AnnouncementAccessError(
      "permission-denied",
      "Only nursery administrators may archive announcements.",
    );
  }

  const now = new Date().toISOString();
  return store.updatePublicationStatus({
    id: announcementId,
    publicationStatus: "archived",
    updatedAt: now,
  });
}

export async function filterAnnouncementsForCaller(params: {
  caller: VerifiedCaller;
  announcements: ScopedAnnouncement[];
  directory: AnnouncementSecurityDirectory;
}): Promise<ScopedAnnouncement[]> {
  const { caller, announcements, directory } = params;

  if (caller.role === "admin") {
    return announcements.filter((a) => a.nurseryId === caller.nurseryId);
  }

  if (caller.role === "parent") {
    const user = await directory.getUser(caller.uid);
    if (!user || user.nurseryId !== caller.nurseryId || user.status !== "active") {
      return [];
    }

    // Resolve classrooms for parent's linked students
    const parentClassrooms = new Set<string>();
    for (const studentId of user.linkedStudentIds) {
      const student = await directory.getStudent(studentId);
      if (
        student &&
        student.nurseryId === caller.nurseryId &&
        student.status === "active" &&
        student.guardianUids.includes(caller.uid)
      ) {
        parentClassrooms.add(student.classroomId);
      }
    }

    return announcements.filter((a) => {
      if (a.nurseryId !== caller.nurseryId) return false;
      // Parents can ONLY see published announcements
      if (a.publicationStatus !== "published") return false;

      if (a.audience === "everyone" || a.audience === "allParents") {
        return true;
      }
      if (a.audience === "classroomParents") {
        return a.classroomIds.some((cid) => parentClassrooms.has(cid));
      }
      return false; // allTeachers or classroomTeachers strictly excluded
    });
  }

  if (caller.role === "teacher") {
    const staff = await directory.getStaffByAuthUid(caller.uid);
    if (!staff || staff.nurseryId !== caller.nurseryId || staff.status !== "active") {
      return [];
    }
    const assignedSet = new Set(staff.assignedClassroomIds);

    return announcements.filter((a) => {
      if (a.nurseryId !== caller.nurseryId) return false;

      // Drafts: only author can view
      if (a.publicationStatus === "draft") {
        return a.authorUid === caller.uid;
      }

      // Archived: hidden from teachers
      if (a.publicationStatus !== "published") {
        return false;
      }

      if (a.audience === "everyone" || a.audience === "allTeachers") {
        return true;
      }

      if (
        a.audience === "classroomTeachers" ||
        a.audience === "classroomParents"
      ) {
        return a.classroomIds.some((cid) => assignedSet.has(cid));
      }

      return false;
    });
  }

  return [];
}
