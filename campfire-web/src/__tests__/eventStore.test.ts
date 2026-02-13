import { describe, it, expect, beforeEach } from 'vitest';
import { EventStore } from '../core/eventStore';
import { createEvent, createFireConfig } from '../core/models/event';
import { createFireID, createMemberID, type MemberID, type FireID } from '../core/models/types';
import { createClock, tick, type LamportClock } from '../core/models/lamportClock';
import { makeMember } from '../core/models/member';

describe('EventStore', () => {
  let fireID: FireID;
  let memberA: MemberID;
  let clockA: LamportClock;

  function makeEvent(payload: Parameters<typeof createEvent>[3]): {
    event: ReturnType<typeof createEvent>;
    clock: LamportClock;
  } {
    const [ticked] = tick(clockA);
    clockA = ticked;
    const event = createEvent(fireID, ticked, memberA, payload);
    return { event, clock: ticked };
  }

  beforeEach(() => {
    fireID = createFireID();
    memberA = createMemberID();
    clockA = createClock(memberA);
  });

  it('append stores and retrieves event', () => {
    const store = new EventStore();
    const { event } = makeEvent({ type: 'fireStarted', config: createFireConfig('Test') });

    const result = store.append(event);
    expect(result).toBe(true);
    expect(store.count).toBe(1);
    expect(store.contains(event.id)).toBe(true);
    expect(store.getEvent(event.id)).toEqual(event);
  });

  it('append deduplicates by event ID', () => {
    const store = new EventStore();
    const { event } = makeEvent({ type: 'fireStarted', config: createFireConfig('Test') });

    store.append(event);
    const result = store.append(event);
    expect(result).toBe(false);
    expect(store.count).toBe(1);
  });

  it('allEventsSorted returns events in Lamport order', () => {
    const store = new EventStore();
    const { event: e1 } = makeEvent({ type: 'fireStarted', config: createFireConfig('Test') });
    const { event: e2 } = makeEvent({ type: 'fireExtended', additionalSeconds: 100 });
    const { event: e3 } = makeEvent({
      type: 'memberJoined',
      member: makeMember(memberA, 'Alice'),
    });

    // Insert in reverse order
    store.append(e3);
    store.append(e1);
    store.append(e2);

    const sorted = store.allEventsSorted();
    expect(sorted.map((e) => e.id)).toEqual([e1.id, e2.id, e3.id]);
  });

  it('lifecycle events are protected during trim', () => {
    const store = new EventStore(5);

    // Add lifecycle events
    const { event: e1 } = makeEvent({ type: 'fireStarted', config: createFireConfig('Test') });
    const { event: e2 } = makeEvent({
      type: 'memberJoined',
      member: makeMember(memberA, 'Alice'),
    });

    store.append(e1);
    store.append(e2);

    // Add non-lifecycle events to fill capacity
    for (let i = 0; i < 5; i++) {
      const { event } = makeEvent({ type: 'fireExtended', additionalSeconds: i + 1 });
      // fireExtended IS lifecycle, so let's use logbook items
      void event;
    }

    // Actually use non-lifecycle events for a meaningful test
    const store2 = new EventStore(5);
    const { event: lifecycle1 } = makeEvent({
      type: 'fireStarted',
      config: createFireConfig('Test'),
    });
    const { event: lifecycle2 } = makeEvent({
      type: 'memberJoined',
      member: makeMember(memberA, 'Alice'),
    });

    store2.append(lifecycle1);
    store2.append(lifecycle2);

    // Add non-lifecycle events to fill and exceed capacity
    const nonLifecycleIDs: string[] = [];
    for (let i = 0; i < 4; i++) {
      const { event } = makeEvent({
        type: 'logbookItemAdded',
        item: {
          id: crypto.randomUUID(),
          text: `Task ${i}`,
          isChecked: false,
          createdBy: memberA,
          createdAt: new Date(),
          checkedBy: null,
          checkedAt: null,
          isAnonymous: false,
        },
      });
      store2.append(event);
      nonLifecycleIDs.push(event.id);
    }

    // Store should have trimmed to 5, keeping lifecycle events
    expect(store2.count).toBe(5);
    expect(store2.contains(lifecycle1.id)).toBe(true);
    expect(store2.contains(lifecycle2.id)).toBe(true);
  });

  it('capacity trimming works', () => {
    const store = new EventStore(3);

    for (let i = 0; i < 5; i++) {
      const { event } = makeEvent({
        type: 'logbookItemAdded',
        item: {
          id: crypto.randomUUID(),
          text: `Task ${i}`,
          isChecked: false,
          createdBy: memberA,
          createdAt: new Date(),
          checkedBy: null,
          checkedAt: null,
          isAnonymous: false,
        },
      });
      store.append(event);
    }

    expect(store.count).toBe(3);
  });

  it('clear removes all events', () => {
    const store = new EventStore();
    const { event } = makeEvent({ type: 'fireStarted', config: createFireConfig('Test') });
    store.append(event);

    store.clear();
    expect(store.count).toBe(0);
    expect(store.isEmpty).toBe(true);
  });

  it('export and import work', () => {
    const store1 = new EventStore();
    const { event: e1 } = makeEvent({ type: 'fireStarted', config: createFireConfig('Test') });
    const { event: e2 } = makeEvent({ type: 'fireExtended', additionalSeconds: 100 });
    store1.append(e1);
    store1.append(e2);

    const exported = store1.export();
    const store2 = new EventStore();
    const imported = store2.importEvents(exported);

    expect(imported).toBe(2);
    expect(store2.count).toBe(2);
  });
});
