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

`loadObservationPage` is the production history API. It accepts category,
inclusive date range, qualitative indicator, visibility, page size, and an
opaque cursor. Firestore applies these filters, orders by `observedAt`, and
limits the page before returning it; the repository never fetches a nursery's
observations and filters them locally. Parent requests are always constrained
to published records even if a caller requests another visibility.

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
`(nurseryId, studentId, reviewStatus, observedAt)` for parent observations.
Teacher history additionally needs the equivalent
`(nurseryId, studentId, classId, observedAt)` index; category, indicator, and
date constraints may require additional composite indexes depending on which
filter combinations are enabled. Firestore indexes should be added by the
shared foundation owner rather than changing the root index file from this
module.

## Chart aggregation

`DevelopmentChartAnalytics` accepts only authorized, student-scoped
observations and activity records. It applies an inclusive UTC period, groups
observations by month/category/qualitative indicator, and groups activities by
their stored category. Empty categories and periods remain zero-valued; the
analytics layer does not infer a developmental score or diagnosis. Calendar
labels use the explicit nursery `timeZoneOffset`, while inclusion remains based
on the original UTC timestamp.

The initial implementation is bounded client aggregation: callers should load
at most the configured observation/activity page budget for a chart. If that
budget is exceeded, move these same counts to a callable or materialized
monthly summary keyed by `studentId` and month, retaining source record IDs for
traceability rather than silently increasing an unbounded client read.
