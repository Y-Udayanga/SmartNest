# Teacher daily activity publishing

Open **Daily Activities** on a classroom in the live teacher roster. The existing
activity editor saves drafts and publishes recorded participation. Its Recent tab
lists up to 50 of the signed-in teacher's records for that class, with Edit for
drafts and retracted records and Retract for published records. To change a
published activity, retract it, edit it, then republish. Unmarked rows without
notes are excluded from the audience. Publishing requires at least one recorded
student. The demo keeps its existing local flow and preset photos.

## Firestore contract

- `daily_activities/{id}` uses a Firestore auto-ID. The canonical record contains
  `nurseryId`, `classId`, `authorUid`, `studentIds`, `category`,
  `publicationStatus` (`draft`, `published`, or `retracted`), `startsAt` and
  `endsAt` as Firestore timestamps, and `createdAt`, `updatedAt`, `publishedAt`,
  and `retractedAt` as server audit timestamps when applicable. The record also
  stores private teacher notes and individual participation entries.
- The callable derives the author and nursery from Firebase Auth. In the write
  transaction it checks the active teacher profile, trusted classroom
  assignment, classroom tenant, existing ownership, and every selected student's
  nursery and classroom. Revision checks reject stale edits. The same auto-ID
  is retained across retries of a new draft in the editor.
- Publication writes `students/{studentId}/daily_activity_timeline/{activityId}`
  in the same transaction as the canonical record. This server-owned projection
  contains the activity title, parent-facing description, category, times,
  learning objectives, and that student's participation status. It contains no
  peer IDs, teacher or participation notes, photos, or Storage references.
  Retraction deletes the projections in the same transaction. Direct client
  writes are denied on both paths.
- The guardian read rule checks the current `students/{studentId}` guardian UID
  list and tenant, plus active parent claims and profile. Canonical records
  remain readable only by the assigned teacher who authored them. The callable
  accepts up to 100 distinct participants and verifies them individually.
- Times use Sri Lanka calendar days (UTC+05:30). Update the common date policy
  before supporting nurseries in other time zones.

## Shared integration

1. After the shared Firebase Admin app is initialized, export
   `mutateTeacherDailyActivity` from
   `functions/src/modules/teacher/daily_activity_callable.mjs` in the shared
   Functions entry point. Include both teacher `.mjs` files in the deploy artifact
   and use a supported Node runtime with Firebase Admin and Functions SDKs.
   The callable's default region is `us-central1`. For emulators, the trusted
   build setting `SMARTNEST_TEACHER_CALLABLE_ORIGIN` can be
   `http://127.0.0.1:5001/demo-smartnest-teacher/us-central1` with the appropriate
   emulator host for the device. Declare the already-locked `http` package as a
   direct dependency when updating the shared Flutter manifest, or use the
   shared callable client once available.
2. Merge the activity rules and entries from `daily_activities.indexes.json`
   into the shared deployment. Review overlapping allows and keep the profile
   and enrollment fields backend-controlled.
3. In the parent-owned screen, replace the daily mock read with
   `FirestoreParentDailyActivityTimeline(auth, firestore).loadForDate(studentId, date)`
   and reload on day/child changes and on refresh. It returns the existing
   `ActivityModel` with parent category labels. The parent screen and its mock
   remain outside this task's ownership.
4. The planned activity collection remains `classroom_activities`.
   Live photo support requires approved Storage access and consent handling.

## Verification

Run the Flutter tests with:

```sh
flutter test test/backend/teacher test/teacher_add_daily_activity_test.dart test/teacher_classroom_activities_test.dart
```

Run Auth, Firestore and Functions emulators against the fictional
`demo-smartnest-teacher` project with the teacher rules and the exported callable.
Set `SMARTNEST_TEST_DAILY_ACTIVITY_URL` to the full localhost callable URL and
run `node --test functions/test/teacher/firestore_rules.test.mjs` inside
`firebase emulators:exec`. The callable test requires all three emulators.
