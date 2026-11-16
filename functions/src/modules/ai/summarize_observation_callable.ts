import { HttpsError, onCall } from "firebase-functions/v2/https";

import { callerFromAuthToken } from "./contract";
import { createGoogleVertexGenerator } from "./vertex_client";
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
    enforceAppCheck: true,
    timeoutSeconds: 30,
    memory: "256MiB",
  },
  async (request) => {
    const stores = await observationStoresFromAdmin();
    const project = process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT;
    let generator: AiGenerator | undefined;
    if (project && stores != null) {
      try {
        generator = await createGoogleVertexGenerator(project, { breaker: modelBreaker });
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
