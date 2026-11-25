import { HttpsError, onCall } from "firebase-functions/v2/https";

import {
  aiResultStoreFromAdmin,
  handleApproveAiResult,
  handleCancelAiRequest,
  handleDeleteAiResult,
  handleListAiResults,
} from "./ai_result_store";
import { callerFromAuthToken } from "./contract";
import { MemoryCancellation } from "./quota";

/**
 * Owner-scoped result callables.
 *
 * The coordinator re-exports these from `functions/src/index.ts`.
 * Role, nursery, and owner come from the verified token. The body cannot
 * supply them. These functions do not read a prompt body.
 */
export const aiResultCancellation = new MemoryCancellation();

export const listAiResults = onCall(
  { enforceAppCheck: true, timeoutSeconds: 15, memory: "256MiB" },
  async (request) => {
    const store = await aiResultStoreFromAdmin();
    if (store == null) {
      throw new HttpsError("failed-precondition", "The result could not be found.", { reason: "result_unavailable" });
    }
    const result = await handleListAiResults({
      data: request.data ?? {},
      caller: callerFromAuthToken(request.auth?.uid, request.auth?.token),
      appCheckPresent: request.app != null,
      store,
    });
    if (!result.ok) throw new HttpsError(result.code, result.message, { reason: result.reason });
    return { results: result.results };
  },
);

export const deleteAiResult = onCall(
  { enforceAppCheck: true, timeoutSeconds: 15, memory: "256MiB" },
  async (request) => {
    const store = await aiResultStoreFromAdmin();
    if (store == null) {
      throw new HttpsError("failed-precondition", "The result could not be found.", { reason: "result_unavailable" });
    }
    const result = await handleDeleteAiResult({
      data: request.data,
      caller: callerFromAuthToken(request.auth?.uid, request.auth?.token),
      appCheckPresent: request.app != null,
      store,
    });
    if (!result.ok) throw new HttpsError(result.code, result.message, { reason: result.reason });
    return { deleted: true };
  },
);

export const approveAiResult = onCall(
  { enforceAppCheck: true, timeoutSeconds: 15, memory: "256MiB" },
  async (request) => {
    const store = await aiResultStoreFromAdmin();
    if (store == null) {
      throw new HttpsError("failed-precondition", "The result could not be found.", { reason: "result_unavailable" });
    }
    const result = await handleApproveAiResult({
      data: request.data,
      caller: callerFromAuthToken(request.auth?.uid, request.auth?.token),
      appCheckPresent: request.app != null,
      store,
      nowMs: Date.now(),
    });
    if (!result.ok) throw new HttpsError(result.code, result.message, { reason: result.reason });
    return {
      id: result.result.id,
      reviewStatus: result.result.reviewStatus,
      visibility: result.result.visibility,
    };
  },
);

export const cancelAiRequest = onCall(
  { enforceAppCheck: true, timeoutSeconds: 15, memory: "256MiB" },
  async (request) => {
    const result = await handleCancelAiRequest({
      data: request.data,
      caller: callerFromAuthToken(request.auth?.uid, request.auth?.token),
      appCheckPresent: request.app != null,
      cancellation: aiResultCancellation,
    });
    if (!result.ok) throw new HttpsError(result.code, result.message, { reason: result.reason });
    return { cancelled: true };
  },
);
