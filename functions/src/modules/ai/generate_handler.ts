import { randomUUID } from "node:crypto";

import {
  APPROVED_MODELS,
  type AiErrorCode,
  MAX_OUTPUT_LENGTH,
  PRIMARY_MODEL,
} from "./constants";
import {
  type AiRejection,
  callerFromAuthToken,
  evaluate,
  type VerifiedAiCaller,
} from "./contract";
import { type AiQuota, MemoryAiQuota } from "./quota";
import {
  ActivityStoryRejected,
  activityStoryFailureMessage,
  parseActivity,
  parseStory,
  preflightActivityStory,
} from "./activity_story";
import {
  ParentGuidanceRejected,
  parentCoachRedirect,
  parentFailureMessage,
  parseParentGuidance,
} from "./parent_guidance";
import {
  LessonPlanRejected,
  lessonFailureMessage,
  parseTeacherLesson,
} from "./lesson_plan";
import {
  buildLessonSystemInstruction,
  containsSensitiveMaterial,
  EDUCATIONAL_SAFETY_INSTRUCTIONS,
} from "./safety";

export interface AiSuccessResponse {
  requestId: string;
  modelUsed: string;
  generationState: "completed";
  output: string;
  safetyInstructions: string;
}

export interface AiFailurePayload {
  ok: false;
  requestId: string;
  code: AiErrorCode;
  reason: string;
  message: string;
  safetyInstructions: string;
}

export type GenerateHandlerResult =
  | { ok: true; response: AiSuccessResponse }
  | AiFailurePayload;

export interface AiGeneratorInput {
  feature: string;
  prompt: string;
  ageBand: string;
  requestId: string;
  model: string;
  systemInstruction: string;
}

export interface AiGeneratorResult {
  modelUsed: string;
  output: string;
}

/** Port implemented by the Google GenAI adapter. Tests pass a fake. */
export interface AiGenerator {
  generate(input: AiGeneratorInput): Promise<AiGeneratorResult>;
}

export interface GenerateHandlerInput {
  data: unknown;
  caller: VerifiedAiCaller | null;
  /** Verified App Check token. Missing tokens fail closed. */
  appCheckPresent?: boolean;
  secretPresent: boolean;
  generator?: AiGenerator;
  quota?: AiQuota;
  nowMs?: number;
  createRequestId?: () => string;
}

export interface ClientSuccessView {
  status: "success";
  body: AiSuccessResponse;
}

export interface ClientFailureView {
  status: "failure";
  code: AiErrorCode;
  message: string;
  details: {
    requestId: string;
    reason: string;
    safetyInstructions: string;
  };
}

export function createAiRequestId(): string {
  return `ai_req_${randomUUID()}`;
}

export function handleGenerateAi(input: GenerateHandlerInput): Promise<GenerateHandlerResult> {
  const requestId = (input.createRequestId ?? createAiRequestId)();
  const decision = evaluate(input.data, input.caller);
  if (!decision.ok) return Promise.resolve(fail(requestId, decision));

  if (input.appCheckPresent !== true) {
    return Promise.resolve(
      fail(requestId, {
        ok: false,
        code: "unauthenticated",
        reason: "app_check_required",
        message: "The app could not be verified.",
      }),
    );
  }

  if (decision.value.feature === "parentCoaching") {
    const redirect = parentCoachRedirect(decision.value.prompt);
    if (redirect) {
      return Promise.resolve(
        fail(requestId, {
          ok: false,
          code: "failed-precondition",
          reason: redirect.reason,
          message: redirect.message,
        }),
      );
    }
  }

  if (!input.secretPresent || input.generator == null) {
    return Promise.resolve(
      fail(requestId, {
        ok: false,
        code: "failed-precondition",
        reason: "missing_secret",
        message: "The assistant is not available right now.",
      }),
    );
  }

  const early = preflightActivityStory(decision.value.feature, decision.value.prompt);
  if (early) {
    return Promise.resolve(
      fail(requestId, {
        ok: false,
        code: "invalid-argument",
        reason: early.reason,
        message: early.message,
      }),
    );
  }

  const caller = input.caller;
  if (caller == null) {
    return Promise.resolve(
      fail(requestId, {
        ok: false,
        code: "unauthenticated",
        reason: "unauthenticated",
        message: "Sign in is required.",
      }),
    );
  }

  const quota = input.quota ?? new MemoryAiQuota();
  const slot = quota.tryConsume(caller.uid, input.nowMs ?? Date.now());
  if (!slot.allowed) {
    return Promise.resolve(
      fail(requestId, {
        ok: false,
        code: "resource-exhausted",
        reason: "quota_exceeded",
        message: "The assistant is pausing briefly. Please try again in a minute.",
      }),
    );
  }

  return completeWithGenerator(input.generator, decision.value, requestId);
}

/** Maps a handler result to the callable body or a redacted HttpsError detail. */
export function clientView(result: GenerateHandlerResult): ClientSuccessView | ClientFailureView {
  if (result.ok) {
    return { status: "success", body: result.response };
  }
  return {
    status: "failure",
    code: result.code,
    message: result.message,
    details: {
      requestId: result.requestId,
      reason: result.reason,
      safetyInstructions: result.safetyInstructions,
    },
  };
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
      model: PRIMARY_MODEL,
      systemInstruction: buildLessonSystemInstruction(value.feature, value.ageBand),
    });
  } catch (error) {
    if (error instanceof LessonPlanRejected) {
      return fail(requestId, {
        ok: false,
        code: "failed-precondition",
        reason: error.reason,
        message: lessonFailureMessage(error.reason),
      });
    }
    if (error instanceof ActivityStoryRejected) {
      return fail(requestId, {
        ok: false,
        code: "failed-precondition",
        reason: error.reason,
        message: activityStoryFailureMessage(error.reason),
      });
    }
    if (error instanceof ParentGuidanceRejected) {
      return fail(requestId, {
        ok: false,
        code: "failed-precondition",
        reason: error.reason,
        message: parentFailureMessage(error.reason),
      });
    }
    return fail(requestId, {
      ok: false,
      code: "failed-precondition",
      reason: "generation_failed",
      message: "The assistant could not finish that request.",
    });
  }

  const modelUsed = generated.modelUsed.trim();
  const output = generated.output.trim();
  if (!(APPROVED_MODELS as readonly string[]).includes(modelUsed)) {
    return fail(requestId, {
      ok: false,
      code: "failed-precondition",
      reason: "unapproved_model",
      message: "The assistant could not use an approved model.",
    });
  }
  if (output.length === 0 || output.length > MAX_OUTPUT_LENGTH || containsSensitiveMaterial(output)) {
    return fail(requestId, {
      ok: false,
      code: "failed-precondition",
      reason: output.length > MAX_OUTPUT_LENGTH ? "oversized_output" : "generation_failed",
      message: "The assistant could not finish that request.",
    });
  }

  let returned = output;
  if (value.feature === "teacherCopilot") {
    const lesson = parseTeacherLesson(output, value.ageBand);
    if (!lesson.ok) {
      return fail(requestId, {
        ok: false,
        code: "failed-precondition",
        reason: lesson.reason,
        message: lessonFailureMessage(lesson.reason),
      });
    }
    returned = lesson.canonical;
  } else if (value.feature === "activityGeneration" || value.feature === "storyGeneration") {
    const parsed =
      value.feature === "storyGeneration"
        ? parseStory(output, value.ageBand, value.prompt)
        : parseActivity(output, value.ageBand, value.prompt);
    if (!parsed.ok) {
      return fail(requestId, {
        ok: false,
        code: "failed-precondition",
        reason: parsed.reason,
        message: activityStoryFailureMessage(parsed.reason),
      });
    }
    returned = parsed.canonical;
  } else if (value.feature === "parentCoaching") {
    const guidance = parseParentGuidance(output, value.ageBand);
    if (!guidance.ok) {
      return fail(requestId, {
        ok: false,
        code: "failed-precondition",
        reason: guidance.reason,
        message: parentFailureMessage(guidance.reason),
      });
    }
    returned = guidance.canonical;
  }

  return {
    ok: true,
    response: {
      requestId,
      modelUsed,
      generationState: "completed",
      output: returned,
      safetyInstructions: EDUCATIONAL_SAFETY_INSTRUCTIONS,
    },
  };
}

function fail(requestId: string, rejection: AiRejection): AiFailurePayload {
  return {
    ok: false,
    requestId,
    code: rejection.code,
    reason: rejection.reason,
    message: rejection.message,
    safetyInstructions: EDUCATIONAL_SAFETY_INSTRUCTIONS,
  };
}

export { callerFromAuthToken };
