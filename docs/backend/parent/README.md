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

Child reads are document gets and need no composite index.

The dashboard adds bounded queries. Deploy
`firestore.indexes.parent.json` with the root index file. This module cannot
edit that root file.

- `daily_activities`: nurseryId, classId, publicationStatus, date,
  studentIds (array contains)
- `announcements`: nurseryId, publicationStatus, audience
- `announcements`: nurseryId, publicationStatus, audience, classroomIds
  (array contains)
- `events`: nurseryId, published, startsAt
- `events`: nurseryId, published, classroomIds (array contains), startsAt
- `attendance`: nurseryId, studentId, date
- `daily_activities`: nurseryId, publicationStatus, studentIds (array contains), date
- `daily_activities`: nurseryId, visibility, studentIds (array contains), date
- `meals`: nurseryId, studentId, publicationStatus, date
- `meals`: nurseryId, studentId, publicationStatus, date, mealType
- `home_activity_suggestions`: nurseryId, publicationStatus, source
- `home_activity_suggestions`: nurseryId, publicationStatus, source, reviewStatus
- `rsvps` collection group: uid, nurseryId, studentId
- `fees`: nurseryId, studentId, dueAt
- `observations`: nurseryId, studentId, reviewStatus
- `growth_passports`: nurseryId, studentId, publicationStatus
- `development_reports`: nurseryId, studentId, publicationStatus

Attendance history reads `attendance` for the selected student and a date window. The daily timeline reads `daily_activities` that are `publicationStatus: published` or `visibility: parent`. Drafts and teacher-only notes stay hidden. The parent app does not create or update attendance. `absent` and `unmarked` stay separate statuses.

Teachers must keep `date` as `yyyy-MM-dd` on both collections. A private draft uses a `publicationStatus` other than `published` and a `visibility` other than `parent`.

## Dashboard reads

Task 2 listens only to the selected child's attendance for the local day,
published `daily_activities` for that child and classroom, published
announcements (`parent`, `all`, and this classroom), and published events
whose `startsAt` is today or later. Each listener is cancelled when the
selected child or the Firebase Auth user changes. A missing attendance
document stays empty. A missing teacher note stays empty. Meals, mood,
hydration, and the AI insight stay on the demo catalog.

Teachers must write:

- `attendance/{studentId}_{yyyy-MM-dd}` with `studentId`, `nurseryId`, `date`
  (`yyyy-MM-dd`), and `status` (`present`, `lateArrival`, `absent`,
  `excused`, or `unmarked`). `checkInTime`, `morningTemperatureCelsius`, and
  `teacherNote` are optional.
- `daily_activities` with `nurseryId`, `classId`, `studentIds`, `date`
  (`yyyy-MM-dd`), and `publicationStatus: published`.
- `announcements` with `nurseryId`, `audience` (`parent`, `all`, or
  `classroom`), `classroomIds` when the audience is a classroom, and
  `publicationStatus: published`.
- `events` with `nurseryId`, `published: true`, and `startsAt` as a
  timestamp. Leave `classroomIds` empty for a nursery-wide event.

## Meal reads

Task 4 reads published `meals` for the selected student and one calendar day.
A meal-type query adds `mealType` when the caller asks for one slot. Drafts
stay hidden. A day with no published row stays empty. `imageReference` is
shown only for an http(s) value; null and other values stay "No meal photo".

Consumption is the staff field `consumptionStatus` (`all`, `most`, `some`,
`none`, `notRecorded`). A teacher sentence is not turned into intake, water,
or produce. Water and food groups are copied only when those fields are
present. Produce comes from `fruitsAndVegetables` or `produce`, not from
scanning food names. The parent app does not calculate a clinical score.

Allergies, dietary restrictions, and food preferences are read from the
already authorized `students/{id}.profile` (`allergies`,
`dietaryRestrictions`, `foodPreferences`). A missing list is "Not recorded".
Meal documents cannot supply another child's allergens. Parents cannot write
`meals` or the student profile.

Teachers must write `meals` with `nurseryId`, `studentId`, `date`
(`yyyy-MM-dd`), `mealType` (`breakfast`, `morningSnack`, `lunch`,
`afternoonSnack`), and `publicationStatus: published`. Optional fields are
`time`, `foodItems`, `foodDescription`, `imageReference`, `illustrationEmoji`,
`consumptionStatus`, `teacherNote`, `waterIntakeMl`, `foodGroups`, and
`fruitsAndVegetables`.

## Home activity progress

Task 5 reads published `home_activity_suggestions` for the selected child's
nursery. Staff rows use `source: staff`. AI rows are included only when
`source: ai` and `reviewStatus: approved`. Drafts and unreviewed AI results
stay hidden. A `studentIds` list limits a suggestion to those children; an
absent or empty list is nursery-wide. The parent app does not create or edit
suggestion content.

Favorite and completion are stored only at
`users/{uid}/home_activity_progress/{studentId}/items/{activityId}`. A toggle
reads the current progress document and writes `favorite` and `completed`
together in one transaction. Another parent's path is never written. Switching
children uses a different `{studentId}` document, so siblings do not share
progress. If the write fails because the device is offline, the screen keeps
the previous favorite and completion state.

Teachers must write `home_activity_suggestions` with `nurseryId`,
`publicationStatus: published`, `source` (`staff` or `ai`), `title`,
`description`, and `category` (`Creativity`, `Language`, `Mathematics`,
`Motor Skills`, `Nature`, `Music`, `Social Skills`). AI rows also need
`reviewStatus: approved`. Optional fields are `studentIds`, `targetChildId`,
`duration`, `difficulty`, `materials`, `instructions`, `learningObjectives`,
`safetyNotes`, `parentGuidance`, `illustrationEmoji`, and
`recommendationReason`.

## Events, RSVP, and announcements

Task 6 reads published `events` for the selected Colombo month and published
`announcements` for the child's nursery and classroom. Display dates use
Asia/Colombo (UTC+5:30). `startsAt` stays a Firestore Timestamp. The month
query is `startsAt >=` Colombo midnight and `startsAt <` the next Colombo
midnight, ordered by `startsAt`, with a limit of 30. A second query adds
`classroomIds arrayContains` the selected classroom. Announcement queries are
capped at 20 for audience `parent`, `all`, and the matching classroom.

Teacher, staff, and `visibility: private` announcements are not shown. Drafts
and unpublished events are not shown. Another classroom's event is not shown.

RSVP is written only to `events/{eventId}/rsvps/{uid}`. The event document is
not updated. Stored status is `going`, `not_going`, or `maybe`. The screen
shows Going, Not Going, and Maybe. The document stores `uid`, `studentId`,
`nurseryId`, `eventId`, and `status`. An offline write leaves the previous
RSVP in place. Reminder choices stay on the device.

Admins must write `events` with `nurseryId`, `published: true`, `title`, and
`startsAt` (Timestamp). Optional fields are `endsAt`, `audience` (`parent`,
`all`, `nursery`, or `classroom`), `classroomIds`, `description`, `category`,
`location`, and `requiresRsvp`. An empty `classroomIds` list is nursery-wide.
Communication staff must write `announcements` with `nurseryId`,
`publicationStatus: published`, `audience` (`parent`, `all`, or `classroom`),
`title`, and `body`. Classroom notices also need `classroomIds`.

## Fees and child summary

Task 7 reads `fees` for the selected child. Amounts are integer LKR minor
units: 100 minor units are Rs. 1.00. Invoice status is calculated from
`amountMinor` and `paidMinor`. A stored status of `paid` with `paidMinor` of 0
stays unpaid. A payment between those amounts is partially paid. Ledger rows
are read from `fees/{invoiceId}/transactions` and are not created by the
parent app. Live mode does not offer Pay Now.

Published `observations` use `reviewStatus: published`. Drafts, private
visibility, and `isParentVisible: false` are hidden. `privateNotes` are not
copied into the parent summary. Published `growth_passports` and
`development_reports` use `publicationStatus: published`. The summary groups
the latest published note in the selected Colombo period into the development
domains Communication, Creativity, Social Interaction, Motor Skills, Early
Numeracy, and Problem-Solving. Attendance, meal, and home-activity counts on
that screen stay "Not recorded" until those screens are opened.

Admins must write `fees` with `nurseryId`, `studentId`, `amountMinor`,
`paidMinor`, `dueAt`, and `title`. A ledger row needs `amountMinor`,
`paymentMethod`, and `createdAt`. Teachers publish observations with
`nurseryId`, `studentId`, `reviewStatus: published`, `domain` or `categories`,
`indicator` (`exploring`, `practicing`, or `showingConfidence`), and
`observationNotes` or `parentVisibleSummary`.

## Screen handoff

`ParentModuleEnvironment` is the only switch between the demo catalog and
Firestore. Demo mode is the default when Firebase is not initialized. Live
mode hides the mock catalog. If live mode is requested and Firebase is not
reachable, `ParentRepositoryFactory` returns `DisconnectedParentRepository`
instead of demo children. A signed-in Firebase session uses
`FirebaseParentRepository` even when the Auth UID is empty; that load is
permission denied and does not read students.

The eight screens are Home, Activities, Attendance, Meals, Home activities,
Calendar, Fees, and Child summary. Each one builds a Firestore controller only
when `ParentModuleEnvironment.attachFirestore` is true and the scoped
repository is `FirebaseParentRepository`. With no controller and no demo
catalog, the screen shows a disconnected empty state rather than mock records.

Manual steps for a linked parent and an unrelated parent are in
`emulator-verification.md`. Rules and indexes stay in
`firestore.rules.parent.proposal` and `firestore.indexes.parent.json`.

## Coordinator follow-up

Merge the rules fragment in `firestore.rules.parent.proposal` into the root
`firestore.rules` file. This module cannot edit that file. Production tokens
need `role: parent` and `nurseryId` custom claims. Until those rules are
deployed, a client-side check can be bypassed by a modified app. Announcement
rules allow a published classroom notice inside the parent's nursery; the
client query also constrains `classroomIds`. A later claim can store the
linked classrooms on the user document if that list must be enforced in rules.
Event reads use the same nursery and published checks. A month with more than
30 published events can hide a later nursery-wide event when other classrooms
fill the first page; the classroom query is separate. RSVP list uses a
collection-group index on `rsvps` for `uid`, `nurseryId`, and `studentId`.

