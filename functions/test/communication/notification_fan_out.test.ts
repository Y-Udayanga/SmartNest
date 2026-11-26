import assert from "node:assert/strict";
import { describe, it } from "node:test";
import {
  NotificationAccessError,
  fanOutInAppNotifications,
  markNotificationAsRead,
  listCallerNotifications,
  sanitizeDeepLink,
} from "../../src/modules/communication/notification_fan_out.ts";
import type {
  NotificationStore,
  ScopedNotification,
} from "../../src/modules/communication/notification_fan_out.ts";

class MemoryNotificationStore implements NotificationStore {
  records = new Map<string, ScopedNotification>();

  async getNotification(id: string) {
    return this.records.get(id) ?? null;
  }

  async saveNotification(notification: ScopedNotification) {
    this.records.set(notification.id, notification);
  }

  async updateNotificationReadStatus(params: {
    id: string;
    isRead: boolean;
    readAt: string | null;
  }) {
    const existing = this.records.get(params.id);
    if (!existing) {
      throw new NotificationAccessError("not-found", "Notification not found");
    }
    const updated: ScopedNotification = {
      ...existing,
      isRead: params.isRead,
      readAt: params.readAt,
    };
    this.records.set(params.id, updated);
    return updated;
  }

  async listNotificationsForRecipient(params: {
    recipientUid: string;
    nurseryId: string;
  }) {
    return Array.from(this.records.values()).filter(
      (n) =>
        n.recipientUid === params.recipientUid &&
        n.nurseryId === params.nurseryId,
    );
  }

  async deleteNotification(id: string) {
    this.records.delete(id);
  }
}

describe("communication notification fan-out and recipient access", () => {
  it("idempotently fans out notifications with deterministic IDs and no duplicates", async () => {
    const store = new MemoryNotificationStore();

    // Fan-out with duplicate UIDs in recipient list
    const firstRun = await fanOutInAppNotifications({
      nurseryId: "nursery_a",
      sourceType: "announcement",
      sourceId: "ann_100",
      category: "announcements",
      recipientUids: ["parent_kasuni", "parent_nuwan", "parent_kasuni"], // duplicate
      title: "Holiday Reminder",
      body: "Nursery closed on Monday",
      store,
    });

    // Should create exactly 2 notifications (1 for Kasuni, 1 for Nuwan)
    assert.equal(firstRun.length, 2);
    assert.equal(store.records.size, 2);

    const kasuniNotif = await store.getNotification(
      "notif_announcement_ann_100_parent_kasuni",
    );
    assert.ok(kasuniNotif);
    assert.equal(kasuniNotif.recipientUid, "parent_kasuni");
    assert.equal(kasuniNotif.isRead, false);
    assert.equal(kasuniNotif.deliveryStatus, "in_app_persisted");
    assert.equal(kasuniNotif.externalDeliveryStatus, "not_sent");

    // Second run: retrying the same event
    const secondRun = await fanOutInAppNotifications({
      nurseryId: "nursery_a",
      sourceType: "announcement",
      sourceId: "ann_100",
      category: "announcements",
      recipientUids: ["parent_kasuni", "parent_nuwan"],
      title: "Holiday Reminder",
      body: "Nursery closed on Monday",
      store,
    });

    // Count in store remains exactly 2 - no duplicates created
    assert.equal(secondRun.length, 2);
    assert.equal(store.records.size, 2);
  });

  it("never marks an alert as delivered externally just because a doc was created", async () => {
    const store = new MemoryNotificationStore();

    const notifs = await fanOutInAppNotifications({
      nurseryId: "nursery_a",
      sourceType: "safety",
      sourceId: "alert_fire_drill",
      category: "safety",
      recipientUids: ["parent_kasuni"],
      title: "Fire Drill Scheduled",
      body: "Safety exercise at 10 AM",
      priority: "safety",
      store,
    });

    assert.equal(notifs.length, 1);
    const n = notifs[0];
    assert.equal(n.deliveryStatus, "in_app_persisted");
    assert.equal(n.externalDeliveryStatus, "not_sent");
  });

  it("enforces recipient-only access on read transitions", async () => {
    const store = new MemoryNotificationStore();

    await fanOutInAppNotifications({
      nurseryId: "nursery_a",
      sourceType: "messages",
      sourceId: "msg_200",
      category: "messages",
      recipientUids: ["parent_kasuni"],
      title: "New Message",
      body: "You have a new message",
      store,
    });

    const notifId = "notif_messages_msg_200_parent_kasuni";

    // Other parent cannot mark it as read
    await assert.rejects(
      () =>
        markNotificationAsRead({
          caller: {
            uid: "parent_nuwan",
            role: "parent",
            nurseryId: "nursery_a",
          },
          notificationId: notifId,
          store,
        }),
      (err: unknown) =>
        err instanceof NotificationAccessError &&
        err.code === "permission-denied",
    );

    // Intended recipient can mark as read
    const updated = await markNotificationAsRead({
      caller: {
        uid: "parent_kasuni",
        role: "parent",
        nurseryId: "nursery_a",
      },
      notificationId: notifId,
      store,
    });

    assert.equal(updated.isRead, true);
    assert.ok(updated.readAt);

    // Another attempt returns already read
    const alreadyRead = await markNotificationAsRead({
      caller: {
        uid: "parent_kasuni",
        role: "parent",
        nurseryId: "nursery_a",
      },
      notificationId: notifId,
      store,
    });
    assert.equal(alreadyRead.isRead, true);
  });

  it("sanitizes unsafe deep link targets and preserves valid app routes", () => {
    assert.equal(
      sanitizeDeepLink("/conversations/conv_123"),
      "/conversations/conv_123",
    );
    assert.equal(
      sanitizeDeepLink("smartnest:///conversations/conv_123"),
      "smartnest:///conversations/conv_123",
    );
    assert.equal(
      sanitizeDeepLink("/announcements/ann_100"),
      "/announcements/ann_100",
    );

    // Malicious or unauthorized external redirects stripped
    assert.equal(sanitizeDeepLink("https://evil.com/phish"), undefined);
    assert.equal(sanitizeDeepLink("javascript:alert(1)"), undefined);
    assert.equal(sanitizeDeepLink("data:text/html,..."), undefined);
    assert.equal(sanitizeDeepLink("/unknown_private_route"), undefined);
  });

  it("lists only notifications matching caller UID and nurseryId", async () => {
    const store = new MemoryNotificationStore();

    await fanOutInAppNotifications({
      nurseryId: "nursery_a",
      sourceType: "events",
      sourceId: "ev_1",
      category: "events",
      recipientUids: ["parent_kasuni"],
      title: "Sports Day",
      body: "Sports day on Friday",
      store,
    });

    await fanOutInAppNotifications({
      nurseryId: "nursery_b",
      sourceType: "events",
      sourceId: "ev_2",
      category: "events",
      recipientUids: ["parent_kasuni"], // same UID in another nursery
      title: "Other Nursery",
      body: "Other Nursery event",
      store,
    });

    const list = await listCallerNotifications({
      caller: {
        uid: "parent_kasuni",
        role: "parent",
        nurseryId: "nursery_a",
      },
      store,
    });

    assert.equal(list.length, 1);
    assert.equal(list[0].id, "notif_events_ev_1_parent_kasuni");
  });
});

