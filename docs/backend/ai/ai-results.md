# Owner-scoped AI results

Completed `generateAi` responses are stored under `ai_results/{id}` when the Admin app is already initialized. The document id is `ai_res_` plus a UUID. The callable response shape is unchanged, so the id is not added to that payload. Owners read and delete through separate callables.

The stored fields are `ownerUid`, `nurseryId`, `sourceFeature`, `promptSummary`, `output`, `modelUsed`, `generationState`, `reviewStatus`, `visibility`, `createdAtMs`, `updatedAtMs`, and `requestId`. `ownerUid` and `nurseryId` come from the token. A new result is `unreviewed` and `draft`.

`promptSummary` is at most 80 characters. Email addresses, phone numbers, developmental-delay claims, and intelligence scores are removed before it is stored. The prompt body is not a field on the result or on the usage record.

## Limits

The existing window remains 8 accepted generations per user per 60 seconds. A daily cap of 40 requests and a daily character budget of 80,000 reserved characters are checked first. The budget reserves the prompt length plus the 8,000-character output maximum, then commits the real output length. A denied request does not call the model.

Usage events record the feature, model, character counts, an estimated cost unit, and an outcome (`completed`, `cancelled`, `filtered`, `quota`, or `store_failed`). They do not record prompt or output text.

Sensitive model text, including credential-shaped text, phone numbers, and developmental or intelligence claims, is not returned and is not stored.

## Access

| Action | Callable | Who |
|---|---|---|
| List own results | `listAiResults` | The token uid and nursery. Other owners are filtered out. |
| Delete a draft | `deleteAiResult` | The owner. Body is only `resultId`. Published results stay. |
| Approve publishing | `approveAiResult` | The teacher who owns a teacher, activity, or story result. |
| Cancel an in-flight request | `cancelAiRequest` | The uid that started it. Body is only `requestId`. |

A role, nursery, owner, or student id in any of these bodies is `unexpected_field`. A parent cannot approve publishing. A teacher cannot delete or publish another person's result. Cancellation after the model returns drops the text and leaves nothing in `ai_results`.

The in-memory quota, budget, usage ledger, and cancellation set are per function instance. The Firestore write is the durable copy. The coordinator re-exports `listAiResults`, `deleteAiResult`, `approveAiResult`, and `cancelAiRequest`.

Rules and the owner index are in `docs/backend/ai/firestore.ai_results.proposal.md`.
