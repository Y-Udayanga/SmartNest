import { HttpsError, onCall } from "firebase-functions/v2/https";

import { callerFromAuthToken } from "./contract";
import {
  assignmentsFromClaims,
  handleSaveLessonDraft,
  lessonDraftStoreFromAdmin,
} from "./lesson_draft";

/**
 * Callable `saveAiLessonDraft`.
 *
 * The coordinator re-exports this from `functions/src/index.ts`.
 * Role, nursery, author, and classroom assignment come from the verified token.
 * The saved document stays a draft.
 */
export const saveAiLessonDraft = onCall(
  {
    enforceAppCheck: true,
    timeoutSeconds: 15,
    memory: "256MiB",
  },
  async (request) => {
    const caller = callerFromAuthToken(request.auth?.uid, request.auth?.token);
    const store = await lessonDraftStoreFromAdmin();
    const result = await handleSaveLessonDraft({
      data: request.data,
      caller,
      appCheckPresent: request.app != null,
      assignments: assignmentsFromClaims(request.auth?.token, caller),
      store: store ?? undefined,
    });
    if (!result.ok) {
      throw new HttpsError(result.code, result.message, {
        reason: result.reason,
      });
    }
    return result.draft;
  },
);
