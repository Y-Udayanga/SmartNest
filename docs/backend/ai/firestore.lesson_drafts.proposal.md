# Proposed Firestore rules and index for AI lesson drafts

Module proposal only. Do not paste this into root `firestore.rules` or `firestore.indexes.json` from the AI branch. The coordinator owns those files.

`saveAiLessonDraft` writes with the Admin SDK after it has checked the teacher claim, the nursery claim, and the assigned classroom. Clients do not write this collection.

Collection: `lesson_plans/{draftId}`

Server-written fields:

- `authorUid` — Auth UID of the teacher
- `nurseryId` — custom claim
- `classroomId` and `classroomName` — copied from the verified assignment
- `title`, `ageRange`, `durationMinutes`, `objectives`, `materials`, `steps`, `adaptation`, `safety`
- `stepActivities` — the same lines as `steps`, for the teacher module
- `estimatedDurationMinutes` — the same value as `durationMinutes`
- `teacherNotes` — adaptation plus safety
- `planStatus` — `draft`
- `published` — false

The document has no student id and no child name. Document ids are server UUIDs prefixed with `lesson_`.

```
match /lesson_plans/{draftId} {
  allow get: if signedIn()
    && request.auth.token.role == "teacher"
    && request.auth.token.nurseryId == resource.data.nurseryId
    && resource.data.authorUid == request.auth.uid
    && resource.data.planStatus == "draft"
    && resource.data.published == false;
  allow list: if signedIn()
    && request.auth.token.role == "teacher"
    && request.auth.token.nurseryId == resource.data.nurseryId
    && resource.data.authorUid == request.auth.uid;
  allow create, update, delete: if false;
}
```

A later teacher-module task can let the assigned teacher edit the draft through a callable. This proposal does not grant a client update, and it does not grant a path that sets `published` or `planStatus` to anything other than `draft`.

Index proposal for the teacher's own drafts:

```json
{
  "collectionGroup": "lesson_plans",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "authorUid", "order": "ASCENDING" },
    { "fieldPath": "nurseryId", "order": "ASCENDING" }
  ]
}
```
