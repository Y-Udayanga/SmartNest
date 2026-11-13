# AI audit, callable contract, and secret design

This note covers task 1 for `backend/ai`. It records the client Gemini path that was replaced and the contract the Cloud Function now enforces. It does not claim that model fallback, result persistence, or a live Gemini call are implemented.

## What was outdated

`lib/features/ai/services/gemini_ai_service.dart` used to call the Gemini API from the Flutter app:

- It imported `package:google_generative_ai` and constructed `GenerativeModel` on the device.
- The key came from `GeminiConfig.apiKey` in `lib/core/config/gemini_config.dart`. That getter reads `String.fromEnvironment('GEMINI_API_KEY')` (`--dart-define`) and otherwise returns `GeminiConfig.localApiKey`.
- `localApiKey` is a non-placeholder literal in source. Treat that credential as exposed. Rotate it in Google AI Studio or Google Cloud, then remove the literal. This module does not read that file anymore. Removing the literal is a coordinator change because `lib/core/config/` is outside the AI paths.
- `GeminiConfig.defaultModel` is `gemini-3.8-flash`, not `gemini-1.5-flash`. The client fallback chain still ends in `gemini-1.5-flash` and includes bare `gemini-3-flash`. That chain also orders `gemini-3.7-flash` before `gemini-3.6-flash`. The team chain is the approved list below.
- The old client caught every model error, including auth and safety failures, and tried the next model. The team rule is to fall back only for availability failures. Fallback execution is a later task.
- `generateDailySummary` interpolated a child name into the prompt. That method is gone.
- `AIController` still uses `MockAIService` and `MockAuthRepository` for the demo screens. That path is unchanged.
- `AIRequest.toIntegrationPayload` is the legacy demo map (`id`, `type`, `createdAt`, `prompt`, `parameters`). It correctly omits `ownerUserId`. It is not the callable body.
- `AIResult` still has no `modelUsed` or `generationState`. Those fields live on the callable response until a later persistence task stores them on `ai_results`.

`google_generative_ai` remains in `pubspec.yaml`. The AI module no longer imports it. Removing the dependency is reserved for the coordinator.

## Callable

Name: `generateAi`  
Export, when the functions package exists: `functions/src/modules/ai/generate_callable.ts`  
The coordinator adds this to `functions/src/index.ts`:

```ts
export { generateAi } from "./modules/ai/generate_callable";
```

The handler checks the verified Firebase Auth token only. `role` and `nurseryId` must be custom claims set by a trusted Admin SDK action. `Parent`, `administrator`, or a missing claim is not treated as `parent`.

### Request

JSON object. Any other field is rejected, including `role`, `nurseryId`, `studentId`, `ownerUid`, `authorUid`, `uid`, `apiKey`, `childName`, and `requestId`.

| Field | Rule |
|---|---|
| `feature` | `teacherCopilot`, `activityGeneration`, `storyGeneration`, `parentCoaching` |
| `prompt` | String, at most 800 UTF-16 code units before trim, at least 3 letters or digits after trim. No health details, names, email, or phone. |
| `ageBand` | `2–3 years`, `3–4 years`, `3–5 years`, `4–5 years`, `4–6 years`, `5–6 years`. A hyphen is normalized to the en dash. |

Role matrix, same as `AIFeatureAccess`:

| Claim | Features |
|---|---|
| `parent` | activity generation, stories, parent coach |
| `teacher` | teacher copilot, activity generation, stories |
| `admin` | none |
| missing or unknown | none |

A parent or teacher also needs a non-empty `nurseryId` claim. The body cannot supply one.

### Response

| Field | Rule |
|---|---|
| `requestId` | Server id, `ai_req_` plus a UUID. Not a timestamp and not a client id. |
| `modelUsed` | Approved model id. This gateway asks for `gemini-3.8-flash`. |
| `generationState` | `completed` when the model returns usable text. |
| `output` | Sanitized text when completed. Capped at 8000 characters. |
| `safetyInstructions` | Curated nursery paragraph. The same paragraph is attached to failures. |

Approved `modelUsed` values, in team order:

1. `gemini-3.8-flash`
2. `gemini-3.6-flash`
3. `gemini-3.7-flash`
4. `gemini-3.5-flash`
5. `gemini-3.5-flash-lite`
6. `gemini-2.5-flash-lite`
7. `gemini-3-flash-preview`
8. `gemini-3.1-flash-lite`

`gemini-1.5-flash` and bare `gemini-3-flash` are rejected. A failed generator does not return the provider error text, so a secret cannot leak through the message.

This task does not choose among the fallback models. The callable asks `@google/genai` for `gemini-3.8-flash` only. A missing secret is rejected with `missing_secret` and a redacted message. See `docs/backend/ai/gemini-callable.md`. The Flutter default gateway does not call the network. Demo screens keep using `MockAIService`.

## Secret

`functions/src/modules/ai/gemini_secret.ts` binds the credential with `defineSecret("GEMINI_API_KEY")`. `generateAi` declares `secrets: [geminiApiKey]`.

Production:

```bash
firebase functions:secrets:set GEMINI_API_KEY
```

Emulator only, file `functions/.secret.local` (do not commit):

```dotenv
GEMINI_API_KEY=REPLACE_LOCALLY_WITH_ACTUAL_SECRET
```

Root `.gitignore` does not currently ignore `functions/.secret.local`. That ignore rule is a coordinator edit. Do not create the local file until the ignore is in place, or keep it untracked.

The Flutter app must not receive this value through `--dart-define`, `.env`, or `firebase_options.dart`.

## Flutter boundary

`GeminiAiService` implements `AIService` and depends on `AiGenerationGateway`. The concrete `cloud_functions` client is blocked until the coordinator adds that package to `pubspec.yaml`. Widget behavior is unchanged because `AIController` still uses the mock service.

## Not in this task

- Model fallback execution and provider model-list filtering
- Writing `ai_results` documents
- Per-user rate, token, spend, and latency caps
- App Check enforcement on the callable (turn it on after the foundation enables App Check)
- Re-export from `functions/src/index.ts`, `functions/package.json`, and `functions/tsconfig.json`
