import {
  APPROVED_MODELS,
  CIRCUIT_FAILURE_THRESHOLD,
  CIRCUIT_OPEN_MS,
  FALLBACK_BASE_BACKOFF_MS,
  FALLBACK_JITTER_RATIO,
  FALLBACK_MAX_BACKOFF_MS,
  FALLBACK_MAX_CALLS,
  FALLBACK_MAX_LATENCY_MS,
} from "./constants";
import { ActivityStoryRejected, reviewActivityOrStory } from "./activity_story";
import { LessonPlanRejected, reviewTeacherLessonOutput } from "./lesson_plan";
import { ParentGuidanceRejected, reviewParentGuidance } from "./parent_guidance";
import type { AiGenerator, AiGeneratorInput, AiGeneratorResult } from "./generate_handler";

export type StopReason =
  | "billing"
  | "auth"
  | "permission"
  | "unsafe"
  | "bad_content"
  | "exhausted"
  | "catalog"
  | "circuit";

/** Failure that does not include provider text or credentials. */
export class FallbackStopped extends Error {
  readonly reason: StopReason;

  constructor(reason: StopReason) {
    super(reason);
    this.name = "FallbackStopped";
    this.reason = reason;
  }
}

export interface ListedModel {
  name?: string;
  supportedActions?: readonly string[];
  supportedGenerationMethods?: readonly string[];
}

export interface ModelCatalog {
  listGenerateContentModels(): Promise<readonly string[]>;
}

export interface ModelInvoker {
  generate(model: string, input: AiGeneratorInput): Promise<string>;
}

export interface FallbackClock {
  now(): number;
  sleep(ms: number): Promise<void>;
}

export interface FallbackBudgets {
  baseBackoffMs: number;
  maxBackoffMs: number;
  jitterRatio: number;
  maxTotalLatencyMs: number;
  maxGenerationCalls: number;
}

export interface FallbackOptions {
  catalog: ModelCatalog;
  caller: ModelInvoker;
  breaker?: ModelCircuitBreaker;
  clock?: FallbackClock;
  random?: () => number;
  budgets?: Partial<FallbackBudgets>;
  chain?: readonly string[];
}

const DEFAULT_BUDGETS: FallbackBudgets = {
  baseBackoffMs: FALLBACK_BASE_BACKOFF_MS,
  maxBackoffMs: FALLBACK_MAX_BACKOFF_MS,
  jitterRatio: FALLBACK_JITTER_RATIO,
  maxTotalLatencyMs: FALLBACK_MAX_LATENCY_MS,
  maxGenerationCalls: FALLBACK_MAX_CALLS,
};

const liveClock: FallbackClock = {
  now: () => Date.now(),
  sleep: (ms) => new Promise((resolve) => setTimeout(resolve, ms)),
};

/**
 * Skips a model after repeated availability failures, and pauses the whole
 * chain after an authentication or permission failure.
 */
export class ModelCircuitBreaker {
  private readonly health = new Map<string, { consecutive: number; openUntil: number }>();
  private authOpenUntil = 0;

  constructor(
    private readonly threshold = CIRCUIT_FAILURE_THRESHOLD,
    private readonly openMs = CIRCUIT_OPEN_MS,
  ) {}

  isAuthBlocked(now: number): boolean {
    return now < this.authOpenUntil;
  }

  tripAuth(now: number): void {
    this.authOpenUntil = now + this.openMs;
  }

  isOpen(model: string, now: number): boolean {
    const state = this.health.get(model);
    if (!state || state.openUntil === 0) return false;
    if (now >= state.openUntil) {
      state.openUntil = 0;
      state.consecutive = 0;
      return false;
    }
    return true;
  }

  recordFallback(model: string, now: number): void {
    const state = this.health.get(model) ?? { consecutive: 0, openUntil: 0 };
    state.consecutive += 1;
    if (state.consecutive >= this.threshold) {
      state.openUntil = now + this.openMs;
      state.consecutive = 0;
    }
    this.health.set(model, state);
  }

  recordSuccess(model: string): void {
    this.health.set(model, { consecutive: 0, openUntil: 0 });
  }
}

export function normalizeModelId(name: string): string {
  const trimmed = name.trim();
  const slash = trimmed.lastIndexOf("/");
  return slash >= 0 ? trimmed.slice(slash + 1) : trimmed;
}

export function supportsGenerateContent(model: ListedModel): boolean {
  const actions = [
    ...(model.supportedActions ?? []),
    ...(model.supportedGenerationMethods ?? []),
  ].map((item) => item.toLowerCase());
  return actions.includes("generatecontent");
}

/** Keeps the team order and drops anything the key cannot call. */
export function selectCandidates(
  chain: readonly string[],
  available: readonly string[],
): string[] {
  const allowed = new Set(available.map((id) => normalizeModelId(id)));
  const chosen: string[] = [];
  for (const model of chain) {
    const id = normalizeModelId(model);
    if (!allowed.has(id) || chosen.includes(id)) continue;
    chosen.push(id);
  }
  return chosen;
}

export function backoffDelayMs(
  fallbackIndex: number,
  random: () => number,
  budgets: Pick<FallbackBudgets, "baseBackoffMs" | "maxBackoffMs" | "jitterRatio">,
): number {
  const exponential = Math.min(
    budgets.maxBackoffMs,
    budgets.baseBackoffMs * 2 ** Math.max(0, fallbackIndex),
  );
  const roll = Math.min(1, Math.max(0, random()));
  const ratio = Math.min(1, Math.max(0, budgets.jitterRatio));
  const low = exponential * (1 - ratio);
  return Math.round(low + (exponential - low) * roll);
}

export type FailureClass = "fallback" | "stop";

export function classifyProviderFailure(error: unknown): {
  class: FailureClass;
  reason: StopReason;
} {
  const status = readProviderStatus(error);
  const message = readProviderMessage(error);
  if (status === 402 || /prepayment credits|billing.*depleted/i.test(message)) return { class: "stop", reason: "billing" };
  if (status === 401 || isAuthMessage(message)) {
    return { class: "stop", reason: "auth" };
  }
  if (status === 403 || isPermissionMessage(message)) {
    return { class: "stop", reason: "permission" };
  }
  if (isUnsafeMessage(message)) {
    return { class: "stop", reason: "unsafe" };
  }
  if (status === 404 || isModelUnavailable(message)) {
    return { class: "fallback", reason: "exhausted" };
  }
  if (status === 429 || (status !== undefined && status >= 500 && status <= 599)) {
    return { class: "fallback", reason: "exhausted" };
  }
  if (isTimeout(error, message)) {
    return { class: "fallback", reason: "exhausted" };
  }
  if (status === 400) {
    return { class: "stop", reason: "bad_content" };
  }
  return { class: "stop", reason: "bad_content" };
}

export function createFallbackGenerator(options: FallbackOptions): AiGenerator {
  const breaker = options.breaker ?? new ModelCircuitBreaker();
  const clock = options.clock ?? liveClock;
  const random = options.random ?? Math.random;
  const budgets = { ...DEFAULT_BUDGETS, ...options.budgets };
  const chain = options.chain ?? APPROVED_MODELS;

  return {
    async generate(input: AiGeneratorInput): Promise<AiGeneratorResult> {
      const started = clock.now();
      if (breaker.isAuthBlocked(started)) {
        throw new FallbackStopped("circuit");
      }

      let available: readonly string[];
      try {
        available = await options.catalog.listGenerateContentModels();
      } catch (error) {
        const classified = classifyProviderFailure(error);
        if (classified.reason === "auth" || classified.reason === "permission") {
          breaker.tripAuth(clock.now());
        }
        throw new FallbackStopped(
          classified.reason === "auth" || classified.reason === "permission"
            ? classified.reason
            : "catalog",
        );
      }

      const usable = selectCandidates(chain, available);
      const now = clock.now();
      const candidates = usable.filter((model) => !breaker.isOpen(model, now));
      if (candidates.length === 0) {
        throw new FallbackStopped(usable.length > 0 ? "circuit" : "exhausted");
      }

      let calls = 0;
      let fallbackIndex = 0;
      const advance = async (model: string, index: number): Promise<boolean> => {
        breaker.recordFallback(model, clock.now());
        if (index >= candidates.length - 1) return false;
        const delay = backoffDelayMs(fallbackIndex, random, budgets);
        fallbackIndex += 1;
        if (clock.now() - started + delay > budgets.maxTotalLatencyMs) return false;
        await clock.sleep(delay);
        return true;
      };
      for (let index = 0; index < candidates.length; index += 1) {
        const model = candidates[index];
        if (calls >= budgets.maxGenerationCalls) break;
        if (clock.now() - started >= budgets.maxTotalLatencyMs) break;
        calls += 1;
        let output: string;
        try {
          output = await options.caller.generate(model, input);
        } catch (error) {
          if (error instanceof LessonPlanRejected || error instanceof ActivityStoryRejected || error instanceof ParentGuidanceRejected) {
            throw error;
          }
          const classified = classifyProviderFailure(error);
          if (classified.class === "stop") {
            if (classified.reason === "auth" || classified.reason === "permission") {
              breaker.tripAuth(clock.now());
            }
            throw new FallbackStopped(classified.reason);
          }
          if (await advance(model, index)) continue;
          break;
        }

        if (input.feature === "teacherCopilot") {
          const review = reviewTeacherLessonOutput(output, input.ageBand);
          if (review.action === "stop") throw new LessonPlanRejected(review.reason);
          if (review.action === "retry") {
            if (await advance(model, index)) continue;
            break;
          }
          output = review.canonical;
        } else if (
          input.feature === "activityGeneration" ||
          input.feature === "storyGeneration"
        ) {
          const review = reviewActivityOrStory(input.feature, output, input.ageBand, input.prompt);
          if (review.action === "stop") throw new ActivityStoryRejected(review.reason);
          if (review.action === "retry") {
            if (await advance(model, index)) continue;
            break;
          }
          output = review.canonical;
        } else if (input.feature === "parentCoaching") {
          const review = reviewParentGuidance(output, input.ageBand);
          if (review.action === "stop") throw new ParentGuidanceRejected(review.reason);
          if (review.action === "retry") {
            if (await advance(model, index)) continue;
            break;
          }
          output = review.canonical;
        }
        breaker.recordSuccess(model);
        return { modelUsed: model, output };
      }
      throw new FallbackStopped("exhausted");
    },
  };
}

export async function catalogModelsFromList(listed: unknown): Promise<string[]> {
  const models = await collectListedModels(listed);
  return modelsForGenerateContent(models);
}

export async function collectListedModels(listed: unknown): Promise<ListedModel[]> {
  if (Array.isArray(listed)) return listed as ListedModel[];
  if (listed && typeof listed === "object" && Symbol.asyncIterator in listed) {
    const collected: ListedModel[] = [];
    for await (const item of listed as AsyncIterable<ListedModel>) {
      collected.push(item);
    }
    return collected;
  }
  return [];
}

export function modelsForGenerateContent(models: readonly ListedModel[]): string[] {
  const ids: string[] = [];
  for (const model of models) {
    if (!model.name || !supportsGenerateContent(model)) continue;
    const id = normalizeModelId(model.name);
    if (id.length === 0 || ids.includes(id)) continue;
    ids.push(id);
  }
  return ids;
}

function readProviderStatus(error: unknown): number | undefined {
  if (typeof error !== "object" || error === null) return undefined;
  const record = error as Record<string, unknown>;
  if (typeof record.status === "number") return record.status;
  if (typeof record.statusCode === "number") return record.statusCode;
  const nested = record.error;
  if (typeof nested === "object" && nested !== null) {
    const inner = nested as Record<string, unknown>;
    if (typeof inner.status === "number") return inner.status;
    if (typeof inner.code === "number") return inner.code;
  }
  return undefined;
}

function readProviderMessage(error: unknown): string {
  if (error instanceof Error) return error.message;
  if (typeof error === "object" && error !== null) {
    const message = (error as { message?: unknown }).message;
    if (typeof message === "string") return message;
  }
  return "";
}

function isAuthMessage(message: string): boolean {
  return /unauthenticated|invalid api key|api key not valid|permission denied: api/i.test(message);
}

function isPermissionMessage(message: string): boolean {
  return /permission denied|forbidden/i.test(message);
}

function isUnsafeMessage(message: string): boolean {
  return /safety|blocked by|unsafe|content policy|prohibited content|blockreason/i.test(message);
}

function isModelUnavailable(message: string): boolean {
  return /model.{0,40}(not found|unavailable|not supported|unsupported)|not found.{0,40}model|does not support generatecontent/i.test(
    message,
  );
}

function isTimeout(error: unknown, message: string): boolean {
  if (typeof error === "object" && error !== null) {
    const code = (error as { code?: unknown }).code;
    if (code === "ETIMEDOUT" || code === "DEADLINE_EXCEEDED" || code === "TIMEOUT") return true;
    const name = (error as { name?: unknown }).name;
    if (name === "TimeoutError" || name === "AbortError") return true;
  }
  return /timeout|timed out|deadline exceeded/i.test(message);
}
