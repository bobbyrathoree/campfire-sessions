export interface Spark {
  readonly id: string;
  readonly text: string;
  readonly createdAt: Date;
  readonly ttlSeconds: number;
}

export interface SparksState {
  sparks: Spark[];
  sparksByID: Map<string, Spark>;
}

export const MAX_LENGTH = 140;
export const DEFAULT_TTL = 120;

/** Create empty sparks state */
export function createSparksState(): SparksState {
  return { sparks: [], sparksByID: new Map() };
}

/** Create a new anonymous spark */
export function createSpark(text: string, ttlSeconds: number = DEFAULT_TTL): Spark {
  return {
    id: crypto.randomUUID(),
    text: text.slice(0, MAX_LENGTH),
    createdAt: new Date(),
    ttlSeconds,
  };
}

/** When this spark expires */
export function sparkExpiresAt(spark: Spark): Date {
  return new Date(spark.createdAt.getTime() + spark.ttlSeconds * 1000);
}

/** Check if spark is still active */
export function isSparkActive(spark: Spark, now: Date = new Date()): boolean {
  return now < sparkExpiresAt(spark);
}

/** Remaining seconds until expiry */
export function sparkRemainingSeconds(spark: Spark, now: Date = new Date()): number {
  return Math.max(0, Math.floor((sparkExpiresAt(spark).getTime() - now.getTime()) / 1000));
}

/** Progress through lifetime (0.0 = just created, 1.0 = expired) */
export function sparkLifetimeProgress(spark: Spark, now: Date = new Date()): number {
  const total = spark.ttlSeconds;
  if (total <= 0) return 1.0;
  const elapsed = (now.getTime() - spark.createdAt.getTime()) / 1000;
  return Math.min(1.0, Math.max(0.0, elapsed / total));
}
