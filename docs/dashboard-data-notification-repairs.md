# Dashboard data and notification repairs — November 16, 2026

Parent attendance now reads the teacher-written timestamp and canonical document
ID. Parent announcement, calendar and summary queries include the visibility
constraints required by Firestore rules. Five composite indexes are tracked in
`firestore.indexes.json` and deployed. All 13 scoped parent query checks returned
HTTP 200 against the live database.

All three dashboard headers subscribe to recipient-scoped unread notification
counts. The inbox subscribes to changes and persists read state. The admin chat
floating button is removed; student, staff and classroom summary cards navigate
to their corresponding filters. Password recovery no longer displays DEMO.

The `notifications` Functions codebase runs `notifyNurseryChanges` in
`asia-southeast1`, matching the Firestore database. It creates recipient-scoped
in-app notifications from account approvals, student and classroom updates,
attendance, fees, published events, activities, observations and announcements.
Event IDs and recipient IDs determine notification IDs, so retries preserve
read state and do not duplicate delivery. This does not send OS push messages.

Runtime identity: `firebase-adminsdk-fbsvc@poetic-nova-514015-q5.iam.gserviceaccount.com`.
Eventarc requires `roles/eventarc.eventReceiver` on the project and
`roles/run.invoker` on this private notification service for that delivery
identity. The Eventarc service agent retains `roles/eventarc.serviceAgent`.
Do not add a public invoker to the notification trigger.

Student updates recompute each affected guardian's server-owned classroom
membership mirror, used for classroom-scoped announcements and notifications.
Existing guardian mirrors were backfilled without changing their child links.

Validation: 182 focused Flutter tests passed (2 existing skips); 68 backend
tests passed. Full Flutter analysis reports existing lint warnings with no
compilation errors. Live AI verification and billing details are in
`docs/live-ai-setup.md`.
Live notification verification also passed: changing one fictional sample child
created exactly one record each for its parent, classroom teacher and admin.
Parent and teacher reads returned HTTP 200 for their own records and HTTP 403
for another recipient's record. Marking the parent record read returned HTTP 200
and changed its live unread query count from 1 to 0. No public invoker was added.
