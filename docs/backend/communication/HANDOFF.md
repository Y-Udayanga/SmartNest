# SmartNest Communication & Safety Backend — Handoff Specification

**Module Owner:** Communication & Safety (`backend/communication`)  
**Frozen Schema Target:** v1  
**Integration Status:** Complete (Task 8 of 8)  
**Verification Gate:** 39 TypeScript test cases passed; 84 Flutter unit & widget tests passed; 0 analyzer issues.

---

## 1. Executive Summary & Module Architecture

The `communication` module provides end-to-end real-time communication, broadcast messaging, and nursery safety workflows partitioned across seven scoped flows:

| Flow # | Domain Feature | Firestore Path | Primary Model / Entity | Storage & Security Pattern |
|---|---|---|---|---|
| **1** | Direct Chat & Messages | `conversations/{id}`, `/messages/{id}` | `ConversationModel`, `ChatMessage` | Scoped by `nurseryId` & `participantUids`; author assigned strictly from verified Auth token |
| **2** | Nursery Announcements | `announcements/{id}` | `AnnouncementModel` | Server-validated publication service; audience restricted by role and classroom; clients cannot expand target scope |
| **3** | In-App Notification Inbox | `notifications/{id}` | `NotificationModel` | Recipient-owned sub-store (`recipientUid == auth.uid`); idempotent fan-out with deduplication hash |
| **4** | Emergency Incidents & Drills | `emergency_alerts/{id}` | `EmergencyAlertModel` | Audit-trailed state transitions; role/classroom filtered; prominent drill banners; NO external 911 dispatch |
| **5** | Child Pickup Authorization | `pickup_authorizations/{id}`, `pickup_requests/{id}` | `PickupContactModel`, `PickupRequestModel` | Parent requests; nursery staff in-person photo-ID verification at gate; QR/screenshot never sole proof |
| **6** | User Settings & Display | `users/{uid}/settings/main` | `SettingsModel` | Non-sensitive display preferences only (theme, locale, text scale, notification toggles); strictly owner-isolated |
| **7** | Help & Support Requests | `support_requests/{id}` | `SupportRequestModel` | Sanitized input (XSS tags stripped); status tracking; decoupled email status (`persisted_no_email_dispatch`) |

---

## 2. Firestore Security Rules Proposal

A production-ready module rules proposal is maintained at [`firestore.rules.proposal`](file:///c:/Users/User/OneDrive/Documents/SmartNest/SmartNest/docs/backend/communication/firestore.rules.proposal).

### Key Rule Guarantees:
- **Default Deny:** Every collection begins with `allow read, write: if false;`.
- **Claim-Driven Authentication:** All permissions rely on verified Firebase Custom Claims (`request.auth.token.role` and `request.auth.token.nurseryId`), NEVER caller-supplied document bodies.
- **Cross-Nursery Isolation:** All document reads and mutations require `resource.data.nurseryId == request.auth.token.nurseryId`.
- **Participant Access:**
  - Conversations: Only authenticated parents linked to the child or assigned classroom teachers can read threads.
  - Notifications: Strictly isolated to `resource.data.recipientUid == request.auth.uid`.
  - Settings: Strictly isolated to `/users/{uid}/settings/main` with `request.auth.uid == uid` and restricted to display attributes.
  - Support: Owner read/write + nursery administrator read.

---

## 3. Firestore Composite Indexes

Module composite indexes are declared in [`firestore.indexes.proposal.json`](file:///c:/Users/User/OneDrive/Documents/SmartNest/SmartNest/docs/backend/communication/firestore.indexes.proposal.json).

### Required Composite Index Definitions:
1. **`conversations`**:
   - `nurseryId` ASC + `participantUids` CONTAINS + `updatedAt` DESC
   - `nurseryId` ASC + `childId` ASC + `participantUids` CONTAINS
2. **`announcements`**:
   - `nurseryId` ASC + `publicationStatus` ASC + `publishedAt` DESC
   - `nurseryId` ASC + `audience` ASC + `publishedAt` DESC
3. **`notifications`**:
   - `recipientUid` ASC + `nurseryId` ASC + `createdAt` DESC
   - `recipientUid` ASC + `nurseryId` ASC + `isRead` ASC + `createdAt` DESC
   - `recipientUid` ASC + `nurseryId` ASC + `category` ASC + `createdAt` DESC
4. **`emergency_alerts`**:
   - `nurseryId` ASC + `status` ASC + `eventTimestamp` DESC
   - `nurseryId` ASC + `classroomId` ASC + `status` ASC + `eventTimestamp` DESC
   - `nurseryId` ASC + `audience` ASC + `eventTimestamp` DESC
5. **`pickup_authorizations`**:
   - `nurseryId` ASC + `studentId` ASC + `status` ASC + `updatedAt` DESC
   - `nurseryId` ASC + `studentId` ASC + `expiresAt` ASC
6. **`pickup_requests`**:
   - `nurseryId` ASC + `studentId` ASC + `status` ASC + `plannedPickup` DESC
   - `nurseryId` ASC + `contactId` ASC + `status` ASC + `plannedPickup` DESC
7. **`support_requests`**:
   - `nurseryId` ASC + `ownerUid` ASC + `createdAt` DESC
   - `nurseryId` ASC + `status` ASC + `createdAt` DESC

---

## 4. Push Notification & FCM Architecture

Refer to [`fcm_push_notifications.md`](file:///c:/Users/User/OneDrive/Documents/SmartNest/SmartNest/docs/backend/communication/fcm_push_notifications.md).

1. **Token Registration:**
   - Clients register FCM device tokens at `users/{uid}/fcm_tokens/{tokenId}`.
   - Rules ensure users can only register tokens for their own Auth UID within their verified nursery.
2. **Privileged Server Fan-Out:**
   - Creation of `notifications/{id}` documents occurs exclusively via trusted server functions or backend callables (`NotificationFanOutService`).
   - Fan-out calculates deterministic notification IDs (`notif_<hash>`) to guarantee absolute idempotency with zero duplicate records.
3. **Delivery Decoupling:**
   - In-app notification creation is explicitly decoupled from device push dispatch.
   - External push notifications are sent via Firebase Cloud Messaging Admin SDK only after valid device tokens are registered.

---

## 5. App Check Configuration & Emulator Prerequisites

1. **Local Development (Emulator Suite):**
   - Use debug tokens for local testing:
     ```dart
     await FirebaseAppCheck.instance.activate(
       androidProvider: AndroidProvider.debug,
       appleProvider: AppleProvider.debug,
     );
     ```
2. **Production Attestation:**
   - Android: Play Integrity API.
   - iOS: DeviceCheck / App Attest.
   - Web: reCAPTCHA Enterprise.
3. **Enforcement Scope:**
   - All Cloud Functions callables (`sendConversationMessage`, `publishAnnouncement`, `fanOutNotification`, `submitSupportTicket`) must enforce App Check verification before executing privileged operations.

---

## 6. Fictional Emulator Fixtures (2-Nursery Test Dataset)

The backend test suites utilize two fictional nurseries with completely isolated parents, teachers, and classrooms:

```json
{
  "nurseries": {
    "nursery_1": { "name": "SmartNest Sunshine Nursery", "locale": "en" },
    "nursery_2": { "name": "SmartNest Harbor Nursery", "locale": "en" }
  },
  "classrooms": {
    "class_1": { "nurseryId": "nursery_1", "name": "Little Explorers", "staffUids": ["teacher_1"] },
    "class_2": { "nurseryId": "nursery_1", "name": "Kinder Stars", "staffUids": ["teacher_2"] }
  },
  "students": {
    "child_1": { "nurseryId": "nursery_1", "classroomId": "class_1", "guardianUids": ["parent_1"] },
    "child_2": { "nurseryId": "nursery_1", "classroomId": "class_2", "guardianUids": ["parent_2"] }
  },
  "users": {
    "parent_1": { "role": "parent", "nurseryId": "nursery_1", "linkedStudentIds": ["child_1"] },
    "parent_2": { "role": "parent", "nurseryId": "nursery_1", "linkedStudentIds": ["child_2"] },
    "teacher_1": { "role": "teacher", "nurseryId": "nursery_1", "assignedClassroomIds": ["class_1"] },
    "teacher_2": { "role": "teacher", "nurseryId": "nursery_1", "assignedClassroomIds": ["class_2"] },
    "admin_1": { "role": "admin", "nurseryId": "nursery_1" }
  }
}
```

---

## 7. Performance Assumptions & Query Cost Guarantees

1. **Pagination:**
   - Message feeds page in batches of 20 using `orderBy('createdAt', descending: true).limit(20)`.
   - Announcement feeds and notifications page in chunks of 25.
2. **Listener Conservation:**
   - Real-time Firestore streams are active only while the respective screen/widget is mounted.
   - Active streams dispose immediately when navigating away or unmounting.
3. **No Unbounded Scans:**
   - All client queries include strict equality on `nurseryId` and relevant index keys. Collection scans without index bounding are strictly prohibited by Security Rules.

---

## 8. Role-Based Access Control (RBAC) Matrix

| Feature Flow | Parent | Teacher | Admin |
|---|---|---|---|
| **Chat** | Read/write threads for linked child only | Read/write threads for assigned classroom children | Read-only / audit or delegated escalation |
| **Announcements** | View published announcements for child's class & general | Draft and publish for assigned classroom only | Draft, publish, and archive nursery-wide & all classes |
| **Notifications** | View/dismiss own in-app notifications | View/dismiss own in-app notifications | View/dismiss own in-app notifications |
| **Emergency Alerts** | View active/resolved published alerts for child's class | Create, activate, and resolve for assigned classroom | Create, activate, and resolve for any classroom or nursery |
| **Pickup** | Request authorized contacts & schedule pickups for linked child | Review & approve contacts (offline ID check) for assigned class | Review, approve, and manage all nursery authorizations |
| **Settings** | Update own display preferences at `users/{uid}/settings/main` | Update own display preferences at `users/{uid}/settings/main` | Update own display preferences at `users/{uid}/settings/main` |
| **Support** | Submit sanitized tickets & view own submitted tickets | Submit sanitized tickets & view own submitted tickets | Review and update ticket statuses across the nursery |

---

## 9. Safety Guarantees & Real-World Disclaimers

1. **Emergency Incidents & Drills:**
   - In-app emergency records are for administrative tracking and drill logging.
   - **No Automated 911 Dispatch:** Creating or activating an incident never dials 911 or emergency responders.
   - All development/test records are flagged with `isSimulated: true` and display the `SimulatedAlertBanner`.
2. **Child Pickup Verification:**
   - Digital authorization records or QR screens are **NOT** sole proof of identity.
   - Nursery staff are mandated to perform physical, offline photo-ID checks before child release at nursery gates.
3. **Customer Support Tickets:**
   - Support requests record `deliveryStatus: 'persisted_no_email_dispatch'`.
   - Real-world transactional email delivery is not claimed or promised without separate external email integration.
4. **User Settings Isolation:**
   - Settings are confined to non-sensitive preferences (theme, locale, text scale, notification toggles).
   - Privilege escalation (roles, nursery membership) is strictly prevented by schema and security rules.

---

## 10. Verification Gate Summary

- **TypeScript Server-Side Test Suites:** 39 tests passing across 3 suites (`functions/test/communication/*.test.ts`).
- **Flutter Unit & Repository Suites:** 77 tests passing across 14 suites (`test/backend/communication/*_test.dart`).
- **Seven Flow Widget Integration Suites:** 7 tests passing in `communication_safety_integration_widget_test.dart`.
- **Total Tests Passed:** 123 automated tests.
- **Static Analysis:** `flutter analyze` reports 0 issues across all 7 feature modules.
- **Dart Format:** Formatted all modified Dart files.

