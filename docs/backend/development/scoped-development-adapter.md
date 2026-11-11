# Scoped development adapter

`ScopedDevelopmentRepository` is the live read path for development data. It
uses the canonical `students/{studentId}` document ID as both `ChildModel.id`
and `ChildModel.studentId`; it does not create a second identity map.

The Firebase implementation obtains the signed-in UID, role, nursery, and
teacher classroom claims from a refreshed Auth ID token. Parent student
queries include `nurseryId` and `guardianUids`, while teacher queries include
`nurseryId` and an assigned `classroomId`. Parent observation queries also
include `reviewStatus == "published"`. These constraints must remain aligned
with the root Firestore rules and required composite indexes.

The existing `DevelopmentRepository.instance` remains the controlled demo
path for the current synchronous widgets. Production wiring should construct
`ScopedDevelopmentRepository.firebase` and load data asynchronously before
passing it to the feature state layer. The document store and identity provider
are interfaces so unit tests can exercise wrong-family, wrong-classroom, valid
selection, and missing-record cases without Firebase singletons.

Required shared contract:

- Auth custom claims must be server-controlled (`role`, `nurseryId`, and
  `assignedClassroomIds` for teachers).
- `students` must contain `nurseryId`, `classroomId`, and `guardianUids`.
- `observations` must contain `nurseryId`, `studentId`, `classId`,
  `reviewStatus`, `observedAt`, `categories`, and `indicator`.
- Rules must deny parent reads unless the student contains the verified UID in
  `guardianUids`, and must deny teacher reads unless the classroom is assigned.

Suggested composite indexes are `(nurseryId, guardianUids, classroomId)` for
student discovery only if the rules/query design requires it, and
`(nurseryId, studentId, reviewStatus)` for parent observations. Firestore
indexes should be added by the shared foundation owner rather than changing the
root index file from this module.
