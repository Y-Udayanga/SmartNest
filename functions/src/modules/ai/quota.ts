import { QUOTA_MAX_REQUESTS, QUOTA_WINDOW_MS } from "./constants";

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
