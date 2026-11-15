import { HttpsError, onCall } from "firebase-functions/v2/https";

import { callerFromAuthToken } from "./contract";
import { createGoogleGenAiGenerator } from "./gemini_client";
import { geminiApiKey } from "./gemini_secret";
import type { AiGenerator } from "./generate_handler";
import { ModelCircuitBreaker } from "./model_fallback";
import {
  handleApproveObservationSummary,
  handlePublishObservationSummary,
  handleSummarizeObservations,
  observationStoresFromAdmin,
} from "./observation_summary";

const modelBreaker = new ModelCircuitBreaker();

/**
 * Observation summary callables.
 *
 * The coordinator re-exports these from `functions/src/index.ts`.
 * Excerpt text, parent lists, role, and nursery come from verified records,
 * not from the callable body. Publishing stays closed until the teacher
 * approves the stored draft.
 */
export const summarizeObservation = onCall(
  {
    secrets: [geminiApiKey],
    enforceAppCheck: true,
    timeoutSeconds: 30,
    memory: "256MiB",
  },
  async (request) => {
    const stores = await observationStoresFromAdmin();
    const secret = readBoundSecret();
    let generator: AiGenerator | undefined;
    if (secret != null && stores != null) {
      try {
        generator = await createGoogleGenAiGenerator(secret, { breaker: modelBreaker });
      } catch {
        generator = undefined;
      }
    }
    const result = await handleSummarizeObservations({
      data: request.data,
      caller: callerFromAuthToken(request.auth?.uid, request.auth?.token),
      appCheckPresent: request.app != null,
      excerpts: stores?.excerpts ?? { async load() { return []; } },
      store: stores?.summaries,
      generator,
    });
    if (!result.ok) throw new HttpsError(result.code, result.message, { reason: result.reason });
    return {
      id: result.summary.id,
      summary: result.summary.summary,
      limitations: result.summary.limitations,
      approvedByTeacher: false,
      publishedToParents: false,
    };
  },
);

export const approveObservationSummary = onCall(
  {
    enforceAppCheck: true,
    timeoutSeconds: 15,
    memory: "256MiB",
  },
  async (request) => {
    const stores = await observationStoresFromAdmin();
    if (stores == null) {
      throw new HttpsError("failed-precondition", "The summary could not be found.", {
        reason: "summary_unavailable",
      });
    }
    const result = await handleApproveObservationSummary({
      data: request.data,
      caller: callerFromAuthToken(request.auth?.uid, request.auth?.token),
      appCheckPresent: request.app != null,
      store: stores.summaries,
    });
    if (!result.ok) throw new HttpsError(result.code, result.message, { reason: result.reason });
    return { id: result.summary.id, approvedByTeacher: true, publishedToParents: false };
  },
);

export const publishObservationSummary = onCall(
  {
    enforceAppCheck: true,
    timeoutSeconds: 15,
    memory: "256MiB",
  },
  async (request) => {
    const stores = await observationStoresFromAdmin();
    if (stores == null) {
      throw new HttpsError("failed-precondition", "The summary could not be found.", {
        reason: "summary_unavailable",
      });
    }
    const result = await handlePublishObservationSummary({
      data: request.data,
      caller: callerFromAuthToken(request.auth?.uid, request.auth?.token),
      appCheckPresent: request.app != null,
      store: stores.summaries,
      parents: stores.parents,
    });
    if (!result.ok) throw new HttpsError(result.code, result.message, { reason: result.reason });
    return { id: result.summary.id, publishedToParents: true };
  },
);

function readBoundSecret(): string | null {
  try {
    const value = geminiApiKey.value();
    if (typeof value !== "string") return null;
    const trimmed = value.trim();
    return trimmed.length > 0 ? trimmed : null;
  } catch {
    return null;
  }
}
