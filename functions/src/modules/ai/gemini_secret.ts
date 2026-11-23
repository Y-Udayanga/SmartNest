import { defineSecret } from "firebase-functions/params";

import { GEMINI_SECRET_NAME } from "./constants";

/**
 * Server-only Gemini credential.
 *
 * Production: `firebase functions:secrets:set GEMINI_API_KEY`
 * Emulator only: `functions/.secret.local` with
 * `GEMINI_API_KEY=REPLACE_LOCALLY_WITH_ACTUAL_SECRET`
 *
 * Do not commit that file, print the value, or pass it through Flutter,
 * a compile-time define, firebase options, or Firestore.
 */
export const geminiApiKey = defineSecret(GEMINI_SECRET_NAME);
