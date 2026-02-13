import { describe, it, expect, beforeEach } from 'vitest';
import { reduce } from '../core/stateReducer';
import { type Event, createEvent, createFireConfig, type EventPayload } from '../core/models/event';
import { createFireID, createMemberID, type MemberID, type FireID } from '../core/models/types';
import { createClock, tick, update as updateClock, type LamportClock } from '../core/models/lamportClock';
import { makeMember } from '../core/models/member';
import type { LogbookItem } from '../core/features/logbook';
import type { Poll } from '../core/features/polls';
import { TRANSPARENT } from '../core/features/anonymous';
import { EventStore } from '../core/eventStore';

describe('StateReducer', () => {
  let fireID: FireID;
  let memberA: MemberID;
  let memberB: MemberID;
  let clockA: LamportClock;
  let clockB: LamportClock;

  beforeEach(() => {
    fireID = createFireID();
    memberA = createMemberID();
    memberB = createMemberID();
    clockA = createClock(memberA);
    clockB = createClock(memberB);
  });

  function makeEventA(payload: EventPayload): Event {
    const [ticked] = tick(clockA);
    clockA = ticked;
    return createEvent(fireID, ticked, memberA, payload);
  }

  function makeEventB(payload: EventPayload): Event {
    const [ticked] = tick(clockB);
    clockB = ticked;
    return createEvent(fireID, ticked, memberB, payload);
  }

  function makeLogbookItem(text: string, opts: Partial<LogbookItem> = {}): LogbookItem {
    return {
      id: opts.id ?? crypto.randomUUID(),
      text,
      isChecked: false,
      createdBy: opts.createdBy ?? memberA,
      createdAt: opts.createdAt ?? new Date(),
      checkedBy: null,
      checkedAt: null,
      isAnonymous: opts.isAnonymous ?? false,
    };
  }

  function makePoll(
    question: string,
    options: string[],
    opts: Partial<Poll> = {}
  ): Poll {
    const safeOptions = options.slice(0, 5);
    const paddedOptions =
      safeOptions.length < 2
        ? [...safeOptions, ...Array(2 - safeOptions.length).fill('Option')]
        : safeOptions;

    return {
      id: opts.id ?? crypto.randomUUID(),
      question,
      options: paddedOptions,
      createdBy: opts.createdBy ?? memberA,
      createdAt: opts.createdAt ?? new Date(),
      isClosed: false,
      closedAt: null,
      isAnonymous: opts.isAnonymous ?? false,
      hasAnonymousVoting: opts.hasAnonymousVoting ?? false,
      votes: opts.votes ?? new Map(),
    };
  }

  // MARK: - Basic Lifecycle

  it('testFireStartedSetsConfig', () => {
    const config = createFireConfig('Test Fire', { ttlSeconds: 3600 });
    const event = makeEventA({ type: 'fireStarted', config });

    const state = reduce([event], fireID);

    expect(state.config.name).toBe('Test Fire');
    expect(state.config.ttlSeconds).toBe(3600);
    expect(state.totalTTLSeconds).toBe(3600);
  });

  it('testFireExtendedAddsTTL', () => {
    const config = createFireConfig('Test', { ttlSeconds: 3600 });
    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'fireExtended', additionalSeconds: 1800 });

    const state = reduce([e1, e2], fireID);

    expect(state.totalTTLSeconds).toBe(5400); // 3600 + 1800
  });

  // MARK: - Membership

  it('testMemberJoined', () => {
    const config = createFireConfig('Test');
    const member = makeMember(memberA, 'Alice');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'memberJoined', member });

    const state = reduce([e1, e2], fireID);

    expect(state.members.size).toBe(1);
    expect(state.members.get(memberA)?.displayName).toBe('Alice');
  });

  it('testMemberLeft', () => {
    const config = createFireConfig('Test');
    const member = makeMember(memberA, 'Alice');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'memberJoined', member });
    const e3 = makeEventA({ type: 'memberLeft', memberID: memberA });

    const state = reduce([e1, e2, e3], fireID);

    expect(state.members.size).toBe(0);
  });

  // MARK: - Logbook

  it('testLogbookItemAdded', () => {
    const config = createFireConfig('Test');
    const item = makeLogbookItem('Task 1');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'logbookItemAdded', item });

    const state = reduce([e1, e2], fireID);

    expect(state.logbook.items.length).toBe(1);
    expect(state.logbook.items[0].text).toBe('Task 1');
  });

  it('testLogbookItemToggled', () => {
    const config = createFireConfig('Test');
    const item = makeLogbookItem('Task 1');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'logbookItemAdded', item });
    // Sync clockB with clockA so e3 sorts after e2
    clockB = updateClock(clockB, clockA);
    const e3 = makeEventB({ type: 'logbookItemToggled', itemID: item.id, checked: true });

    const state = reduce([e1, e2, e3], fireID);

    expect(state.logbook.items[0].isChecked).toBe(true);
    expect(state.logbook.items[0].checkedBy).toBe(memberB);
  });

  it('testLogbookItemRemoved', () => {
    const config = createFireConfig('Test');
    const item = makeLogbookItem('Task 1');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'logbookItemAdded', item });
    const e3 = makeEventA({ type: 'logbookItemRemoved', itemID: item.id });

    const state = reduce([e1, e2, e3], fireID);

    expect(state.logbook.items.length).toBe(0);
    expect(state.logbookTombstones.has(item.id)).toBe(true);
  });

  it('testLogbookTombstonePreventReadd', () => {
    const config = createFireConfig('Test');
    const item = makeLogbookItem('Task 1');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'logbookItemAdded', item });
    const e3 = makeEventA({ type: 'logbookItemRemoved', itemID: item.id });
    const e4 = makeEventB({ type: 'logbookItemAdded', item }); // Duplicate with same id

    const state = reduce([e1, e2, e3, e4], fireID);

    expect(state.logbook.items.length).toBe(0); // Still 0 due to tombstone
  });

  // MARK: - Show of Hands

  it('testPollCreated', () => {
    const config = createFireConfig('Test');
    const poll = makePoll('Which?', ['A', 'B']);

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'pollCreated', poll });

    const state = reduce([e1, e2], fireID);

    expect(state.showOfHands.polls.length).toBe(1);
    expect(state.showOfHands.polls[0].question).toBe('Which?');
  });

  it('testVoteSubmitted', () => {
    const config = createFireConfig('Test');
    const poll = makePoll('Which?', ['A', 'B']);

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'pollCreated', poll });
    const e3 = makeEventA({
      type: 'voteSubmitted',
      pollID: poll.id,
      voterID: memberA,
      option: 0,
    });
    // Sync clockB with clockA so e4 sorts after e3
    clockB = updateClock(clockB, clockA);
    const e4 = makeEventB({
      type: 'voteSubmitted',
      pollID: poll.id,
      voterID: memberB,
      option: 1,
    });

    const state = reduce([e1, e2, e3, e4], fireID);

    const resultPoll = state.showOfHands.pollsByID.get(poll.id)!;
    expect(resultPoll.votes.size).toBe(2);

    // Check vote counts
    const counts = new Array(resultPoll.options.length).fill(0);
    for (const [, optIdx] of resultPoll.votes) {
      counts[optIdx] += 1;
    }
    expect(counts).toEqual([1, 1]);
  });

  it('testVoteIdempotent', () => {
    const config = createFireConfig('Test');
    const poll = makePoll('Which?', ['A', 'B']);

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'pollCreated', poll });
    const e3 = makeEventA({
      type: 'voteSubmitted',
      pollID: poll.id,
      voterID: memberA,
      option: 0,
    });
    const e4 = makeEventA({
      type: 'voteSubmitted',
      pollID: poll.id,
      voterID: memberA,
      option: 1,
    }); // Change vote

    const state = reduce([e1, e2, e3, e4], fireID);

    const resultPoll = state.showOfHands.pollsByID.get(poll.id)!;
    expect(resultPoll.votes.size).toBe(1);
    expect(resultPoll.votes.get(memberA)).toBe(1); // Changed to option 1
  });

  it('testPollClosed', () => {
    const config = createFireConfig('Test');
    const poll = makePoll('Which?', ['A', 'B']);

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'pollCreated', poll });
    const e3 = makeEventA({ type: 'pollClosed', pollID: poll.id });

    const state = reduce([e1, e2, e3], fireID);

    expect(state.showOfHands.pollsByID.get(poll.id)?.isClosed).toBe(true);
  });

  it('testVoteAfterClosedIgnored', () => {
    const config = createFireConfig('Test');
    const poll = makePoll('Which?', ['A', 'B']);

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'pollCreated', poll });
    const e3 = makeEventA({ type: 'pollClosed', pollID: poll.id });
    // Sync clockB with clockA so e4 sorts after e3 (close)
    clockB = updateClock(clockB, clockA);
    const e4 = makeEventB({
      type: 'voteSubmitted',
      pollID: poll.id,
      voterID: memberB,
      option: 0,
    });

    const state = reduce([e1, e2, e3, e4], fireID);

    expect(state.showOfHands.pollsByID.get(poll.id)?.votes.size).toBe(0);
  });

  // MARK: - Embers (Timer)

  it('testTimerStarted', () => {
    const config = createFireConfig('Test');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({
      type: 'timerStarted',
      durationSeconds: 300,
      starterID: memberA,
    });

    const state = reduce([e1, e2], fireID);

    expect(state.embers.timerState.kind).toBe('running');
    expect(state.embers.timerState.kind === 'running' && state.embers.timerState.config.durationSeconds).toBe(300);
    expect(state.embers.timerState.kind === 'running' && state.embers.timerState.config.starterID).toBe(memberA);
  });

  it('testTimerPaused', () => {
    const config = createFireConfig('Test');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({
      type: 'timerStarted',
      durationSeconds: 300,
      starterID: memberA,
    });
    const e3 = makeEventA({ type: 'timerPaused', elapsedSeconds: 60 });

    const state = reduce([e1, e2, e3], fireID);

    expect(state.embers.timerState.kind).toBe('paused');
    expect(state.embers.accumulatedElapsedSeconds).toBe(60);
  });

  it('testTimerResumed', () => {
    const config = createFireConfig('Test');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({
      type: 'timerStarted',
      durationSeconds: 300,
      starterID: memberA,
    });
    const e3 = makeEventA({ type: 'timerPaused', elapsedSeconds: 60 });
    const e4 = makeEventA({ type: 'timerResumed', elapsedSeconds: 60 });

    const state = reduce([e1, e2, e3, e4], fireID);

    expect(state.embers.timerState.kind).toBe('running');
  });

  it('testTimerReset', () => {
    const config = createFireConfig('Test');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({
      type: 'timerStarted',
      durationSeconds: 300,
      starterID: memberA,
    });
    const e3 = makeEventA({ type: 'timerReset' });

    const state = reduce([e1, e2, e3], fireID);

    expect(state.embers.timerState.kind).toBe('idle');
  });

  // MARK: - Determinism

  it('testSameEventsProduceSameState', () => {
    const config = createFireConfig('Test', { ttlSeconds: 3600 });
    const member = makeMember(memberA, 'Alice');
    const item = makeLogbookItem('Task');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'memberJoined', member });
    const e3 = makeEventA({ type: 'logbookItemAdded', item });

    const events = [e1, e2, e3];

    const state1 = reduce(events, fireID);
    const state2 = reduce(events, fireID);
    const state3 = reduce(events, fireID);

    expect(state1.config.name).toBe(state2.config.name);
    expect(state2.config.name).toBe(state3.config.name);
    expect(state1.members.size).toBe(state2.members.size);
    expect(state1.logbook.items.length).toBe(state3.logbook.items.length);
  });

  it('testDifferentOrderSameResult', () => {
    const config = createFireConfig('Test');
    const item1 = makeLogbookItem('Task 1', { createdBy: memberA });
    const item2 = makeLogbookItem('Task 2', { createdBy: memberB });

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'logbookItemAdded', item: item1 });
    const e3 = makeEventB({ type: 'logbookItemAdded', item: item2 });

    // Order 1
    const state1 = reduce([e1, e2, e3], fireID);

    // Order 2 (different arrival order)
    const state2 = reduce([e1, e3, e2], fireID);

    // Both should have 2 items
    expect(state1.logbook.items.length).toBe(2);
    expect(state2.logbook.items.length).toBe(2);

    // Items should be in same order (sorted by Lamport clock in reducer)
    expect(state1.logbook.items.map((i) => i.id)).toEqual(
      state2.logbook.items.map((i) => i.id)
    );
  });

  // MARK: - UUID Deduplication

  it('testDuplicateEventsIgnored', () => {
    const config = createFireConfig('Test');
    const item = makeLogbookItem('Task');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'logbookItemAdded', item });

    // Same event ID
    const e3 = createEvent(fireID, e2.timestamp, memberA, { type: 'logbookItemAdded', item }, { id: e2.id });

    const state = reduce([e1, e2, e3], fireID);

    // Should only have 1 item despite duplicate event
    expect(state.logbook.items.length).toBe(1);
  });

  // MARK: - NEW: Bug fix tests

  it('testTimerCompleted (Bug 2)', () => {
    const config = createFireConfig('Test');

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({
      type: 'timerStarted',
      durationSeconds: 300,
      starterID: memberA,
    });
    const e3 = makeEventA({ type: 'timerCompleted' });

    const state = reduce([e1, e2, e3], fireID);

    expect(state.embers.timerState.kind).toBe('completed');
    expect(state.embers.accumulatedElapsedSeconds).toBe(300);
    expect(state.embers.lastResumeTime).toBeNull();
  });

  it('testTimerCompleted only from running state', () => {
    const config = createFireConfig('Test');

    const e1 = makeEventA({ type: 'fireStarted', config });
    // timerCompleted without starting - should be ignored
    const e2 = makeEventA({ type: 'timerCompleted' });

    const state = reduce([e1, e2], fireID);

    expect(state.embers.timerState.kind).toBe('idle');
  });

  it('testAnonymousLogbookRejectedInTransparentMode (Bug 7)', () => {
    const config = createFireConfig('Test', { anonymousSettings: TRANSPARENT });
    const anonItem = makeLogbookItem('Anon Task', {
      isAnonymous: true,
      createdBy: null as unknown as MemberID,
    });

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'logbookItemAdded', item: anonItem });

    const state = reduce([e1, e2], fireID);

    // Anonymous item should be rejected in transparent mode
    expect(state.logbook.items.length).toBe(0);
  });

  it('testAnonymousPollRejectedInTransparentMode (Bug 7)', () => {
    const config = createFireConfig('Test', { anonymousSettings: TRANSPARENT });
    const anonPoll = makePoll('Secret question?', ['A', 'B'], {
      isAnonymous: true,
      createdBy: null as unknown as MemberID,
    });

    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({ type: 'pollCreated', poll: anonPoll });

    const state = reduce([e1, e2], fireID);

    // Anonymous poll should be rejected in transparent mode
    expect(state.showOfHands.polls.length).toBe(0);
  });

  it('testLifecycleEventsProtectedDuringTrim (Bug 1)', () => {
    const store = new EventStore(5);

    // Add lifecycle events
    const config = createFireConfig('Test');
    const e1 = makeEventA({ type: 'fireStarted', config });
    const e2 = makeEventA({
      type: 'memberJoined',
      member: makeMember(memberA, 'Alice'),
    });
    store.append(e1);
    store.append(e2);

    // Fill with non-lifecycle events to trigger trimming
    for (let i = 0; i < 4; i++) {
      const ev = makeEventA({
        type: 'logbookItemAdded',
        item: makeLogbookItem(`Task ${i}`),
      });
      store.append(ev);
    }

    // Store should be at capacity, lifecycle events preserved
    expect(store.count).toBe(5);
    expect(store.contains(e1.id)).toBe(true);
    expect(store.contains(e2.id)).toBe(true);

    // Reduce should still produce valid state with config set
    const state = reduce(store.allEventsSorted(), fireID);
    expect(state.config.name).toBe('Test');
    expect(state.members.size).toBe(1);
  });
});
