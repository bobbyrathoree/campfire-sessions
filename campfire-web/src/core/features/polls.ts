import type { MemberID } from '../models/types';

export interface Poll {
  readonly id: string;
  question: string;
  options: string[];
  readonly createdBy: MemberID | null;
  readonly createdAt: Date;
  isClosed: boolean;
  closedAt: Date | null;
  readonly isAnonymous: boolean;
  readonly hasAnonymousVoting: boolean;
  votes: Map<MemberID, number>;
}

export interface ShowOfHandsState {
  polls: Poll[];
  pollsByID: Map<string, Poll>;
}

/** Create empty show of hands state */
export function createShowOfHandsState(): ShowOfHandsState {
  return { polls: [], pollsByID: new Map() };
}

/** Create a new poll. Returns null if options are invalid. */
export function createPoll(
  question: string,
  options: string[],
  createdBy: MemberID,
  opts: { isAnonymous?: boolean; hasAnonymousVoting?: boolean } = {}
): Poll | null {
  const safeOptions = options.slice(0, 5);
  let paddedOptions: string[];
  if (safeOptions.length < 2) {
    paddedOptions = [
      ...safeOptions,
      ...Array(2 - safeOptions.length).fill('Option'),
    ];
  } else {
    paddedOptions = safeOptions;
  }

  const isAnonymous = opts.isAnonymous ?? false;
  const hasAnonymousVoting = opts.hasAnonymousVoting ?? false;

  return {
    id: crypto.randomUUID(),
    question,
    options: paddedOptions,
    createdBy: isAnonymous ? null : createdBy,
    createdAt: new Date(),
    isClosed: false,
    closedAt: null,
    isAnonymous,
    hasAnonymousVoting,
    votes: new Map(),
  };
}

/** Get vote count for each option */
export function pollVoteCounts(poll: Poll): number[] {
  const counts = new Array(poll.options.length).fill(0);
  for (const [, optionIndex] of poll.votes) {
    if (optionIndex >= 0 && optionIndex < counts.length) {
      counts[optionIndex] += 1;
    }
  }
  return counts;
}

/** Get total number of votes */
export function pollTotalVotes(poll: Poll): number {
  return poll.votes.size;
}

/** Check if a member has voted */
export function hasVoted(poll: Poll, memberID: MemberID): boolean {
  return poll.votes.has(memberID);
}

/** Get which option a member voted for */
export function getVote(poll: Poll, memberID: MemberID): number | undefined {
  return poll.votes.get(memberID);
}

/** Get the winning option(s) - may be multiple in case of tie */
export function winningOptions(poll: Poll): number[] {
  const counts = pollVoteCounts(poll);
  const maxCount = Math.max(...counts, 0);
  if (maxCount === 0) return [];
  return counts
    .map((count, index) => (count === maxCount ? index : -1))
    .filter((i) => i >= 0);
}
