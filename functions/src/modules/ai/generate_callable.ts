import { HttpsError, onCall } from "firebase-functions/v2/https";

import { callerFromAuthToken } from "./contract";
import { handleGenerateAi } from "./generate_handler";
import { geminiApiKey } from "./gemini_secret";

/**
 * Callable `generateAi`.
 *
 * The coordinator re-exports this from `functions/src/index.ts`.
 * Auth UID, role, and nurseryId come only from the verified token.
 * The body may contain feature, prompt, and ageBand.
 */
export const generateAi = onCall(
  {
    secrets: [geminiApiKey],
    timeoutSeconds: 30,
    memory: "256MiB",
  },
  async (request) => {
    const caller = callerFromAuthToken(request.auth?.uid, request.auth?.token);
    let secretPresent = false;
    try {
      const value = geminiApiKey.value();
      secretPresent = typeof value === "string" && value.trim().length > 0;
    } catch {
      secretPresent = false;
    }

    const result = await handleGenerateAi({
      data: request.data,
      caller,
      secretPresent,
    });
    if (!result.ok) {
      throw new HttpsError(result.code, result.message, {
        reason: result.reason,
      });
    }
    return result.response;
  },
);
