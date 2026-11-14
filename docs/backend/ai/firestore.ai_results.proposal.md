# Proposed Firestore rules and index for `ai_results`

Module proposal only. Do not paste this into root `firestore.rules` or `firestore.indexes.json`. The coordinator owns those files.

Collection: `ai_results/{resultId}`

Server-written fields:

- `ownerUid` — Auth UID from the token
- `nurseryId` — nursery claim from the token
- `sourceFeature` — accepted feature enum
- `promptSummary` — at most 80 characters, with contact details and sensitive claims removed
- `output` — reviewed model text, dropped when it contains a credential, a phone number, or a developmental or intelligence claim
- `modelUsed` — the model that produced `output`
- `generationState` — `completed`
- `reviewStatus` — `unreviewed` until the owning teacher approves publishing
- `visibility` — `draft` until that approval sets `published`
- `createdAtMs` and `updatedAtMs` — server milliseconds
- `requestId` — the generation id

The prompt body is not stored. Clients cannot create, update, or delete these documents. Delete and teacher approval go through callables that check the token.

```
match /ai_results/{resultId} {
  allow get: if signedIn()
    && resource.data.ownerUid == request.auth.uid;
  allow list: if signedIn()
    && resource.data.ownerUid == request.auth.uid;
  allow create, update, delete: if false;
}
```

`list` still needs the query to constrain `ownerUid` to the signed-in uid.

```json
{
  "collectionGroup": "ai_results",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "ownerUid", "order": "ASCENDING" },
    { "fieldPath": "createdAtMs", "order": "DESCENDING" }
  ]
}
```

Usage instrumentation lives in `ai_usage/{eventId}` and stores counts, model, feature, outcome, and estimated cost units. It does not store prompt or output text. Clients cannot read or write it:

```
match /ai_usage/{eventId} {
  allow read, write: if false;
}
```

Default deny stays in force for every other AI path. The callable uses the Admin SDK, so it must keep checking claims, tenant, feature, and payload even after these rules exist.
