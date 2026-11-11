# Teacher roster integration

The existing teacher route opens the Firebase roster in release builds, when a
Firebase user is already signed in, or when the app is built with
`--dart-define=SMARTNEST_DATA_MODE=firebase`. The route also accepts an injected
`FirebaseTeacherRepository` for tests or shared app composition. The Firebase
roster requires Firebase initialization and a signed-in Firebase account. The
existing mock sign-in and teacher screens remain available in local demo and
widget test builds.
Attendance, observations, activities, lesson plans and reports are subsequent
teacher tasks. The live entry point exposes the roster for this task.

## Firestore contract

- Firebase token custom claims must contain `role: teacher` and a `nurseryId`.
- The roster watches `users/{uid}`, keyed by the Firebase UID. Trusted provisioning
  must write matching `nurseryId`, the teacher role mirror, `status: active`, and
  `assignedClassroomIds` as an array of canonical classroom document IDs. An
  empty array means unassigned. An absent or invalid authorization record
  denies access. The role mirror can block access while an older ID token still
  carries the teacher claim. On revocation, update the profile and custom claims
  as part of the same provisioning workflow.
- Each assigned classroom has a `students` listener constrained by equality on
  both `nurseryId` and `classroomId`. This works with Firestore's default
  single-field equality indexes. Keep these fields indexed.
- `students/{studentId}` supplies the canonical student ID used by `ChildModel`.
  The feature reads display fields from the v1 `profile` map, using
  `profile.fullName` and optional `profile.classroomName` for roster labels,
  with the corresponding IDs as fallbacks. Confirm those profile subfield
  names with the admin module before seeding shared fixtures.
- Initial roster display waits for Firestore server snapshots. The repository
  clears the roster and replaces its subscriptions on Firebase token and
  assignment changes. The UI shows permission errors and unassigned status
  separately.

## Shared integration

Merge the teacher read condition in `teacher.firestore.rules` into the shared
student rules alongside the parent and admin conditions. Keep users' own
document reads and reserve writes to the teacher role mirror, tenant, status and
assignments for trusted backend provisioning. Review all overlapping allow
rules because Firestore grants access when any matching allow condition succeeds.
Connect the shared Firebase sign-in and deployment mode to the existing teacher
route. Deploy the merged rules before enabling live teacher access.

`ChildObservationModel` remains the presentation model. Its existing display
fields and draft flags provide no authorization. The observation migration
should reference the roster's canonical student ID and use the frozen
`classId`, `teacherUid`, `categories`, `indicator`, and `reviewStatus`
fields, with server verification of the author and student scope.

## Focused verification

From the repo root, with Firebase CLI, Java, Flutter, and Node available:

```sh
flutter test test/backend/teacher test/teacher_student_list_test.dart test/teacher_dashboard_test.dart
firebase emulators:exec --config docs/backend/teacher/firebase.teacher-emulator.json --project demo-smartnest-teacher --only auth,firestore "node --test functions/test/teacher/firestore_rules.test.mjs"
```

The isolated emulator configuration uses only fictional fixtures and tests the
teacher rules proposal. Re-run the scenarios against the merged rules before
deployment.
