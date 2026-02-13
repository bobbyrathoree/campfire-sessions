import type { MemberID, FireID } from './types';
import { type LamportClock, compareClock } from './lamportClock';
import type { Member } from './member';
import { type AnonymousSettings, STANDARD } from '../features/anonymous';
import type { LogbookItem } from '../features/logbook';
import type { Poll } from '../features/polls';
import type { Spark } from '../features/sparks';

export type EventPayload =
  | { type: 'fireStarted'; config: FireConfig }
  | { type: 'fireExtended'; additionalSeconds: number }
  | { type: 'memberJoined'; member: Member }
  | { type: 'memberLeft'; memberID: MemberID }
  | { type: 'memberRenamed'; memberID: MemberID; newName: string }
  | { type: 'logbookItemAdded'; item: LogbookItem }
  | { type: 'logbookItemToggled'; itemID: string; checked: boolean }
  | { type: 'logbookItemRemoved'; itemID: string }
  | { type: 'timerStarted'; durationSeconds: number; starterID: MemberID }
  | { type: 'timerPaused'; elapsedSeconds: number }
  | { type: 'timerResumed'; elapsedSeconds: number }
  | { type: 'timerReset' }
  | { type: 'timerCompleted' }
  | { type: 'pollCreated'; poll: Poll }
  | { type: 'voteSubmitted'; pollID: string; voterID: MemberID; option: number }
  | { type: 'pollClosed'; pollID: string }
  | { type: 'sparkAdded'; spark: Spark }
  | { type: 'sparkExpired'; sparkID: string };

export interface Event {
  readonly id: string;
  readonly fireID: FireID;
  readonly timestamp: LamportClock;
  readonly wallClock: Date;
  readonly author: MemberID;
  readonly payload: EventPayload;
}

export interface FireConfig {
  readonly name: string;
  readonly ttlSeconds: number;
  readonly createdAt: Date;
  readonly isProtected: boolean;
  readonly anonymousSettings: AnonymousSettings;
}

export function createFireConfig(
  name: string,
  opts: {
    ttlSeconds?: number;
    createdAt?: Date;
    isProtected?: boolean;
    anonymousSettings?: AnonymousSettings;
  } = {}
): FireConfig {
  return {
    name,
    ttlSeconds: opts.ttlSeconds ?? 7200,
    createdAt: opts.createdAt ?? new Date(),
    isProtected: opts.isProtected ?? false,
    anonymousSettings: opts.anonymousSettings ?? STANDARD,
  };
}

/** Create a new event */
export function createEvent(
  fireID: FireID,
  timestamp: LamportClock,
  author: MemberID,
  payload: EventPayload,
  opts: { id?: string; wallClock?: Date } = {}
): Event {
  return {
    id: opts.id ?? crypto.randomUUID(),
    fireID,
    timestamp,
    wallClock: opts.wallClock ?? new Date(),
    author,
    payload,
  };
}

/** Sort events deterministically by Lamport clock */
export function sortEventsDeterministically(events: Event[]): Event[] {
  return [...events].sort((a, b) => compareClock(a.timestamp, b.timestamp));
}
