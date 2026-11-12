# Authenticated Gemini callable

Task 2 wires `generateAi` to the Google GenAI Node SDK. The ordered fallback is in `docs/backend/ai/model-fallback.md`. Teacher lesson JSON and draft saving are in `docs/backend/ai/teacher-lesson-plan.md`. Activity and story JSON are in `docs/backend/ai/activity-story.md`. Parent guidance and reviewed observation summaries are in `docs/backend/ai/parent-guidance.md`. Owner-scoped result storage, daily limits, and usage records are in `docs/backend/ai/ai-results.md`. The six assistant screens call that function through `CallableAiGenerationGateway`. Deployment and the secret placeholder are in `docs/backend/ai/deployment.md`.

## Call

`generateAi` is a Firebase `onCall` function with:

- `secrets: [geminiApiKey]` where `geminiApiKey` is `defineSecret("GEMINI_API_KEY")`
- `enforceAppCheck: true`
- a verified Auth user, a `parent` or `teacher` claim, and a nursery claim
- an in-memory quota of 8 accepted generations per user per 60 seconds

The body is still only `feature`, `prompt`, and `ageBand`. Role, nursery, student, and author fields are rejected.

The key is read with `geminiApiKey.value()` inside the invocation. It is passed only to `new GoogleGenAI({ apiKey })` from `@google/genai`. It is not logged, returned, or written to Firestore. If the secret is missing, the callable returns `missing_secret` and does not call the model.

## Payloads

Success:

| Field | Value |
|---|---|
| `requestId` | `ai_req_` plus a UUID |
| `modelUsed` | The candidate that actually returned text. The chain starts at `gemini-3.8-flash`. |
| `generationState` | `completed` |
| `output` | Model text, dropped if it contains credential-shaped text |
| `safetyInstructions` | The curated nursery paragraph below |

Failure is an `HttpsError`. The message is a fixed sentence. Details contain `requestId`, `reason`, and the same `safetyInstructions`. Provider errors, including text that contains the key, are not copied into the message.

Reasons covered by the handler tests include `unauthenticated`, `unauthorized_feature`, `unexpected_field`, `missing_secret`, `app_check_required`, and `quota_exceeded`.

Safety paragraph:

> SmartNest ideas are for nursery play and learning. An adult should read the idea and adapt it before children try it. Keep the activity gentle and supervised, with no small parts, heat, or harsh materials. This assistant cannot diagnose, treat, or assess a child's health or development. Do not send a child's name, contact details, or health information.

The model system instruction repeats that paragraph and tells the model not to invent private records.

## Flutter

`GeminiAiService` still has no HTTP client. It accepts a completed gateway response only when `safetyInstructions` matches the curated paragraph. Demo screens keep using `MockAIService`.

## Coordinator requests

- Add `@google/genai` and `firebase-functions` to `functions/package.json`.
- Re-export `generateAi` from `functions/src/index.ts`.
- Set `GEMINI_API_KEY` in Secret Manager, and `functions/.secret.local` for the emulator only, after that path is gitignored.
- The quota map lives in the function instance. A shared quota store is part of the later persistence task.
- App Check debug tokens are required before emulator calls with `enforceAppCheck` can succeed. The handler also rejects a missing App Check token.
