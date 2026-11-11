# Proposed Firestore rules and index for `ai_results`

Module proposal only. Do not paste this into root `firestore.rules` or `firestore.indexes.json` from the AI branch. The coordinator owns those files.

Task 1 does not write `ai_results`. The callable returns the response to the caller and does not persist it yet. Apply this when the persistence task lands.

Collection: `ai_results/{resultId}`

Server-written fields:

- `ownerUid` — Auth UID of the caller, copied from the token
- `nurseryId` — custom claim, copied from the token
- `feature` — accepted feature enum
- `output` — sanitized model text
- `modelUsed` — the model that actually produced `output`
- `generationState` — `completed` or `unavailable`
- `reviewed` — bool, default false
- `status` — `draft` until a person reviews it
- `createdAt` — server timestamp

Document ids are server UUIDs prefixed with `ai_res_`, not timestamps.

Clients cannot create, update, or delete these documents. A later task can allow an owner to set `reviewed` through a callable, not through a direct client write.

```
match /ai_results/{resultId} {
  allow get: if signedIn()
    && resource.data.ownerUid == request.auth.uid;
  allow list: if signedIn()
    && resource.data.ownerUid == request.auth.uid;
  allow create, update, delete: if false;
}
```

`list` still needs the client query to constrain `ownerUid` to the signed-in uid. Rules are not a substitute for that query filter. Approved recipients, beyond the owner, are not granted here.

Index proposal for that owner query:

```json
{
  "collectionGroup": "ai_results",
  "queryScope": "COLLECTION",
  "fields": [
    { "fieldPath": "ownerUid", "order": "ASCENDING" },
    { "fieldPath": "createdAt", "order": "DESCENDING" }
  ]
}
```

Default deny stays in force for every other AI path. The callable uses the Admin SDK, so it must keep checking claims, tenant, feature, and payload even after these rules exist.
