# Teacher lesson plans

Task 4 returns a closed lesson object for `teacherCopilot` and lets an assigned teacher save it as an editable draft. Other features still return plain text. Demo screens keep using `MockAIService`.

## Lesson object

The model is asked for one JSON object. The callable checks it before the response is returned. `output` is the canonical JSON. `modelUsed` is the candidate that produced a lesson which passed the checks.

| Field | Rule |
|---|---|
| `title` | One line, 3 to 80 characters |
| `ageRange` | The requested age band. A different band is rejected. |
| `durationMinutes` | Integer. 2–3 years stops at 15, 3–4 and 3–5 at 20, 4–5 at 25, 4–6 at 30, 5–6 at 40. Minimum 5. |
| `objectives` | 1 to 4 short lines |
| `materials` | 1 to 8 lines, and fewer for younger bands. Beads, marbles, magnets, heat, bleach, and similar items are rejected. |
| `steps` | At least 2, with a lower cap for younger bands |
| `adaptation` | How an adult can simplify the activity. Ages 2–3 must keep the pieces large. |
| `safety` | Must say an adult supervises. |

Missing or malformed JSON is tried on the next approved model. A wrong age, a banned material, a name, or an authentication failure stops the chain. The failed text is not returned.

The prompt is still only `feature`, `prompt`, and `ageBand`. The age band is the lesson parameter. Child names and student ids are rejected in the request and in the lesson.

## Draft save

Callable: `saveAiLessonDraft`.

The body may contain `classroomId` and the lesson fields. `role`, `nurseryId`, `authorUid`, `studentId`, `published`, and `planStatus` are rejected. The author is the Auth UID. The nursery is the claim. The classroom must appear in the token's `assignedClassrooms` for that nursery. The classroom name is copied from that claim.

The stored document uses the teacher module fields (`stepActivities`, `estimatedDurationMinutes`, `teacherNotes`, `planStatus`) and sets `planStatus` to `draft` and `published` to false. Nothing in this module sets a published or planned status.

The Flutter service `TeacherLessonDraftService` checks the same rules. Its default store fails closed. A live write waits for the callable, which uses an already initialized Admin app and does not initialize Firebase itself.

## Rules proposal

See `docs/backend/ai/firestore.lesson_drafts.proposal.md`. Do not paste it into the root rules from this branch.
