import { describe, it, expect } from 'vitest';
import { createClock, tick, update, merge, compareClock, clockToString } from '../core/models/lamportClock';
import { createMemberID, memberIDFromHex } from '../core/models/types';

describe('LamportClock', () => {
  it('createClock starts at 0', () => {
    const nodeID = createMemberID();
    const clock = createClock(nodeID);
    expect(clock.counter).toBe(0);
    expect(clock.nodeID).toBe(nodeID);
  });

  it('tick increments counter', () => {
    const nodeID = createMemberID();
    const clock = createClock(nodeID);
    const [newClock] = tick(clock);
    expect(newClock.counter).toBe(1);
    expect(newClock.nodeID).toBe(nodeID);
    // Original unchanged (immutable)
    expect(clock.counter).toBe(0);
  });

  it('update takes max + 1', () => {
    const nodeA = createMemberID();
    const nodeB = createMemberID();
    const local = { counter: 3, nodeID: nodeA };
    const remote = { counter: 5, nodeID: nodeB };
    const result = update(local, remote);
    expect(result.counter).toBe(6); // max(3,5) + 1
    expect(result.nodeID).toBe(nodeA);
  });

  it('merge takes max without incrementing', () => {
    const nodeA = createMemberID();
    const nodeB = createMemberID();
    const local = { counter: 3, nodeID: nodeA };
    const remote = { counter: 5, nodeID: nodeB };
    const result = merge(local, remote);
    expect(result.counter).toBe(5); // max(3,5)
    expect(result.nodeID).toBe(nodeA);
  });

  it('compareClock orders by counter first', () => {
    const nodeA = createMemberID();
    const a = { counter: 1, nodeID: nodeA };
    const b = { counter: 2, nodeID: nodeA };
    expect(compareClock(a, b)).toBe(-1);
    expect(compareClock(b, a)).toBe(1);
  });

  it('compareClock tie-breaks by nodeID', () => {
    // Use deterministic hex to control ordering
    const nodeA = memberIDFromHex('0000000000000001');
    const nodeB = memberIDFromHex('0000000000000002');
    const a = { counter: 5, nodeID: nodeA };
    const b = { counter: 5, nodeID: nodeB };
    expect(compareClock(a, b)).toBe(-1);
    expect(compareClock(b, a)).toBe(1);
  });

  it('compareClock returns 0 for equal clocks', () => {
    const nodeA = createMemberID();
    const a = { counter: 5, nodeID: nodeA };
    const b = { counter: 5, nodeID: nodeA };
    expect(compareClock(a, b)).toBe(0);
  });

  it('clockToString formats as counter@shortHex', () => {
    const nodeID = memberIDFromHex('abcd1234deadbeef');
    const clock = { counter: 42, nodeID };
    expect(clockToString(clock)).toBe('42@abcd');
  });
});
