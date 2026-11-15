import { HttpsError, onCall } from "firebase-functions/v2/https";

import { callerFromAuthToken } from "./contract";
import { createGoogleGenAiGenerator } from "./gemini_client";
import { geminiApiKey } from "./gemini_secret";
import { type AiGenerator, clientView, handleGenerateAi } from "./generate_handler";
import { aiResultCancellation } from "./ai_result_callable";
import { aiResultStoreFromAdmin } from "./ai_result_store";
import { ModelCircuitBreaker } from "./model_fallback";
import { MemoryAiBudget, MemoryAiQuota, MemoryUsageLedger } from "./quota";

const quota = new MemoryAiQuota();
const budget = new MemoryAiBudget();
const usage = new MemoryUsageLedger();
const modelBreaker = new ModelCircuitBreaker();

/**
 * Callable `generateAi`.
 *
 * The coordinator re-exports this from `functions/src/index.ts`.
 * Auth UID, role, and nurseryId come only from the verified token.
 * App Check is required. The Gemini key is read from the bound secret
 * at invocation time and is passed only into the GenAI client constructor.
 */
export const generateAi = onCall(
  {
    secrets: [geminiApiKey],
    enforceAppCheck: true,
    timeoutSeconds: 30,
    memory: "256MiB",
  },
  async (request) => {
    const secret = readBoundSecret();
    let generator: AiGenerator | undefined;
    if (secret != null) {
      try {
        generator = await createGoogleGenAiGenerator(secret, { breaker: modelBreaker });
      } catch {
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
      secretPresent: secret != null,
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
