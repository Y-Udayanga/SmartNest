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

## Growth passport

`GrowthPassportRepository` persists `growth_passports/{id}` records with
`nurseryId`, canonical `studentId`, `sourceObservationId`, category, caption,
`assetRef`, publication state, and server-authored audit fields. Creation
requires a verified teacher, an authorized student, and an accessible source
observation. Source links are not editable. Edit, publish, and retract also
require the verified teacher scope.

Parent reads add `publicationState == "published"` to the Firestore query.
Drafts and retracted records therefore cannot be exposed by guessing a
document ID. Until Storage permissions and consent workflows exist, the
repository accepts only sample icon references under
`assets/development/`; private `gs://` or photo references are rejected.

The root rules owner must enforce the same invariants, including immutable
`nurseryId`, `studentId`, `sourceObservationId`, and `authorUid` fields and
teacher-only state changes. A composite index on
`(nurseryId, studentId, publicationState)` supports parent reads.

## Monthly development reports

`DevelopmentMonthlyReportRepository` manages deterministic monthly summaries
stored at `development_reports/{studentId_yyyyMM}`. It derives monthly category
summaries, school activity counts, passport highlights, and linked observation
evidence from authorized source records within exact month boundaries.

Key security and privacy guarantees:
1. **Teacher-Private Observations Isolation:** Only observations with
   `reviewStatus == "published"` are incorporated into category summaries and
   evidence links. Teacher-private draft notes and internal observations never
   leak into parent-view report documents.
2. **Direct Path Guessing Defense:** Parents can only retrieve reports where
   `reportingStatus == "published"`. If a parent guesses the document ID
   `{studentId_yyyyMM}` for a draft or approved report, the document store and
   security rules deny the read.
3. **Report-Version Refresh:** When educators add observations or activities,
   re-compiling the report increments the document `version` counter and updates
   `updatedAt` while preserving original author and creation audits.
4. **Role Validation:** Only verified teachers assigned to the student's
   classroom can create, refresh, or update report publication states. Parents
   have read-only access to published reports for their authorized children.

## Review publication workflow

Review boundaries are enforced for both monthly reports and growth passport milestones:
- Only assigned teachers or administrators with verified nursery scope can submit,
  publish, revoke, or re-open review states.
- Any content edit or evidence refresh executed on an approved or published report
  automatically resets its review state to `draft` to ensure edits never bypass review.
- Concurrency conflicts are prevented via optimistic concurrency control using
  `expectedVersion`. Stale updates throw `DevelopmentConcurrentUpdateException`.
- Every transition appends an immutable entry to `revisionHistory` capturing actor UID,
  role, action, timestamp, previous status, new status, and reason notes.
- Batch classroom publications and external parent notification dispatches are routed
  through privileged callable Cloud Functions. Client writes remain strictly constrained
  to authorized classroom draft/review transitions.

## Safe learning recommendation adapters

`DevelopmentRecommendationRepository` provides deterministic, source-linked educational
home activity recommendations based on observed child interests and active categories.

Key architectural and safety invariants:
1. **Diagnostic Safety Policy:** The `RecommendationSafetyValidator` enforces that no
   medical, behavioral, or developmental diagnoses are ever generated, saved, or exposed.
   A strict regex check blocks prohibited clinical terms (e.g. `autism`, `adhd`, `deficit`,
   `disorder`, `delayed`, `abnormal`, `syndrome`, `clinical`, `diagnosis`, `dyslexia`).
2. **Deterministic Source Mapping:** Maps child engagement from published observations to
   pre-approved nursery suggestions (`home_activity_suggestions`) and reviewed AI results
   (`ai_results`), linking `sourceObservationIds` and `supportingCategories`.
3. **Educator Customization & AI Attribution:** AI-generated narratives are attributed
   to the underlying model (`gemini-3.8-flash`) and educator reviewer. Educators can customize
   recommendations, preserving original text while marking `isEducatorEdited: true`. Parents
   cannot edit or approve recommendations.
4. **Parent Privacy & Safe Fallback:** Internal educator notes (`observationNotes`) are strictly
   omitted. Explanations focus on supporting category engagement. In empty or draft-only states,
   safe foundational home play activities are served.

