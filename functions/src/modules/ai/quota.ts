import {
  MAX_OUTPUT_LENGTH,
  QUOTA_DAILY_CHAR_BUDGET,
  QUOTA_DAILY_MAX,
  QUOTA_MAX_REQUESTS,
  QUOTA_WINDOW_MS,
} from "./constants";

export interface AiQuotaDecision {
  allowed: boolean;
}

/** Per-user window. Implementations must key only on the verified Auth UID. */
export interface AiQuota {
  tryConsume(uid: string, nowMs: number): AiQuotaDecision;
}

export class MemoryAiQuota implements AiQuota {
  private readonly hits = new Map<string, number[]>();

  constructor(
    private readonly maxRequests = QUOTA_MAX_REQUESTS,
    private readonly windowMs = QUOTA_WINDOW_MS,
  ) {}

  tryConsume(uid: string, nowMs: number): AiQuotaDecision {
    const key = uid.trim();
    if (key.length === 0) return { allowed: false };
    const windowStart = nowMs - this.windowMs;
    const recent = (this.hits.get(key) ?? []).filter((stamp) => stamp > windowStart);
    if (recent.length >= this.maxRequests) {
      this.hits.set(key, recent);
      return { allowed: false };
    }
    recent.push(nowMs);
    this.hits.set(key, recent);
    return { allowed: true };
  }
}

export type UsageOutcome = "completed" | "cancelled" | "filtered" | "quota" | "store_failed";

/** Cost and size record. Prompt and output text are intentionally absent. */
export interface UsageEvent {
  requestId: string;
  ownerUid: string;
  nurseryId: string;
  sourceFeature: string;
  modelUsed: string;
  promptChars: number;
  outputChars: number;
  estimatedCostUnits: number;
  outcome: UsageOutcome;
  createdAtMs: number;
}

export interface UsageLedger {
  record(event: UsageEvent): void;
  forOwner(uid: string): readonly UsageEvent[];
}

export class MemoryUsageLedger implements UsageLedger {
  private readonly events: UsageEvent[] = [];

  record(event: UsageEvent): void {
    this.events.push({
      requestId: event.requestId,
      ownerUid: event.ownerUid,
      nurseryId: event.nurseryId,
      sourceFeature: event.sourceFeature,
      modelUsed: event.modelUsed,
      promptChars: event.promptChars,
      outputChars: event.outputChars,
      estimatedCostUnits: event.estimatedCostUnits,
      outcome: event.outcome,
      createdAtMs: event.createdAtMs,
    });
  }

  forOwner(uid: string): readonly UsageEvent[] {
    return this.events.filter((event) => event.ownerUid === uid);
  }
}

export function estimateCostUnits(model: string, promptChars: number, outputChars: number): number {
  const rate = model.includes("lite") ? 1 : model.startsWith("gemini-3.8") ? 4 : 2;
  return Math.max(1, Math.ceil((promptChars + outputChars) / 1000) * rate);
}

export interface AiBudgetDecision {
  allowed: boolean;
  reason?: "daily_quota" | "output_budget";
}

/** Daily request count and reserved character budget, keyed by Auth UID. */
export class MemoryAiBudget {
  private readonly rows = new Map<string, { day: string; count: number; chars: number }>();

  constructor(
    private readonly maxPerDay = QUOTA_DAILY_MAX,
    private readonly maxCharsPerDay = QUOTA_DAILY_CHAR_BUDGET,
  ) {}

  tryReserve(uid: string, nowMs: number, promptChars: number): AiBudgetDecision {
    const key = uid.trim();
    if (key.length === 0) return { allowed: false, reason: "daily_quota" };
    const row = this.row(key, nowMs);
    if (row.count >= this.maxPerDay) return { allowed: false, reason: "daily_quota" };
    const reservation = promptChars + MAX_OUTPUT_LENGTH;
    if (row.chars + reservation > this.maxCharsPerDay) return { allowed: false, reason: "output_budget" };
    row.count += 1;
    row.chars += reservation;
    return { allowed: true };
  }

  commit(uid: string, nowMs: number, promptChars: number, outputChars: number): void {
    const row = this.row(uid.trim(), nowMs);
    const reservation = promptChars + MAX_OUTPUT_LENGTH;
    row.chars = Math.max(0, row.chars - reservation + promptChars + outputChars);
  }

  private row(uid: string, nowMs: number): { day: string; count: number; chars: number } {
    const day = new Date(nowMs).toISOString().slice(0, 10);
    const current = this.rows.get(uid);
    if (current == null || current.day !== day) {
      const fresh = { day, count: 0, chars: 0 };
      this.rows.set(uid, fresh);
      return fresh;
    }
    return current;
  }
}

/** In-flight cancellation. Only the uid that registered the request can cancel it. */
export class MemoryCancellation {
  private readonly owners = new Map<string, string>();
  private readonly cancelled = new Set<string>();

  register(requestId: string, uid: string): void {
    if (!this.owners.has(requestId)) this.owners.set(requestId, uid);
  }

  cancel(requestId: string, uid: string): boolean {
    if (this.owners.get(requestId) !== uid) return false;
    this.cancelled.add(requestId);
    return true;
  }

  isCancelled(requestId: string): boolean {
    return this.cancelled.has(requestId);
  }
}
