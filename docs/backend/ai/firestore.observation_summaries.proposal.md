# Firestore proposal: observation summaries

This is a proposal for the coordinator. It is not applied to the root rules or indexes.

The AI module reads `observation_excerpts` and `parent_links`. It writes only `observation_summaries`. Clients do not write any of these collections. The observation module owns excerpt documents. A link document is written by the account process that already knows the parent-child relationship.

## `observation_summaries/{summaryId}`

| Field | Source |
|---|---|
| `id` | Server id `summary_` plus a UUID |
| `nurseryId` | Teacher token |
| `authorUid` | Teacher token |
| `studentId` | The approved excerpts, not the request |
| `classroomId` | The approved excerpts |
| `excerptIds` | The requested ids that passed the checks |
| `summary` | Reviewed model text after redaction |
| `limitations` | Must say this is not a developmental assessment |
| `approvedByTeacher` | False until `approveObservationSummary` |
| `publishedToParents` | False until a later publish of an approved draft |
| `parentUids` | Empty until publish, then copied from `parent_links` |

Suggested rules:

```
match /observation_summaries/{summaryId} {
  allow read: if request.auth != null
    && resource.data.publishedToParents == true
    && request.auth.uid in resource.data.parentUids;
  allow write: if false;
}
```

The teacher reads a draft through the callable, which checks `authorUid`. Direct client reads of an unpublished draft stay closed in this proposal so a parent query cannot see it.

Suggested index: `nurseryId` ASC, `authorUid` ASC, `publishedToParents` ASC.

## Read dependencies

`observation_excerpts/{excerptId}` must already contain `nurseryId`, `classroomId`, `studentId`, `teacherUid`, `text`, `authorized`, and `approved`. The summary callable ignores a document unless `authorized` and `approved` are true and the teacher and nursery match the token.

`parent_links/{studentId}` must contain `nurseryId` and `parentUids`. Publish copies those uids only when `nurseryId` matches the summary. An empty or missing link fails with `no_linked_parent` and leaves the summary unpublished.
