import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  ConversationAccessError,
  callerFromToken,
  compareMessages,
  createConversationHandlers,
  pageMessages,
  unreadCount,
} from "../../src/modules/communication/conversation_access.ts";
import type { ScopedMessage } from "../../src/modules/communication/conversation_access.ts";
import type {
  ConversationSecurityDirectory,
  ConversationSecurityStore,
  ScopedConversation,
  ScopedMessage,
} from "../../src/modules/communication/conversation_access.ts";

class MemoryDirectory implements ConversationSecurityDirectory {
  students = new Map<string, {
    id: string;
    nurseryId: string;
    classroomId: string;
    guardianUids: string[];
    status: string;
  }>();
  users = new Map<string, {
    uid: string;
    nurseryId: string;
    linkedStudentIds: string[];
    status: string;
  }>();
  staff = new Map<string, {
    staffId: string;
    authUid: string;
    nurseryId: string;
    assignedClassroomIds: string[];
    status: string;
  }>();
  classrooms = new Map<string, {
    id: string;
    nurseryId: string;
    staffUids: string[];
    status: string;
  }>();

  constructor() {
    this.classrooms.set("classroom_explorers", {
      id: "classroom_explorers",
      nurseryId: "nursery_a",
      staffUids: ["teacher_nethmi"],
      status: "active",
    });
    this.classrooms.set("classroom_sprouts", {
      id: "classroom_sprouts",
      nurseryId: "nursery_a",
      staffUids: ["teacher_sarah"],
      status: "active",
    });
    this.students.set("student_amaya", {
      id: "student_amaya",
      nurseryId: "nursery_a",
      classroomId: "classroom_explorers",
      guardianUids: ["parent_kasuni"],
      status: "active",
    });
    this.students.set("student_liam", {
      id: "student_liam",
      nurseryId: "nursery_a",
      classroomId: "classroom_explorers",
      guardianUids: ["parent_nuwan"],
      status: "active",
    });
    this.users.set("parent_kasuni", {
      uid: "parent_kasuni",
      nurseryId: "nursery_a",
      linkedStudentIds: ["student_amaya"],
      status: "active",
    });
    this.users.set("parent_nuwan", {
      uid: "parent_nuwan",
      nurseryId: "nursery_a",
      linkedStudentIds: ["student_liam"],
      status: "active",
    });
    this.users.set("teacher_nethmi", {
      uid: "teacher_nethmi",
      nurseryId: "nursery_a",
      linkedStudentIds: [],
      status: "active",
    });
    this.users.set("teacher_sarah", {
      uid: "teacher_sarah",
      nurseryId: "nursery_a",
      linkedStudentIds: [],
      status: "active",
    });
    this.users.set("teacher_other", {
      uid: "teacher_other",
      nurseryId: "nursery_b",
      linkedStudentIds: [],
      status: "active",
    });
    this.staff.set("teacher_nethmi", {
      staffId: "staff_nethmi",
      authUid: "teacher_nethmi",
      nurseryId: "nursery_a",
      assignedClassroomIds: ["classroom_explorers"],
      status: "active",
    });
    this.staff.set("teacher_sarah", {
      staffId: "staff_sarah",
      authUid: "teacher_sarah",
      nurseryId: "nursery_a",
      assignedClassroomIds: ["classroom_sprouts"],
      status: "active",
    });
  }

  getStudent(studentId: string) {
    return Promise.resolve(this.students.get(studentId) ?? null);
  }
  getUser(uid: string) {
    return Promise.resolve(this.users.get(uid) ?? null);
  }
  getStaffByAuthUid(authUid: string) {
    return Promise.resolve(this.staff.get(authUid) ?? null);
  }
  getClassroom(classroomId: string) {
    return Promise.resolve(this.classrooms.get(classroomId) ?? null);
  }
}

class MemoryStore implements ConversationSecurityStore {
  conversations = new Map<string, ScopedConversation>();
  messages: ScopedMessage[] = [];
  leakAll = false;

  getConversation(id: string) {
    return Promise.resolve(this.conversations.get(id) ?? null);
  }
  saveConversation(conversation: ScopedConversation) {
    this.conversations.set(conversation.id, conversation);
    return Promise.resolve();
  }
  listByParticipant(query: {
    nurseryId: string;
    participantUid: string;
    childId?: string;
  }) {
    const rows = [...this.conversations.values()];
    if (this.leakAll) return Promise.resolve(rows);
    return Promise.resolve(
      rows.filter(
        (row) =>
          row.nurseryId === query.nurseryId &&
          row.participantUids.includes(query.participantUid) &&
          (query.childId === undefined || row.childId === query.childId),
      ),
    );
  }
  appendMessage(message: ScopedMessage) {
    const index = this.messages.findIndex((existing) => existing.id === message.id);
    if (index >= 0) this.messages[index] = message;
    else this.messages.push(message);
    return Promise.resolve();
  }
  getMessage(conversationId: string, messageId: string) {
    return Promise.resolve(
      this.messages.find(
        (message) =>
          message.conversationId === conversationId && message.id === messageId,
      ) ?? null,
    );
  }
  listMessages(conversationId: string) {
    return Promise.resolve(
      this.messages.filter((message) => message.conversationId === conversationId),
    );
  }
}

const kasuni = { uid: "parent_kasuni", role: "parent", nurseryId: "nursery_a" };
const nuwan = { uid: "parent_nuwan", role: "parent", nurseryId: "nursery_a" };
const nethmi = { uid: "teacher_nethmi", role: "teacher", nurseryId: "nursery_a" };
const sarah = { uid: "teacher_sarah", role: "teacher", nurseryId: "nursery_a" };
const otherTeacher = {
  uid: "teacher_other",
  role: "teacher",
  nurseryId: "nursery_b",
};

function handlers() {
  const directory = new MemoryDirectory();
  const store = new MemoryStore();
  const api = createConversationHandlers({
    directory,
    store,
    now: () => "2026-11-10T12:00:00.000Z",
    nextMessageId: () => "msg_1",
  });
  return { api, store };
}

async function denied(action: () => Promise<unknown>): Promise<ConversationAccessError> {
  try {
    await action();
  } catch (error) {
    if (error instanceof ConversationAccessError) return error;
    throw error;
  }
  throw new Error("Expected conversation access to be denied");
}

describe("communication conversation access", () => {
  it("reads only verified token claims", () => {
    const caller = callerFromToken({
      uid: "parent_kasuni",
      role: "parent",
      nurseryId: "nursery_a",
      requestedRole: "admin",
      requestedNurseryId: "nursery_b",
    });
    assert.equal(caller.role, "parent");
    assert.equal(caller.nurseryId, "nursery_a");
    assert.throws(
      () => callerFromToken({ uid: "parent_kasuni" }),
      (error: unknown) =>
        error instanceof ConversationAccessError && error.code === "unauthenticated",
    );
  });

  it("blocks an unrelated parent from creating or reading another student thread", async () => {
    const { api } = handlers();
    const liam = await api.create(nuwan, {
      childId: "student_liam",
      counterpartUid: "teacher_nethmi",
    });
    const createDenied = await denied(() =>
      api.create(kasuni, {
        childId: "student_liam",
        counterpartUid: "teacher_nethmi",
        nurseryId: "nursery_a",
        role: "parent",
      }),
    );
    assert.equal(createDenied.code, "privileged-field");
    const unrelated = await denied(() =>
      api.create(kasuni, {
        childId: "student_liam",
        counterpartUid: "teacher_nethmi",
      }),
    );
    assert.equal(unrelated.code, "unrelated-parent");
    const readDenied = await denied(() => api.get(kasuni, liam.id));
    assert.equal(readDenied.code, "unrelated-parent");
    const visible = await api.list(kasuni, {});
    assert.equal(visible.some((row) => row.childId === "student_liam"), false);
  });

  it("blocks an unassigned teacher and a wrong-nursery teacher", async () => {
    const { api, store } = handlers();
    const amaya = await api.create(nethmi, {
      childId: "student_amaya",
      counterpartUid: "parent_kasuni",
    });
    const sarahDenied = await denied(() =>
      api.create(sarah, {
        childId: "student_amaya",
        counterpartUid: "parent_kasuni",
      }),
    );
    assert.equal(sarahDenied.code, "unassigned-teacher");
    store.leakAll = true;
    const visible = await api.list(sarah, {});
    assert.equal(visible.length, 0);
    const otherDenied = await denied(() => api.get(otherTeacher, amaya.id));
    assert.equal(otherDenied.code, "wrong-nursery");
  });

  it("sets the message author from the token and rejects a spoofed sender", async () => {
    const { api } = handlers();
    const created = await api.create(kasuni, {
      childId: "student_amaya",
      counterpartUid: "teacher_nethmi",
    });
    const spoofed = await denied(() =>
      api.send(kasuni, {
        conversationId: created.id,
        content: "Hello",
        senderUid: "teacher_nethmi",
      }),
    );
    assert.equal(spoofed.code, "privileged-field");
    const message = await api.send(nethmi, {
      conversationId: created.id,
      content: "  Story time went well. ",
    });
    assert.equal(message.senderUid, "teacher_nethmi");
    assert.equal(message.childId, "student_amaya");
    assert.equal(message.content, "Story time went well.");
    const hidden = await denied(() => api.listMessages(sarah, created.id));
    assert.equal(hidden.code, "unassigned-teacher");
  });

  it("sorts out-of-order timestamps, pages history, and counts unread messages", () => {
    const later = message("m2", "2026-11-10T12:02:00.000Z", "teacher_nethmi");
    const earlier = message("m1", "2026-11-10T12:00:00.000Z", "teacher_nethmi");
    const mine = message("m3", "2026-11-10T12:03:00.000Z", "parent_kasuni");
    const sorted = [later, earlier, mine].sort(compareMessages);
    assert.deepEqual(sorted.map((row) => row.id), ["m1", "m2", "m3"]);
    const newest = pageMessages([later, earlier, mine], 2);
    assert.deepEqual(newest.map((row) => row.id), ["m2", "m3"]);
    const older = pageMessages([later, earlier, mine], 2, {
      createdAt: newest[0].createdAt,
      id: newest[0].id,
    });
    assert.deepEqual(older.map((row) => row.id), ["m1"]);
    assert.equal(unreadCount([earlier, later, mine], "parent_kasuni"), 2);
    assert.equal(
      unreadCount([earlier, later, mine], "parent_kasuni", {
        lastReadAt: later.createdAt,
        lastReadMessageId: later.id,
      }),
      0,
    );
  });

  it("rejects a nonmember send, embedded attachment bytes, and a repeated client id", async () => {
    const { api } = handlers();
    const created = await api.create(kasuni, {
      childId: "student_amaya",
      counterpartUid: "teacher_nethmi",
    });
    const deniedSend = await denied(() =>
      api.send(sarah, {
        conversationId: created.id,
        body: "I should not see this",
      }),
    );
    assert.equal(deniedSend.code, "unassigned-teacher");
    const bytes = await denied(() =>
      api.send(kasuni, {
        conversationId: created.id,
        body: "photo",
        attachment: { bytes: "AAAA", storagePath: "conversations/x/attachments/file" },
      }),
    );
    assert.equal(bytes.code, "invalid-argument");
    const spoofed = await denied(() =>
      api.send(kasuni, {
        conversationId: created.id,
        body: "Hello once",
        clientMessageId: "retry_1",
        senderUid: "teacher_nethmi",
      }),
    );
    assert.equal(spoofed.code, "privileged-field");
    const first = await api.send(kasuni, {
      conversationId: created.id,
      body: "Hello once",
      clientMessageId: "retry_1",
    });
    const second = await api.send(kasuni, {
      conversationId: created.id,
      body: "Hello once",
      clientMessageId: "retry_1",
    });
    assert.equal(second.id, first.id);
    assert.equal(second.senderUid, "parent_kasuni");
  });
});

function message(id: string, createdAt: string, senderUid: string): ScopedMessage {
  return {
    id,
    conversationId: "conv",
    nurseryId: "nursery_a",
    childId: "student_amaya",
    senderUid,
    content: id,
    body: id,
    createdAt,
  };
}
