# Monthly classroom reporting

Open **Monthly Report** on an assigned classroom in the live teacher roster.
Each report reads canonical Firestore records for one month. Attendance
covers the entire assigned classroom. The lesson and observation sections
cover records authored by the signed-in teacher in that classroom, following
the existing read rules. The current roster count is separate from historical
counts of observed children.

- Attendance dates are date-only timestamps stored at UTC midnight. Query
  from the first of the month inclusive to the first of the next month
  exclusive.
- Lesson start times and observation timestamps are instants. Query between
  the same calendar boundaries in the nursery time zone (UTC+05:30).
- Present, late, absent, excused, and explicitly unmarked student-day records
  are counted separately. The rate is `(present + late) / (present + late + absent)`.
  Empty months have zero records and no measured rate. Register days count
  distinct dates represented by records. Without a historical schedule and
  enrollment calendar, a missing document does not imply absence or an
  unmarked student-day.
- Lesson completion uses completed divided by planned plus completed. Draft
  and cancelled plans have separate counts. Observations are counted once
  per record and once per assigned category, with distinct students and
  a separate published count.

Teacher narratives are saved under
`teacher_reports/{teacherUid}_{classId}_{yyyyMM}` with `teacherUid`, `classId`,
`nurseryId`, `month`, `reflection`, and a server `updatedAt`. The rules
validate the deterministic ID, active teacher assignment, and classroom
tenant. The author can edit their reflection, and active admins in the same
nursery can read it. The report totals are computed at read time.

Merge the teacher report match from the module rules proposal into the shared
rules. Merge and deploy the three range-query indexes from
`monthly_reports.indexes.json` before enabling live reports. The narrative
lookup uses equality filters on nursery, classroom, teacher and month and
uses default index merging. Verify index availability in the shared Firebase
project because the Firestore emulator does not require composite indexes.
