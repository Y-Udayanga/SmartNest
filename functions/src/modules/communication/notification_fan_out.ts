/**
 * Server-side notification fan-out, in-app persistence, and unread transitions.
 *
 * Implements recipient-owned notifications/{id} according to the frozen v1 schema:
 * - recipientUid, type/category, readAt, relatedId, and safe deep-link metadata.
 * - Idempotent fan-out: duplicate triggers yield exactly one notification per recipient.
 * - Decouples in-app persistence from external push delivery (FCM). Never marks
 *   an alert as delivered externally simply because a document was persisted.
 */

export interface VerifiedCaller {
  uid: string;
  role: "parent" | "teacher" | "admin";
  nurseryId: string;
}

export type NotificationCategory =
  | "messages"
  | "activities"
  | "announcements"
  | "events"
  | "payments"
  | "safety";

export type NotificationPriority = "standard" | "important" | "safety";

export interface SafeNotificationTarget {
  type?: string;
  id?: string;
  deepLink?: string;
}

export interface ScopedNotification {
  id: string;
  recipientUid: string;
  nurseryId: string;
  type: NotificationCategory;
  category: NotificationCategory;
  title: string;
  body: string;
  priority: NotificationPriority;
  timestamp: string;
  createdAt: string;
  isRead: boolean;
  readAt: string | null;
  relatedId?: string;
  targetReference?: string;
  target?: SafeNotificationTarget;
  deliveryStatus: "in_app_persisted";
  externalDeliveryStatus: "not_sent" | "pending" | "delivered" | "failed";
}

export interface FcmTokenRecord {
  tokenId: string;
  uid: string;
  nurseryId: string;
  token: string;
  platform: "android" | "ios" | "web";
  device?: string;
  updatedAt: string;
}

export interface NotificationStore {
  getNotification(id: string): Promise<ScopedNotification | null>;
  saveNotification(notification: ScopedNotification): Promise<void>;
  updateNotificationReadStatus(params: {
    id: string;
    isRead: boolean;
    readAt: string | null;
  }): Promise<ScopedNotification>;
  listNotificationsForRecipient(params: {
    recipientUid: string;
    nurseryId: string;
  }): Promise<ScopedNotification[]>;
  deleteNotification(id: string): Promise<void>;
}

export class NotificationAccessError extends Error {
  code:
    | "unauthenticated"
    | "permission-denied"
    | "not-found"
    | "invalid-argument";

  constructor(
    code:
      | "unauthenticated"
      | "permission-denied"
      | "not-found"
      | "invalid-argument",
    message: string,
  ) {
    super(message);
    this.name = "NotificationAccessError";
    this.code = code;
  }
}

const ALLOWED_DEEP_LINK_PREFIXES = [
  "/conversations",
  "/announcements",
  "/events",
  "/safety",
  "/payments",
];

export function sanitizeDeepLink(link?: string | null): string | undefined {
  if (!link || !link.trim()) return undefined;
  const trimmed = link.trim();

  if (trimmed.startsWith("/")) {
    const isAllowed = ALLOWED_DEEP_LINK_PREFIXES.some((p) =>
      trimmed.startsWith(p),
    );
    return isAllowed ? trimmed : undefined;
  }

  try {
    const parsed = new URL(trimmed);
    if (parsed.protocol.toLowerCase() !== "smartnest:") {
      return undefined; // Reject http, https, javascript, data, etc.
    }
    const path = parsed.pathname.startsWith("/")
      ? parsed.pathname
      : `/${parsed.pathname}`;
    const isAllowed = ALLOWED_DEEP_LINK_PREFIXES.some((p) =>
      path.startsWith(p),
    );
    return isAllowed ? trimmed : undefined;
  } catch {
    return undefined;
  }
}

/**
 * Idempotently fans out an in-app notification to a list of recipient UIDs.
 *
 * Produces deterministic IDs (`notif_${sourceType}_${sourceId}_${recipientUid}`)
 * so retried execution does not duplicate documents.
 *
 * Crucially: deliveryStatus is 'in_app_persisted' and externalDeliveryStatus
 * remains 'not_sent'. Creating a Firestore doc NEVER marks external delivery.
 */
export async function fanOutInAppNotifications(params: {
  nurseryId: string;
  sourceType: string;
  sourceId: string;
  category: NotificationCategory;
  recipientUids: string[];
  title: string;
  body: string;
  priority?: NotificationPriority;
  relatedId?: string;
  deepLink?: string;
  store: NotificationStore;
}): Promise<ScopedNotification[]> {
  const {
    nurseryId,
    sourceType,
    sourceId,
    category,
    recipientUids,
    title,
    body,
    priority = "standard",
    relatedId,
    deepLink,
    store,
  } = params;

  if (!nurseryId.trim()) {
    throw new NotificationAccessError(
      "invalid-argument",
      "nurseryId is required.",
    );
  }

  // Deduplicate recipient list
  const uniqueRecipients = Array.from(new Set(recipientUids.filter((u) => u.trim())));
  const now = new Date().toISOString();
  const sanitizedLink = sanitizeDeepLink(deepLink);

  const results: ScopedNotification[] = [];

  for (const recipientUid of uniqueRecipients) {
    const deterministicId = `notif_${sourceType}_${sourceId}_${recipientUid}`;

    const existing = await store.getNotification(deterministicId);
    if (existing) {
      // Already exists - idempotent no-op, preserving existing read state
      results.push(existing);
      continue;
    }

    const notification: ScopedNotification = {
      id: deterministicId,
      recipientUid,
      nurseryId,
      type: category,
      category,
      title: title.trim(),
      body: body.trim(),
      priority,
      timestamp: now,
      createdAt: now,
      isRead: false,
      readAt: null,
      relatedId: relatedId ?? sourceId,
      targetReference: relatedId ?? sourceId,
      target: {
        type: category,
        id: relatedId ?? sourceId,
        deepLink: sanitizedLink,
      },
      // In-app persistence is completed, but external push is NOT delivered
      deliveryStatus: "in_app_persisted",
      externalDeliveryStatus: "not_sent",
    };

    await store.saveNotification(notification);
    results.push(notification);
  }

  return results;
}

/**
 * Transitions notification state from unread to read.
 * Enforces recipient-only access and tenant matching.
 */
export async function markNotificationAsRead(params: {
  caller: VerifiedCaller;
  notificationId: string;
  store: NotificationStore;
}): Promise<ScopedNotification> {
  const { caller, notificationId, store } = params;

  const existing = await store.getNotification(notificationId);
  if (!existing) {
    throw new NotificationAccessError(
      "not-found",
      `Notification "${notificationId}" not found.`,
    );
  }

  // Recipient-only access check
  if (existing.recipientUid !== caller.uid) {
    throw new NotificationAccessError(
      "permission-denied",
      "Users can only read or update their own notifications.",
    );
  }

  if (existing.nurseryId !== caller.nurseryId) {
    throw new NotificationAccessError(
      "permission-denied",
      "Notification nursery mismatch.",
    );
  }

  if (existing.isRead && existing.readAt) {
    return existing; // Already read
  }

  const now = new Date().toISOString();
  return store.updateNotificationReadStatus({
    id: notificationId,
    isRead: true,
    readAt: now,
  });
}

/**
 * Lists notifications strictly for the caller's UID and nurseryId.
 */
export async function listCallerNotifications(params: {
  caller: VerifiedCaller;
  store: NotificationStore;
  category?: NotificationCategory;
}): Promise<ScopedNotification[]> {
  const { caller, store, category } = params;

  const list = await store.listNotificationsForRecipient({
    recipientUid: caller.uid,
    nurseryId: caller.nurseryId,
  });

  if (category) {
    return list.filter((n) => n.category === category);
  }
  return list;
}

