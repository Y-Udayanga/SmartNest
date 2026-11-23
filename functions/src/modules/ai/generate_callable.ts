import { HttpsError, onCall } from "firebase-functions/v2/https";

import { callerFromAuthToken } from "./contract";
import { createGoogleVertexGenerator } from "./vertex_client";
import { type AiGenerator, clientView, handleGenerateAi } from "./generate_handler";
import { aiResultCancellation } from "./ai_result_callable";
import { aiResultStoreFromAdmin } from "./ai_result_store";
import { ModelCircuitBreaker } from "./model_fallback";
import { MemoryAiBudget, MemoryAiQuota, MemoryUsageLedger } from "./quota";

const quota = new MemoryAiQuota();
const budget = new MemoryAiBudget();
const usage = new MemoryUsageLedger();
const modelBreaker = new ModelCircuitBreaker();
let cachedGenerator: Promise<AiGenerator> | undefined;
let cachedProject: string | undefined;

/**
 * Callable `generateAi`.
 *
 * The coordinator re-exports this from `functions/src/index.ts`.
 * Auth UID, role, and nurseryId come only from the verified token.
 * App Check is required. Vertex AI uses runtime ADC and the project billing account.
 * A Developer API key is not used by the production generation path.
 */
export const generateAi = onCall(
  {
    enforceAppCheck: true,
    timeoutSeconds: 30,
    memory: "256MiB",
  },
  async (request) => {
    const project = process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT;
    let generator: AiGenerator | undefined;
    if (project) {
      try {
        if (!cachedGenerator || cachedProject !== project) {
          cachedProject = project;
          cachedGenerator = createGoogleVertexGenerator(project, { breaker: modelBreaker });
        }
        generator = await cachedGenerator;
      } catch {
        cachedGenerator = undefined;
        generator = {
          async generate() {
            throw new Error("client_unavailable");
          },
        };
      }
    }

    const results = await aiResultStoreFromAdmin();
    const result = await handleGenerateAi({
      data: request.data,
      caller: callerFromAuthToken(request.auth?.uid, request.auth?.token),
      appCheckPresent: request.app != null,
      secretPresent: Boolean(project), // Coordinator compatibility: ADC is configured.
      generator,
      quota,
      budget,
      cancellation: aiResultCancellation,
      results: results ?? undefined,
      usage,
      nowMs: Date.now(),
    });
    const view = clientView(result);
    if (view.status === "failure") {
      throw new HttpsError(view.code, view.message, view.details);
    }
    return view.body;
  },
);
