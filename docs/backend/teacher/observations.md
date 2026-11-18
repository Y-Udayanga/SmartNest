# Teacher observation publishing

Open **Child Observations** from an assigned classroom in the live teacher
roster. **Save Draft** creates a private observation. **Review for parents**
shows what the family will see and requires a separate **Publish** confirmation.
Editing a published observation saves it as a private draft under the same
document ID. The teacher must review and publish that revision again.

`observations/{id}` stores the stable student and teacher IDs, nursery,
categories, qualitative indicator, observation date, review status and
audit timestamps. The frozen classroom field is `classId`. The
`classroomId` alias matches the teacher task and is required to equal it.
Teacher history maps this record to `ChildObservationModel` using the
classroom roster for the child's display name. The four qualitative
indicators use the model's enum names. Rules reject extra fields,
including numeric scores.

Private notes live at `observations/{id}/staff/notes` and are readable by
the author while assigned to the classroom. Drafts and their notes are
written in the same transaction. Publication only changes the review
status, revision and server timestamps. Optimistic revisions prevent a
teacher from publishing a version other than the one shown for review.
Rules verify the signed-in teacher, active profile, current classroom
assignment and student enrollment on each write.

The Development module can read published records for a linked child by
querying `observations` with equality filters for `nurseryId`, `studentId`
and `reviewStatus == 'published'`. It can sort by `date` after reading and
map `parentSummary` to the model's description. The query does not need to
read staff notes. Teacher history uses equality filters for `nurseryId`,
`classId` and `teacherUid`. Both query shapes use Firestore's default
single-field indexes with no server sort.

Merge the observation matches from the teacher rules proposal into the
shared deployment before enabling live writes. Review all overlapping
allows and keep user role, status, assignment and student guardian fields
backend-controlled. The Development owner can connect the existing
read-only screen to the published query. If observation records were
seeded separately, verify they contain the approved public fields before
allowing any existing record with a published status to be read by parents.

The local demo continues to use its existing observation screen. Live
observations support text and qualitative categories. Preset demo
attachments and synthetic summaries are outside the live editor.
