import { randomUUID } from "node:crypto";

import {
  APPROVED_MODELS,
  type AiGenerationState,
  MAX_OUTPUT_LENGTH,
} from "./constants";
import {
  type AiRejection,
  callerFromAuthToken,
  evaluate,
  type VerifiedAiCaller,
} from "./contract";

export interface AiSuccessResponse {
  requestId: string;
  modelUsed: string | null;
  generationState: AiGenerationState;
  output: string | null;
}

export type GenerateHandlerResult =
  | { ok: true; response: AiSuccessResponse }
  | AiRejection;

export interface AiGeneratorInput {
  feature: string;
  prompt: string;
  ageBand: string;
  requestId: string;
}

export interface AiGeneratorResult {
  modelUsed: string;
  output: string;
}

/** Port for a later Gemini call. This task does not invoke a model SDK. */
export interface AiGenerator {
  generate(input: AiGeneratorInput): Promise<AiGeneratorResult>;
}

export interface GenerateHandlerInput {
  data: unknown;
  caller: VerifiedAiCaller | null;
  secretPresent: boolean;
  generator?: AiGenerator;
  createRequestId?: () => string;
}

export function createAiRequestId(): string {
  return `ai_req_${randomUUID()}`;
}

export function handleGenerateAi(input: GenerateHandlerInput): Promise<GenerateHandlerResult> {
  const decision = evaluate(input.data, input.caller);
  if (!decision.ok) return Promise.resolve(decision);

  const requestId = (input.createRequestId ?? createAiRequestId)();
  if (!input.secretPresent || input.generator == null) {
    return Promise.resolve({
      ok: true,
      response: {
        requestId,
        modelUsed: null,
        generationState: "unavailable",
        output: null,
      },
    });
  }

  return completeWithGenerator(input.generator, decision.value, requestId);
}

async function completeWithGenerator(
  generator: AiGenerator,
  value: { feature: string; prompt: string; ageBand: string },
  requestId: string,
): Promise<GenerateHandlerResult> {
  let generated: AiGeneratorResult;
  try {
    generated = await generator.generate({
      feature: value.feature,
      prompt: value.prompt,
      ageBand: value.ageBand,
      requestId,
    });
  } catch {
    return {
      ok: false,
      code: "failed-precondition",
      reason: "generation_failed",
      message: "The assistant could not finish that request.",
    };
  }

  const modelUsed = generated.modelUsed.trim();
  const output = generated.output.trim();
  if (!(APPROVED_MODELS as readonly string[]).includes(modelUsed)) {
    return {
      ok: false,
      code: "failed-precondition",
      reason: "unapproved_model",
      message: "The assistant could not use an approved model.",
    };
  }
  if (output.length === 0 || output.length > MAX_OUTPUT_LENGTH) {
    return {
      ok: false,
      code: "failed-precondition",
      reason: output.length === 0 ? "generation_failed" : "oversized_output",
      message: "The assistant could not finish that request.",
    };
  }

  return {
    ok: true,
    response: {
      requestId,
      modelUsed,
      generationState: "completed",
      output,
    },
  };
}

export { callerFromAuthToken };
