# Parent module — child-scoped reads

Task 1 adds `FirebaseParentRepository` for the signed-in parent. It reads
`users/{uid}.linkedStudentIds` and then each `students/{studentId}` document.
A child is returned only when that parent is also in `guardianUids` and the
nursery matches. The repository never lists or queries the `students`
collection.

The mock catalog in `lib/data/mock/mock_parent_data.dart` stays the demo and
widget-test path. Live mode is selected only when Firebase is initialized and
Firebase Auth has a current user. Screens share one repository through
`ParentChildScope` and `ParentChildSessionBinding`, so a child switch updates
every parent view that is still mounted.

## Profile fields this module reads

The frozen schema stores display details on `students/{id}.profile`. This
module understands:

- `fullName`, `dateOfBirth`, `age`, `avatarEmoji`, `bloodGroup`
- `allergies`, `emergencyContact`, `guardianName`, `enrollmentDate`
- `interests`, `favoriteActivities`, `admissionNumber`
- `className`, `teacherName`, `nurseryName`

`classrooms/{id}.name`, `nurseries/{id}.name`, and `staff/{id}.fullName` are
optional display enrichment. A denied read falls back to the profile value or
a generic label. Teacher names should be copied onto the student profile so
parents do not need broad staff reads.

`users/{uid}.role` and `linkedChildren` are not authorization sources.
`linkedStudentIds` must be maintained by the Admin SDK.

## Indexes

No composite index is required. Every read is a document get.

## Coordinator follow-up

Merge the rules fragment in `firestore.rules.parent.proposal` into the root
`firestore.rules` file. This module cannot edit that file. Production tokens
need `role: parent` and `nurseryId` custom claims. Until those rules are
deployed, a client-side check can be bypassed by a modified app.
