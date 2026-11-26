# AI deployment and Secret Manager

Placeholders only. Do not put a real key in this file, in Flutter source, or in a compiled client define.

## Secret

Name: `GEMINI_API_KEY`

```bash
firebase functions:secrets:set GEMINI_API_KEY
```

When prompted, enter `REPLACE_WITH_SECRET_MANAGER_VALUE`.

Emulator only, after the integration lead ignores `functions/.secret.local`:

```dotenv
GEMINI_API_KEY=REPLACE_WITH_LOCAL_EMULATOR_VALUE
```

The Flutter app must not receive this value. There is no `--dart-define`, `.env`, or client config entry for it.

## Functions the integration lead exports

Add these to `functions/src/index.ts`. This module does not edit that file.

```ts
export { generateAi } from "./modules/ai/generate_callable";
export { saveAiLessonDraft } from "./modules/ai/save_lesson_draft_callable";
export {
  summarizeObservation,
  approveObservationSummary,
  publishObservationSummary,
} from "./modules/ai/summarize_observation_callable";
export {
  listAiResults,
  deleteAiResult,
  approveAiResult,
  cancelAiRequest,
} from "./modules/ai/ai_result_callable";
```

Dependencies to add in `functions/package.json`, not from this branch:

- `firebase-functions`
- `firebase-admin`
- `@google/genai`

## Flutter dependency request

Add `cloud_functions` to `pubspec.yaml`. This branch does not edit that file.

Bind `FirebaseFunctions.instance.httpsCallable('generateAi')` to `AiCallableClient`. The body stays `feature`, `prompt`, and `ageBand`. Role, nursery, and owner stay on the Auth token. Map a network failure to `AiCallableTransportException(AiCallableTransportKind.offline)`.

Until that binding exists, the six assistant screens use `CallableAiGenerationGateway` and fail closed. `AIController.reset` restores `MockAIService` for the existing demo widget tests only.

## Emulator

The Firebase emulator suite is not started from this branch because root `firebase.json` is coordinator-owned. The contract tests call the handler and the Flutter parser with the same response fields the emulator function would return.

Suggested emulator command, after the root config exists:

```bash
firebase emulators:start --only auth,functions,firestore
```
