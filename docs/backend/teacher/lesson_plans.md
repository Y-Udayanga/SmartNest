# Teacher lesson plans

Open **Lesson Plans** on an assigned classroom in the live roster. The
existing planner, templates and lesson cards use Firestore for live data.
The planner displays and interprets schedule times in the nursery calendar
(UTC+05:30, matching the current teacher daily activity policy).

The callable stores `lesson_plans/{id}` with the authenticated
`teacherUid`, `nurseryId`, frozen `classId`, matching `classroomId`,
`startsAt` and `endsAt` timestamps, `scheduleDay`, `category`, `materials`,
`learningGoals`, `status` and the editable lesson content. Edits retain
the original document ID and creation time. Each successful mutation
increments the revision and sets a server update timestamp. Completion and
cancellation set their respective server timestamps. Completed and
cancelled records can be duplicated as new drafts.

Drafts can overlap. Saving a planned lesson rejects any overlapping
planned or completed lesson in the same classroom, including plans owned
by other teachers. Adjacent time ranges are allowed. The transaction
serializes schedule changes through a server-owned lock at
`classrooms/{classId}/teacher_lesson_schedule/lock`. Completing a lesson
requires an existing planned lesson whose start time has passed. No
lifecycle operation changes `classroom_activities`.

## Approved AI draft handoff for Minal

The proposed handoff uses a trusted `ai_results/{aiResultId}` record with
`ownerUid`, `nurseryId`, `feature: "lesson_plan"`, `status: "approved"`,
and a `sanitizedOutput` object containing the following content.

| Field | Type |
| --- | --- |
| `title`, `category` | Required strings. Category matches a Lesson Planner category. |
| `theme`, `teachingMethod`, `teacherNotes` | Strings, which may be empty. |
| `learningGoals`, `materials`, `stepActivities` | Arrays of strings. At least one learning goal is required. |

The AI backend owns approval, tenant and ownership fields. The authenticated
teacher selects an assigned classroom and a proposed time range. Invoke
`TeacherLessonPlans.importApproved` with a fresh Firestore ID from `newId()`,
the approved result ID and the selected start and end instants. The equivalent
callable input is:

```json
{
  "action": "importApproved",
  "id": "<20-character Firestore auto-ID>",
  "classId": "<assigned classroom ID>",
  "revision": 0,
  "aiResultId": "<approved result ID>",
  "record": { "startsAt": 1767257400000, "endsAt": 1767260100000 }
}
```

The timestamps are UTC epoch milliseconds. The server reads and validates the
approved record itself, stamps the resulting plan with the source ID, and
creates a draft. A separate save is needed to schedule it. Confirm the feature
and approval values with the AI owner when connecting the handoff.

## Shared deployment

Export `mutateTeacherLessonPlan` from
`functions/src/modules/teacher/lesson_plan_callable.mjs` after Firebase Admin
initialization. Include both lesson plan `.mjs` files in the deployment.
The Flutter client uses the existing teacher callable transport and honors
the `SMARTNEST_TEACHER_CALLABLE_ORIGIN` build setting.

Merge the lesson read match into the shared rules. Preserve server-only
writes to lesson plans and classroom schedule locks, and keep the AI result
approval fields backend-controlled. If there are legacy lesson documents,
backfill and validate their canonical fields and `scheduleDay` before
enabling live scheduling. The teacher query uses equality filters on
`nurseryId`, `classId`, and `teacherUid`. The schedule lookup uses equality
filters on `nurseryId`, `classId`, and `scheduleDay`. These queries use
Firestore's default single-field index merging with no server sort.

Set `SMARTNEST_TEST_LESSON_PLAN_URL` to the full local callable URL when
running the teacher rules tests with the Auth, Firestore and Functions
emulators. Run `node --test functions/test/teacher/lesson_plan_service.test.mjs`
for the schedule range unit test.
