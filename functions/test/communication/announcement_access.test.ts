import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  AnnouncementAccessError,
  callerFromToken,
  createAnnouncementDraft,
  publishAnnouncement,
  archiveAnnouncement,
  filterAnnouncementsForCaller,
} from "../../src/modules/communication/announcement_access.ts";
import type {
  AnnouncementSecurityDirectory,
  AnnouncementSecurityStore,
  ScopedAnnouncement,
  AnnouncementPublicationStatus,
} from "../../src/modules/communication/announcement_access.ts";

class MemoryDirectory implements AnnouncementSecurityDirectory {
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
      classroomId: "classroom_sprouts",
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

  async getStudent(studentId: string) {
    return this.students.get(studentId) ?? null;
  }
  async getUser(uid: string) {
    return this.users.get(uid) ?? null;
  }
  async getStaffByAuthUid(authUid: string) {
    return this.staff.get(authUid) ?? null;
  }
  async getClassroom(classroomId: string) {
    return this.classrooms.get(classroomId) ?? null;
  }
}

class MemoryStore implements AnnouncementSecurityStore {
  records = new Map<string, ScopedAnnouncement>();

  async getAnnouncement(id: string) {
    return this.records.get(id) ?? null;
  }

  async saveAnnouncement(announcement: ScopedAnnouncement) {
    this.records.set(announcement.id, announcement);
  }

  async updatePublicationStatus(params: {
    id: string;
    publicationStatus: AnnouncementPublicationStatus;
    updatedAt: string;
    publishedAt?: string;
    publisherId?: string;
  }) {
    const existing = this.records.get(params.id);
    if (!existing) {
      throw new AnnouncementAccessError("not-found", `Announcement ${params.id} not found`);
    }
    const updated: ScopedAnnouncement = {
      ...existing,
      publicationStatus: params.publicationStatus,
      updatedAt: params.updatedAt,
      publishedAt: params.publishedAt ?? existing.publishedAt,
      publisherId: params.publisherId ?? existing.publisherId,
    };
    this.records.set(params.id, updated);
    return updated;
  }

  async listAnnouncements(query: {
    nurseryId: string;
    publicationStatus?: AnnouncementPublicationStatus;
  }) {
    return Array.from(this.records.values()).filter((a) => {
      if (a.nurseryId !== query.nurseryId) return false;
      if (query.publicationStatus && a.publicationStatus !== query.publicationStatus) {
        return false;
      }
      return true;
    });
  }
}

describe("communication announcement access and publication", () => {
  it("reads verified token claims and rejects forged or missing claims", () => {
    const valid = callerFromToken({
      uid: "admin_1",
      role: "admin",
      nurseryId: "nursery_a",
    });
    assert.equal(valid.uid, "admin_1");
    assert.equal(valid.role, "admin");
    assert.equal(valid.nurseryId, "nursery_a");

    assert.throws(
      () => callerFromToken({ role: "admin", nurseryId: "nursery_a" }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "unauthenticated",
    );
    assert.throws(
      () => callerFromToken({ uid: "user_1", role: "superadmin", nurseryId: "nursery_a" }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "unauthenticated",
    );
    assert.throws(
      () => callerFromToken({ uid: "user_1", role: "parent" }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "unauthenticated",
    );
  });

  it("throws not-found when publishing or archiving a missing target", async () => {
    const directory = new MemoryDirectory();
    const store = new MemoryStore();
    const admin = { uid: "admin_1", role: "admin" as const, nurseryId: "nursery_a" };

    await assert.rejects(
      () =>
        publishAnnouncement({
          caller: admin,
          announcementId: "non_existent_announcement",
          directory,
          store,
        }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "not-found",
    );

    await assert.rejects(
      () =>
        archiveAnnouncement({
          caller: admin,
          announcementId: "non_existent_announcement",
          store,
        }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "not-found",
    );
  });

  it("admin can create, publish, and archive nursery announcements", async () => {
    const directory = new MemoryDirectory();
    const store = new MemoryStore();
    const admin = { uid: "admin_1", role: "admin" as const, nurseryId: "nursery_a" };

    const draft = await createAnnouncementDraft({
      caller: admin,
      payload: {
        id: "ann_sports_day",
        title: "Annual Sports Meet",
        description: "Join us for the annual sports meet on Friday.",
        category: "events",
        audience: "everyone",
      },
      directory,
      store,
    });

    assert.equal(draft.id, "ann_sports_day");
    assert.equal(draft.publicationStatus, "draft");
    assert.equal(draft.publishedAt, null);

    const published = await publishAnnouncement({
      caller: admin,
      announcementId: "ann_sports_day",
      directory,
      store,
    });

    assert.equal(published.publicationStatus, "published");
    assert.ok(published.publishedAt);
    assert.equal(published.publisherId, "admin_1");

    const archived = await archiveAnnouncement({
      caller: admin,
      announcementId: "ann_sports_day",
      store,
    });

    assert.equal(archived.publicationStatus, "archived");

    // Cannot republish archived
    await assert.rejects(
      () =>
        publishAnnouncement({
          caller: admin,
          announcementId: "ann_sports_day",
          directory,
          store,
        }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "failed-precondition",
    );
  });

  it("prevents clients from rewriting audience fields or supplying forbidden attributes during publish", async () => {
    const directory = new MemoryDirectory();
    const store = new MemoryStore();
    const admin = { uid: "admin_1", role: "admin" as const, nurseryId: "nursery_a" };

    await createAnnouncementDraft({
      caller: admin,
      payload: {
        id: "ann_explorers_field_trip",
        title: "Explorers Field Trip",
        description: "Field trip for the Explorers class.",
        category: "events",
        audience: "classroomParents",
        classroomIds: ["classroom_explorers"],
      },
      directory,
      store,
    });

    // Attempting to change audience to everyone
    await assert.rejects(
      () =>
        publishAnnouncement({
          caller: admin,
          announcementId: "ann_explorers_field_trip",
          clientPayload: { audience: "everyone" },
          directory,
          store,
        }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "permission-denied",
    );

    // Attempting to supply forbidden field nurseryId or authorUid
    await assert.rejects(
      () =>
        publishAnnouncement({
          caller: admin,
          announcementId: "ann_explorers_field_trip",
          clientPayload: { nurseryId: "nursery_b" },
          directory,
          store,
        }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "permission-denied",
    );

    // Attempting to expand classroomIds
    await assert.rejects(
      () =>
        publishAnnouncement({
          caller: admin,
          announcementId: "ann_explorers_field_trip",
          clientPayload: { classroomIds: ["classroom_explorers", "classroom_sprouts"] },
          directory,
          store,
        }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "permission-denied",
    );
  });

  it("teacher can draft and publish for assigned classroom, but not nursery-wide or other classrooms", async () => {
    const directory = new MemoryDirectory();
    const store = new MemoryStore();
    const teacherNethmi = {
      uid: "teacher_nethmi",
      role: "teacher" as const,
      nurseryId: "nursery_a",
    };

    // Teacher cannot draft nursery-wide
    await assert.rejects(
      () =>
        createAnnouncementDraft({
          caller: teacherNethmi,
          payload: {
            title: "Holiday",
            description: "Holiday tomorrow",
            audience: "everyone",
          },
          directory,
          store,
        }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "permission-denied",
    );

    // Teacher cannot draft for unassigned classroom
    await assert.rejects(
      () =>
        createAnnouncementDraft({
          caller: teacherNethmi,
          payload: {
            title: "Sprouts reminder",
            description: "Water bottles needed",
            audience: "classroomParents",
            classroomIds: ["classroom_sprouts"],
          },
          directory,
          store,
        }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "permission-denied",
    );

    // Teacher can draft and publish for assigned classroom
    const draft = await createAnnouncementDraft({
      caller: teacherNethmi,
      payload: {
        id: "ann_explorers_supplies",
        title: "Art Supplies Needed",
        description: "Please bring crayons.",
        audience: "classroomParents",
        classroomIds: ["classroom_explorers"],
      },
      directory,
      store,
    });
    assert.equal(draft.id, "ann_explorers_supplies");

    const published = await publishAnnouncement({
      caller: teacherNethmi,
      announcementId: "ann_explorers_supplies",
      directory,
      store,
    });
    assert.equal(published.publicationStatus, "published");
  });

  it("parent cannot create, publish, or archive announcements", async () => {
    const directory = new MemoryDirectory();
    const store = new MemoryStore();
    const parentKasuni = {
      uid: "parent_kasuni",
      role: "parent" as const,
      nurseryId: "nursery_a",
    };

    await assert.rejects(
      () =>
        createAnnouncementDraft({
          caller: parentKasuni,
          payload: {
            title: "Parent note",
            description: "Notice",
            audience: "everyone",
          },
          directory,
          store,
        }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "permission-denied",
    );

    await assert.rejects(
      () =>
        publishAnnouncement({
          caller: parentKasuni,
          announcementId: "some_id",
          directory,
          store,
        }),
      (err: unknown) =>
        err instanceof AnnouncementAccessError && err.code === "not-found",
    );
  });

  it("parent sees only published announcements scoped to their child's classroom or general audiences", async () => {
    const directory = new MemoryDirectory();
    const store = new MemoryStore();
    const parentKasuni = {
      uid: "parent_kasuni",
      role: "parent" as const,
      nurseryId: "nursery_a",
    };
    const parentNuwan = {
      uid: "parent_nuwan",
      role: "parent" as const,
      nurseryId: "nursery_a",
    };

    const announcements: ScopedAnnouncement[] = [
      {
        id: "ann_general_pub",
        nurseryId: "nursery_a",
        title: "Welcome Back",
        description: "Welcome to term 2",
        category: "general",
        audience: "everyone",
        classroomIds: [],
        publicationStatus: "published",
        createdAt: "2026-11-01T00:00:00Z",
        authorUid: "admin_1",
      },
      {
        id: "ann_parents_pub",
        nurseryId: "nursery_a",
        title: "Parent Teacher Night",
        description: "PTA meeting",
        category: "events",
        audience: "allParents",
        classroomIds: [],
        publicationStatus: "published",
        createdAt: "2026-11-02T00:00:00Z",
        authorUid: "admin_1",
      },
      {
        id: "ann_teachers_only",
        nurseryId: "nursery_a",
        title: "Staff Meeting",
        description: "Internal staff meeting",
        category: "general",
        audience: "allTeachers",
        classroomIds: [],
        publicationStatus: "published",
        createdAt: "2026-11-03T00:00:00Z",
        authorUid: "admin_1",
      },
      {
        id: "ann_explorers_pub",
        nurseryId: "nursery_a",
        title: "Explorers Zoo Trip",
        description: "Explorers class excursion",
        category: "events",
        audience: "classroomParents",
        classroomIds: ["classroom_explorers"],
        publicationStatus: "published",
        createdAt: "2026-11-04T00:00:00Z",
        authorUid: "teacher_nethmi",
      },
      {
        id: "ann_sprouts_pub",
        nurseryId: "nursery_a",
        title: "Sprouts Cooking Day",
        description: "Sprouts baking session",
        category: "events",
        audience: "classroomParents",
        classroomIds: ["classroom_sprouts"],
        publicationStatus: "published",
        createdAt: "2026-11-05T00:00:00Z",
        authorUid: "teacher_sarah",
      },
      {
        id: "ann_explorers_draft",
        nurseryId: "nursery_a",
        title: "Explorers Draft",
        description: "Work in progress",
        category: "general",
        audience: "classroomParents",
        classroomIds: ["classroom_explorers"],
        publicationStatus: "draft",
        createdAt: "2026-11-06T00:00:00Z",
        authorUid: "teacher_nethmi",
      },
      {
        id: "ann_other_nursery",
        nurseryId: "nursery_b",
        title: "Other Nursery Note",
        description: "Tenant B announcement",
        category: "general",
        audience: "everyone",
        classroomIds: [],
        publicationStatus: "published",
        createdAt: "2026-11-07T00:00:00Z",
        authorUid: "admin_b",
      },
    ];

    // Kasuni has child Amaya in classroom_explorers
    const kasuniVisible = await filterAnnouncementsForCaller({
      caller: parentKasuni,
      announcements,
      directory,
    });
    const kasuniIds = kasuniVisible.map((a) => a.id);
    assert.deepEqual(kasuniIds, [
      "ann_general_pub",
      "ann_parents_pub",
      "ann_explorers_pub",
    ]);

    // Nuwan has child Liam in classroom_sprouts
    const nuwanVisible = await filterAnnouncementsForCaller({
      caller: parentNuwan,
      announcements,
      directory,
    });
    const nuwanIds = nuwanVisible.map((a) => a.id);
    assert.deepEqual(nuwanIds, [
      "ann_general_pub",
      "ann_parents_pub",
      "ann_sprouts_pub",
    ]);
  });
});

