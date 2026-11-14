# Communication backend — In-App Notifications & FCM Architecture

Task 4 implements recipient-owned in-app notification persistence (`notifications/{id}`) and defines the contract for future Firebase Cloud Messaging (FCM) push integration.

## 1. Firestore In-App Schema

`notifications/{id}`
- `id`: deterministic identifier for fan-out (`notif_${sourceType}_${sourceId}_${recipientUid}`) or stable string ID.
- `recipientUid`: verified recipient Auth UID (matches `request.auth.uid`).
- `nurseryId`: verified tenant ID from token claims.
- `category` / `type`: `messages | activities | announcements | events | payments | safety`.
- `title`: notification headline.
- `body`: notification text body.
- `priority`: `standard | important | safety`.
- `timestamp` / `createdAt`: creation timestamp.
- `isRead`: boolean flag.
- `readAt`: timestamp when marked read (null when unread).
- `relatedId` / `targetReference`: target entity ID.
- `target`: safe deep-link metadata object:
  - `type`: resource type (`conversation`, `announcement`, `event`, `safety`).
  - `id`: resource ID.
  - `deepLink`: sanitized internal route (e.g. `smartnest:///conversations/conv_123` or `/conversations/conv_123`).
    - *Security sanitizer*: Disallows open redirects, `http:`, `https:`, or `javascript:` schemes.
- `deliveryStatus`: `'in_app_persisted'` indicating successful in-app record creation.
- `externalDeliveryStatus`: `'not_sent' | 'pending' | 'delivered' | 'failed'`.

## 2. Decoupling In-App Persistence from External Push

> [!IMPORTANT]
> **External Delivery Decoupling:**
> Creating a Firestore document in `notifications/{id}` does **not** mean an alert has been delivered to the user's external device.
> `externalDeliveryStatus` remains `'not_sent'` until an authorized server Cloud Function dispatches the push payload via Firebase Admin Messaging SDK and receives an FCM delivery receipt.

## 3. FCM Device Token Registration

Device push tokens are stored in a private subcollection owned by each user:
`users/{uid}/fcm_tokens/{tokenId}`

Fields:
- `token`: string (FCM device registration token).
- `nurseryId`: verified nursery ID.
- `platform`: `android | ios | web`.
- `device`: client device model / OS version (optional).
- `updatedAt`: server timestamp.
- `createdAt`: server timestamp.

Security Rules enforce that clients can only read and write to their own token subcollection:
```rules
match /users/{uid}/fcm_tokens/{tokenId} {
  allow read, write: if signedIn()
    && request.auth.uid == uid
    && claimNursery() == get(userPath(uid)).data.nurseryId;
}
```

## 4. Idempotent Fan-out & Duplicate Prevention

When a broadcast event (such as an announcement or emergency alert) occurs:
1. `fanOutInAppNotifications` deduplicates the recipient UID list.
2. Generates deterministic document IDs: `notif_${sourceType}_${sourceId}_${recipientUid}`.
3. Checks if the notification already exists before writing. If it already exists, the existing document is preserved (preventing unread resets).
4. Retried invocations or duplicate trigger events never produce multiple notification documents for the same recipient.

## 5. Live Backend Integration

Flutter applications connect via `CommunicationLiveBackend.notifications`:
```dart
final notificationRepo = CommunicationLiveBackend.notifications(
  readClaims: () => authService.getIdTokenClaims(),
  firestore: FirebaseFirestore.instance,
);

// Stream notifications and unread badge count
final notificationsStream = notificationRepo.watchNotifications();
final unreadCountStream = notificationRepo.watchUnreadCount();

// Transitions
await notificationRepo.markAsRead(notificationId);
await notificationRepo.markAllAsRead();
await notificationRepo.dismiss(notificationId);
```

## 6. Coordinator Integration Requirements

1. Add `firebase_messaging` to root `pubspec.yaml` when push notifications are activated.
2. Merge the rules proposal in `docs/backend/communication/firestore.rules.proposal` into `firestore.rules`.
3. Merge composite index proposals in `docs/backend/communication/firestore.indexes.proposal.json` into `firestore.indexes.json`.
4. Implement the privileged FCM dispatch Cloud Function in `functions/src/index.ts` listening to `notifications/{id}` on write or via direct admin callable, querying `users/{recipientUid}/fcm_tokens` to deliver pushes via `admin.messaging().sendEachForMulticast()`.

