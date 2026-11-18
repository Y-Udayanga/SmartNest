# Classroom activity plans and meal logging

The live roster opens **Classroom Plans & Meals** for each assigned room.
Teachers can schedule an activity, link one of their lessons in that room,
edit preparation items, cancel a plan, or open its daily record. They can
record one meal per student, nursery day, and meal type. Dates and times use
the nursery calendar (UTC+05:30).

## Classroom plans

`classroom_activities/{id}` stores `classId`, the matching `classroomId`,
`nurseryId`, `teacherUid`, optional `lessonPlanId`, the schedule as Firestore
timestamps, checklist, and audit timestamps. Statuses are `planned`,
`recorded`, and `cancelled`. The callable verifies the classroom assignment
and checks the linked lesson's tenant, classroom, owner, and status.

Creating a daily draft writes `daily_activities/{id}` and its plan link in
one transaction. Both collections use the same document ID for this pair.
Retries return the existing link. The daily draft begins with zero recorded
participants and still requires publication from the daily activity editor.
Recording an activity does not change the linked lesson.

Plan edits use the saved revision. Checklist updates carry an item ID, the
expected value, and the desired value. Independent item updates merge even
if the plan's revision has advanced. An intervening change to the same item
rejects a stale write. A repeat of an already applied value does not write.

## Meal records

`meals/{nurseryId}~{studentId}~{yyyy-MM-dd}~{mealType}` stores the actual
observed consumption, serving time, food items, private diet notes and an
optional note for parents. The callable verifies current enrollment and
classroom assignment. It preserves the original teacher UID and creation
timestamp and stamps the editing teacher UID. An exact retry of the last
successful edit returns the existing revision and audit timestamps.

Publishing requires a recorded consumption value. It atomically writes a
parent-safe record to `students/{studentId}/meal_timeline/{mealId}`. The
projection contains the observed consumption, meal details, and the note
explicitly entered for parents. Private diet notes and staff audit fields
stay on the canonical record. Making a meal private deletes its projection.
Read rules check the current guardian relationship and tenant.

## Shared integration

- Export `mutateTeacherClassroom` after Admin initialization. Include
  `classroom_operations_callable.mjs`, `classroom_operations.mjs`, and the
  updated `daily_activity_service.mjs` in the Functions artifact. The latter
  preserves the backlink on edits to a linked daily draft.
- Merge the classroom plan, meal and meal timeline rules. Preserve
  server-only writes and keep profile, assignment, enrollment, and guardian
  fields backend-controlled. The live queries use equality filters on
  nursery/class/author for plans and nursery/class/student/date for meals.
  The parent query filters on nursery/date under the selected student.
  These queries use default single-field index merging.
- The parent screen owner can call
  `FirestoreParentMealTimeline(auth, firestore).loadForDate(studentId, date)`
  and render the resulting `MealRecord` objects. The shared parent screen
  needs this wiring before published meals appear there.

Set `SMARTNEST_TEST_CLASSROOM_URL` to the full local callable URL and run
`node --test functions/test/teacher/firestore_rules.test.mjs` with Auth,
Firestore and Functions emulators. Set `SMARTNEST_TEST_DAILY_ACTIVITY_URL`
as well to verify that edits preserve the handoff backlink.
