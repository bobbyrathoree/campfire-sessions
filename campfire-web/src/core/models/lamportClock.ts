import { type MemberID, shortHex, compareMemberID } from './types';

export interface LamportClock {
  readonly counter: number;
  readonly nodeID: MemberID;
}

/** Create a new clock at counter 0 */
export function createClock(nodeID: MemberID): LamportClock {
  return { counter: 0, nodeID };
}

/** Increment clock before sending/creating an event. Returns [newClock, tickedClock]. */
export function tick(clock: LamportClock): [LamportClock, LamportClock] {
  const newClock: LamportClock = { counter: clock.counter + 1, nodeID: clock.nodeID };
  return [newClock, newClock];
}

/** Update clock on receiving a remote event: max(local, remote) + 1 */
export function update(local: LamportClock, remote: LamportClock): LamportClock {
  return { counter: Math.max(local.counter, remote.counter) + 1, nodeID: local.nodeID };
}

/** Merge with remote clock without incrementing */
export function merge(local: LamportClock, remote: LamportClock): LamportClock {
  return { counter: Math.max(local.counter, remote.counter), nodeID: local.nodeID };
}

/** Total ordering: counter first, then nodeID for deterministic tie-breaking */
export function compareClock(a: LamportClock, b: LamportClock): -1 | 0 | 1 {
  if (a.counter !== b.counter) {
    return a.counter < b.counter ? -1 : 1;
  }
  return compareMemberID(a.nodeID, b.nodeID);
}

/** String representation: "counter@shortHex" */
export function clockToString(clock: LamportClock): string {
  return `${clock.counter}@${shortHex(clock.nodeID)}`;
}
