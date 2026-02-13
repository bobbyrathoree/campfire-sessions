import type { FireID } from './types';
import type { LamportClock } from './lamportClock';
import type { Member } from './member';
import type { MemberID } from './types';
import { type FireConfig, createFireConfig } from './event';
import { type LogbookState, createLogbookState } from '../features/logbook';
import { type EmbersState, createEmbersState } from '../features/embers';
import { type ShowOfHandsState, createShowOfHandsState } from '../features/polls';
import { type SparksState, createSparksState } from '../features/sparks';

export interface FireState {
  readonly fireID: FireID;
  config: FireConfig;
  members: Map<MemberID, Member>;
  totalTTLSeconds: number;

  logbook: LogbookState;
  embers: EmbersState;
  showOfHands: ShowOfHandsState;
  sparks: SparksState;

  logbookTombstones: Set<string>;
  pollTombstones: Set<string>;
  sparkTombstones: Set<string>;

  latestTimestamp: LamportClock | null;
  eventCount: number;
}

/** Create initial empty state for a Fire */
export function createInitialFireState(fireID: FireID): FireState {
  return {
    fireID,
    config: createFireConfig('', { ttlSeconds: 7200 }),
    members: new Map(),
    totalTTLSeconds: 7200,
    logbook: createLogbookState(),
    embers: createEmbersState(),
    showOfHands: createShowOfHandsState(),
    sparks: createSparksState(),
    logbookTombstones: new Set(),
    pollTombstones: new Set(),
    sparkTombstones: new Set(),
    latestTimestamp: null,
    eventCount: 0,
  };
}

/** Compute when Fire expires - RUNTIME ONLY */
export function fireExpiresAt(state: FireState): Date {
  return new Date(state.config.createdAt.getTime() + state.totalTTLSeconds * 1000);
}

/** Check if Fire is still active - RUNTIME ONLY */
export function isFireActive(state: FireState, now: Date = new Date()): boolean {
  return now < fireExpiresAt(state);
}

/** Remaining seconds until expiry - RUNTIME ONLY */
export function fireRemainingSeconds(state: FireState, now: Date = new Date()): number {
  return Math.max(0, Math.floor((fireExpiresAt(state).getTime() - now.getTime()) / 1000));
}

/** Progress through Fire lifetime (0.0 to 1.0) - RUNTIME ONLY */
export function fireLifetimeProgress(state: FireState, now: Date = new Date()): number {
  const total = state.totalTTLSeconds;
  if (total <= 0) return 1.0;
  const elapsed = (now.getTime() - state.config.createdAt.getTime()) / 1000;
  return Math.min(1.0, Math.max(0.0, elapsed / total));
}

/** List of members sorted by join time */
export function memberList(state: FireState): Member[] {
  return Array.from(state.members.values()).sort(
    (a, b) => a.joinedAt.getTime() - b.joinedAt.getTime()
  );
}
