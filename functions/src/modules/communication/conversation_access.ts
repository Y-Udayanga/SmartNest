/**
 * Server-side parent–teacher conversation membership.
 *
 * The callable receives childId and counterpartUid, or conversationId and
 * content. Role, nurseryId, participant lists, and sender identity come from
 * the verified ID token and server records, never from the client payload.
 *
 * Wire this module from the coordinator-owned functions entrypoint as
 * `communicationCreateConversation` and `communicationSendMessage`.
 */

export interface VerifiedCaller {
  uid: string;
  role: "parent" | "teacher" | "admin";
  nurseryId: string;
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

export interface ScopedConversation {
  id: string;
  nurseryId: string;
  childId: string;
  classroomId: string;
  participantUids: string[];
  guardianUid: string;
  teacherUid: string;
  status: string;
  createdAt: string;
  updatedAt: string;
  lastMessagePreview: string;
}

export interface ScopedMessage {
  id: string;
  conversationId: string;
  nurseryId: string;
  childId: string;
  senderUid: string;
  content: string;
  createdAt: string;
}

export interface ConversationSecurityDirectory {
  getStudent(studentId: string): Promise<StudentSecurityRecord | null>;
  getUser(uid: string): Promise<UserSecurityRecord | null>;
  getStaffByAuthUid(authUid: string): Promise<StaffSecurityRecord | null>;
  getClassroom(classroomId: string): Promise<ClassroomSecurityRecord | null>;
}

export interface ConversationSecurityStore {
  getConversation(id: string): Promise<ScopedConversation | null>;
  saveConversation(conversation: ScopedConversation): Promise<void>;
  listByParticipant(query: {
    nurseryId: string;
    participantUid: string;
    childId?: string;
  }): Promise<ScopedConversation[]>;
  appendMessage(message: ScopedMessage): Promise<void>;
  listMessages(conversationId: string): Promise<ScopedMessage[]>;
}

export class ConversationAccessError extends Error {
  readonly code: string;

  constructor(code: string, message: string) {
    super(message);
    this.name = "ConversationAccessError";
    this.code = code;
  }
}

const allowedRoles = new Set(["parent", "teacher", "admin"]);
const idPattern = /^[A-Za-z0-9_\-]{1,128}$/;
const privilegedFields = new Set([
  "role",
  "nurseryId",
  "participantUids",
  "senderUid",
  "senderRole",
  "authorUid",
  "guardianUids",
  "linkedStudentIds",
  "assignedClassroomIds",
  "staffUids",
  "requestedNurseryId",
  "requestedRole",
]);

export function callerFromToken(
  token: Record<string, unknown> | null | undefined,
): VerifiedCaller {
  if (!token) {
    throw new ConversationAccessError(
      "unauthenticated",
      "A verified Auth token is required.",
    );
  }
  const uid = token.uid ?? token.user_id ?? token.sub;
  const role = token.role;
  const nurseryId = token.nurseryId;
  if (typeof uid !== "string" || uid.length === 0) {
    throw new ConversationAccessError(
      "unauthenticated",
      "A verified Auth UID claim is required.",
    );
  }
  if (typeof role !== "string" || !allowedRoles.has(role)) {
    throw new ConversationAccessError(
      "unauthenticated",
      "A verified role claim is required.",
    );
  }
  if (typeof nurseryId !== "string" || nurseryId.length === 0) {
    throw new ConversationAccessError(
      "unauthenticated",
      "A verified nurseryId claim is required.",
    );
  }
  return { uid, role: role as VerifiedCaller["role"], nurseryId };
}

export function rejectUntrustedFields(
  data: Record<string, unknown>,
  allowed: Set<string>,
): void {
  const privileged = Object.keys(data).filter((key) => privilegedFields.has(key));
  if (privileged.length > 0) {
    throw new ConversationAccessError(
      "privileged-field",
      `Caller supplied privileged fields: ${privileged.join(", ")}.`,
    );
  }
  const unexpected = Object.keys(data).filter((key) => !allowed.has(key));
  if (unexpected.length > 0) {
    throw new ConversationAccessError(
      "privileged-field",
      `Caller supplied fields outside the conversation contract: ${unexpected.join(", ")}.`,
    );
  }
}

function requiredId(data: Record<string, unknown>, field: string): string {
  const value = data[field];
  if (typeof value !== "string" || !idPattern.test(value)) {
    throw new ConversationAccessError(
      "invalid-argument",
      `${field} must be a stable identifier.`,
    );
  }
  return value;
}

function conversationIdFor(
  nurseryId: string,
  childId: string,
  guardianUid: string,
  teacherUid: string,
): string {
  return `conv_${nurseryId}_${childId}_${guardianUid}_${teacherUid}`;
}

function requireGuardian(
  uid: string,
  user: UserSecurityRecord,
  student: StudentSecurityRecord,
): void {
  if (
    user.uid !== uid ||
    !student.guardianUids.includes(uid) ||
    !user.linkedStudentIds.includes(student.id)
  ) {
    throw new ConversationAccessError(
      "unrelated-parent",
      "Only a guardian linked to this student can use the thread.",
    );
  }
}

function requireAssignedTeacher(
  teacherUid: string,
  student: StudentSecurityRecord,
  classroom: ClassroomSecurityRecord,
  staff: StaffSecurityRecord | null,
): void {
  if (
    !staff ||
    staff.authUid !== teacherUid ||
    staff.status !== "active" ||
    staff.nurseryId !== student.nurseryId ||
    !staff.assignedClassroomIds.includes(student.classroomId) ||
    !classroom.staffUids.includes(teacherUid)
  ) {
    throw new ConversationAccessError(
      "unassigned-teacher",
      "Only a teacher assigned to this classroom can use the thread.",
    );
  }
}

function assertThreadContext(
  caller: VerifiedCaller,
  student: StudentSecurityRecord,
  callerUser: UserSecurityRecord,
  classroom: ClassroomSecurityRecord,
): void {
  if (student.status !== "active") {
    throw new ConversationAccessError(
      "not-found",
      "The student is not an active record in this nursery.",
    );
  }
  if (
    caller.nurseryId !== student.nurseryId ||
    callerUser.nurseryId !== caller.nurseryId
  ) {
    throw new ConversationAccessError(
      "wrong-nursery",
      "The caller, user record, and student must share one nursery.",
    );
  }
  if (
    classroom.id !== student.classroomId ||
    classroom.nurseryId !== student.nurseryId ||
    classroom.status !== "active"
  ) {
    throw new ConversationAccessError(
      "forbidden",
      "The student classroom is not active in this nursery.",
    );
  }
  if (callerUser.uid !== caller.uid || callerUser.status !== "active") {
    throw new ConversationAccessError(
      "forbidden",
      "The signed-in user record is not an active member of this nursery.",
    );
  }
}

export interface ConversationHandlers {
  create(token: Record<string, unknown> | null, data: Record<string, unknown>): Promise<ScopedConversation>;
  send(token: Record<string, unknown> | null, data: Record<string, unknown>): Promise<ScopedMessage>;
  list(
    token: Record<string, unknown> | null,
    data: Record<string, unknown>,
  ): Promise<ScopedConversation[]>;
  get(
    token: Record<string, unknown> | null,
    conversationId: string,
  ): Promise<ScopedConversation>;
  listMessages(
    token: Record<string, unknown> | null,
    conversationId: string,
  ): Promise<ScopedMessage[]>;
}

export function createConversationHandlers(deps: {
  directory: ConversationSecurityDirectory;
  store: ConversationSecurityStore;
  now?: () => string;
  nextMessageId?: () => string;
}): ConversationHandlers {
  const now = deps.now ?? (() => new Date().toISOString());
  let sequence = 0;
  const nextMessageId =
    deps.nextMessageId ??
    (() => {
      sequence += 1;
      return `msg_${Date.now()}_${sequence}`;
    });

  async function loadContext(caller: VerifiedCaller, childId: string) {
    const student = await deps.directory.getStudent(childId);
    if (!student) {
      throw new ConversationAccessError(
        "not-found",
        "The student record was not found.",
      );
    }
    const classroom = await deps.directory.getClassroom(student.classroomId);
    if (!classroom) {
      throw new ConversationAccessError(
        "not-found",
        "The student classroom was not found.",
      );
    }
    const callerUser = await deps.directory.getUser(caller.uid);
    if (!callerUser) {
      throw new ConversationAccessError(
        "forbidden",
        "The signed-in user has no server profile.",
      );
    }
    return { student, classroom, callerUser };
  }

  function authorizeRead(
    caller: VerifiedCaller,
    conversation: ScopedConversation,
    student: StudentSecurityRecord,
    callerUser: UserSecurityRecord,
    classroom: ClassroomSecurityRecord,
    callerStaff: StaffSecurityRecord | null,
  ): void {
    if (
      conversation.nurseryId !== caller.nurseryId ||
      student.nurseryId !== conversation.nurseryId ||
      callerUser.nurseryId !== caller.nurseryId
    ) {
      throw new ConversationAccessError(
        "wrong-nursery",
        "This thread belongs to a different nursery.",
      );
    }
    if (
      student.id !== conversation.childId ||
      student.classroomId !== conversation.classroomId ||
      classroom.id !== student.classroomId
    ) {
      throw new ConversationAccessError(
        "forbidden",
        "The thread is not tied to the current student and classroom.",
      );
    }
    if (callerUser.uid !== caller.uid || callerUser.status !== "active") {
      throw new ConversationAccessError(
        "forbidden",
        "The signed-in user record is not an active member of this nursery.",
      );
    }
    if (student.status !== "active") {
      throw new ConversationAccessError(
        "not-found",
        "The student is not an active record in this nursery.",
      );
    }
    if (caller.role === "parent") {
      requireGuardian(caller.uid, callerUser, student);
      if (
        conversation.guardianUid !== caller.uid ||
        !conversation.participantUids.includes(caller.uid)
      ) {
        throw new ConversationAccessError(
          "not-participant",
          "This guardian is not a participant on the thread.",
        );
      }
      return;
    }
    if (caller.role === "teacher") {
      requireAssignedTeacher(caller.uid, student, classroom, callerStaff);
      if (
        conversation.teacherUid !== caller.uid ||
        !conversation.participantUids.includes(caller.uid)
      ) {
        throw new ConversationAccessError(
          "not-participant",
          "This teacher is not a participant on the thread.",
        );
      }
      return;
    }
    throw new ConversationAccessError(
      "forbidden",
      "Only a linked guardian or an assigned teacher can read this thread.",
    );
  }

  async function authorizeStored(
    caller: VerifiedCaller,
    conversation: ScopedConversation,
  ): Promise<void> {
    const context = await loadContext(caller, conversation.childId);
    const staff =
      caller.role === "teacher"
        ? await deps.directory.getStaffByAuthUid(caller.uid)
        : null;
    authorizeRead(
      caller,
      conversation,
      context.student,
      context.callerUser,
      context.classroom,
      staff,
    );
  }

  async function get(
    token: Record<string, unknown> | null,
    conversationId: string,
  ): Promise<ScopedConversation> {
    const caller = callerFromToken(token);
    if (!idPattern.test(conversationId)) {
      throw new ConversationAccessError(
        "invalid-argument",
        "conversationId must be a stable identifier.",
      );
    }
    const conversation = await deps.store.getConversation(conversationId);
    if (!conversation) {
      throw new ConversationAccessError(
        "not-found",
        "The conversation does not exist.",
      );
    }
    await authorizeStored(caller, conversation);
    return conversation;
  }

  return {
    async create(token, data) {
      const caller = callerFromToken(token);
      rejectUntrustedFields(data, new Set(["childId", "counterpartUid"]));
      const childId = requiredId(data, "childId");
      const counterpartUid = requiredId(data, "counterpartUid");
      if (counterpartUid === caller.uid) {
        throw new ConversationAccessError(
          "invalid-argument",
          "A conversation requires two distinct participants.",
        );
      }
      const context = await loadContext(caller, childId);
      const counterpart = await deps.directory.getUser(counterpartUid);
      if (!counterpart) {
        throw new ConversationAccessError(
          "not-found",
          "The other participant has no server user record.",
        );
      }
      if (
        counterpart.uid !== counterpartUid ||
        counterpart.status !== "active" ||
        counterpart.nurseryId !== context.student.nurseryId
      ) {
        throw new ConversationAccessError(
          "forbidden",
          "The other participant is not an active member of this nursery.",
        );
      }
      assertThreadContext(
        caller,
        context.student,
        context.callerUser,
        context.classroom,
      );
      let guardianUid: string;
      let teacherUid: string;
      if (caller.role === "parent") {
        requireGuardian(caller.uid, context.callerUser, context.student);
        const staff = await deps.directory.getStaffByAuthUid(counterpartUid);
        requireAssignedTeacher(
          counterpartUid,
          context.student,
          context.classroom,
          staff,
        );
        guardianUid = caller.uid;
        teacherUid = counterpartUid;
      } else if (caller.role === "teacher") {
        const staff = await deps.directory.getStaffByAuthUid(caller.uid);
        requireAssignedTeacher(
          caller.uid,
          context.student,
          context.classroom,
          staff,
        );
        requireGuardian(counterpartUid, counterpart, context.student);
        guardianUid = counterpartUid;
        teacherUid = caller.uid;
      } else {
        throw new ConversationAccessError(
          "forbidden",
          "Only a linked guardian or an assigned teacher can open a thread.",
        );
      }
      const timestamp = now();
      const conversation: ScopedConversation = {
        id: conversationIdFor(
          context.student.nurseryId,
          context.student.id,
          guardianUid,
          teacherUid,
        ),
        nurseryId: context.student.nurseryId,
        childId: context.student.id,
        classroomId: context.student.classroomId,
        participantUids: [guardianUid, teacherUid].sort(),
        guardianUid,
        teacherUid,
        status: "active",
        createdAt: timestamp,
        updatedAt: timestamp,
        lastMessagePreview: "",
      };
      const existing = await deps.store.getConversation(conversation.id);
      if (existing) {
        const sameMembers =
          existing.participantUids.length === conversation.participantUids.length &&
          [...existing.participantUids].sort().every(
            (uid, index) => uid === conversation.participantUids[index],
          );
        if (existing.nurseryId !== conversation.nurseryId || !sameMembers) {
          throw new ConversationAccessError(
            "conflict",
            "A different thread already uses this conversation id.",
          );
        }
        return existing;
      }
      await deps.store.saveConversation(conversation);
      return conversation;
    },

    async list(token, data) {
      const caller = callerFromToken(token);
      rejectUntrustedFields(data, new Set(["childId"]));
      const childId =
        data.childId === undefined ? undefined : requiredId(data, "childId");
      const rows = await deps.store.listByParticipant({
        nurseryId: caller.nurseryId,
        participantUid: caller.uid,
        childId,
      });
      const visible: ScopedConversation[] = [];
      for (const row of rows) {
        if (childId && row.childId !== childId) continue;
        if (
          row.nurseryId !== caller.nurseryId ||
          !row.participantUids.includes(caller.uid)
        ) {
          continue;
        }
        try {
          await authorizeStored(caller, row);
          visible.push(row);
        } catch (error) {
          if (error instanceof ConversationAccessError) continue;
          throw error;
        }
      }
      return visible;
    },

    get,

    async listMessages(token, conversationId) {
      await get(token, conversationId);
      return deps.store.listMessages(conversationId);
    },

    async send(token, data) {
      const caller = callerFromToken(token);
      rejectUntrustedFields(data, new Set(["conversationId", "content"]));
      const conversationId = requiredId(data, "conversationId");
      if (typeof data.content !== "string") {
        throw new ConversationAccessError("invalid-argument", "content must be text.");
      }
      const trimmed = data.content.trim();
      if (trimmed.length === 0 || trimmed.length > 4000) {
        throw new ConversationAccessError(
          "invalid-argument",
          "Message content must be between 1 and 4000 characters.",
        );
      }
      const conversation = await get(token, conversationId);
      const message: ScopedMessage = {
        id: nextMessageId(),
        conversationId: conversation.id,
        nurseryId: conversation.nurseryId,
        childId: conversation.childId,
        senderUid: caller.uid,
        content: trimmed,
        createdAt: now(),
      };
      await deps.store.appendMessage(message);
      await deps.store.saveConversation({
        ...conversation,
        updatedAt: message.createdAt,
        lastMessagePreview: message.content.slice(0, 80),
      });
      return message;
    },
  };
}
