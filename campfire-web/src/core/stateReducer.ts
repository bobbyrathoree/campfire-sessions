import { type Event, sortEventsDeterministically } from './models/event';
import type { FireID } from './models/types';
import { type FireState, createInitialFireState } from './models/fireState';
import { createEmbersState } from './features/embers';

/** Compute state from a list of events */
export function reduce(events: Event[], fireID: FireID): FireState {
  const sortedEvents = sortEventsDeterministically(events);
  let state = createInitialFireState(fireID);

  for (const event of sortedEvents) {
    state = apply(event, state);
  }

  return state;
}

/** Apply a single event to state. Returns new state. */
export function apply(event: Event, state: FireState): FireState {
  // Shallow clone the state for immutable-style updates
  const s: FireState = { ...state };
  s.latestTimestamp = event.timestamp;
  s.eventCount = state.eventCount + 1;

  const payload = event.payload;

  switch (payload.type) {
    // --- Lifecycle ---
    case 'fireStarted': {
      s.config = payload.config;
      s.totalTTLSeconds = payload.config.ttlSeconds;
      break;
    }

    case 'fireExtended': {
      s.totalTTLSeconds = state.totalTTLSeconds + payload.additionalSeconds;
      break;
    }

    // --- Membership ---
    case 'memberJoined': {
      const newMembers = new Map(state.members);
      newMembers.set(payload.member.id, payload.member);
      s.members = newMembers;
      break;
    }

    case 'memberLeft': {
      const newMembers = new Map(state.members);
      newMembers.delete(payload.memberID);
      s.members = newMembers;
      break;
    }

    case 'memberRenamed': {
      const existing = state.members.get(payload.memberID);
      if (existing) {
        const newMembers = new Map(state.members);
        newMembers.set(payload.memberID, {
          ...existing,
          displayName: payload.newName,
        });
        s.members = newMembers;
      }
      break;
    }

    // --- Logbook ---
    case 'logbookItemAdded': {
      const item = payload.item;
      // Check tombstone
      if (state.logbookTombstones.has(item.id)) break;
      // Check duplicate
      if (state.logbook.itemsByID.has(item.id)) break;
      // Enforce anonymous settings (Bug 7 fix)
      if (item.isAnonymous && !state.config.anonymousSettings.allowAnonymousLogbook) {
        break;
      }

      const newItems = [...state.logbook.items, item];
      const newItemsByID = new Map(state.logbook.itemsByID);
      newItemsByID.set(item.id, item);
      s.logbook = { items: newItems, itemsByID: newItemsByID };
      break;
    }

    case 'logbookItemToggled': {
      const existing = state.logbook.itemsByID.get(payload.itemID);
      if (!existing) break;

      const updated = {
        ...existing,
        isChecked: payload.checked,
        checkedBy: payload.checked ? event.author : null,
        checkedAt: payload.checked ? event.wallClock : null,
      };

      const newItemsByID = new Map(state.logbook.itemsByID);
      newItemsByID.set(payload.itemID, updated);

      const newItems = state.logbook.items.map((i) =>
        i.id === payload.itemID ? updated : i
      );

      s.logbook = { items: newItems, itemsByID: newItemsByID };
      break;
    }

    case 'logbookItemRemoved': {
      const newTombstones = new Set(state.logbookTombstones);
      newTombstones.add(payload.itemID);
      s.logbookTombstones = newTombstones;

      const newItemsByID = new Map(state.logbook.itemsByID);
      newItemsByID.delete(payload.itemID);

      const newItems = state.logbook.items.filter((i) => i.id !== payload.itemID);
      s.logbook = { items: newItems, itemsByID: newItemsByID };
      break;
    }

    // --- Embers (Timer) ---
    case 'timerStarted': {
      const config = {
        durationSeconds: payload.durationSeconds,
        starterID: payload.starterID,
        startedAtCounter: event.timestamp.counter,
      };
      s.embers = {
        timerState: { kind: 'running', config },
        accumulatedElapsedSeconds: 0,
        lastResumeTime: event.wallClock,
      };
      break;
    }

    case 'timerPaused': {
      if (state.embers.timerState.kind === 'running') {
        const config = state.embers.timerState.config;
        s.embers = {
          timerState: { kind: 'paused', config, elapsedAtPause: payload.elapsedSeconds },
          accumulatedElapsedSeconds: payload.elapsedSeconds,
          lastResumeTime: null,
        };
      }
      break;
    }

    case 'timerResumed': {
      if (state.embers.timerState.kind === 'paused') {
        const config = state.embers.timerState.config;
        s.embers = {
          timerState: { kind: 'running', config },
          accumulatedElapsedSeconds: payload.elapsedSeconds,
          lastResumeTime: event.wallClock,
        };
      }
      break;
    }

    case 'timerCompleted': {
      // Bug 2 fix: handle timer completion
      if (state.embers.timerState.kind === 'running') {
        const config = state.embers.timerState.config;
        s.embers = {
          timerState: { kind: 'completed', config },
          accumulatedElapsedSeconds: config.durationSeconds,
          lastResumeTime: null,
        };
      }
      break;
    }

    case 'timerReset': {
      s.embers = createEmbersState();
      break;
    }

    // --- Show of Hands ---
    case 'pollCreated': {
      const poll = payload.poll;
      // Check tombstone
      if (state.pollTombstones.has(poll.id)) break;
      // Check duplicate
      if (state.showOfHands.pollsByID.has(poll.id)) break;
      // Enforce anonymous settings (Bug 7 fix)
      if (poll.isAnonymous && !state.config.anonymousSettings.allowAnonymousPolls) {
        break;
      }

      const newPolls = [...state.showOfHands.polls, poll];
      const newPollsByID = new Map(state.showOfHands.pollsByID);
      newPollsByID.set(poll.id, poll);
      s.showOfHands = { polls: newPolls, pollsByID: newPollsByID };
      break;
    }

    case 'voteSubmitted': {
      const poll = state.showOfHands.pollsByID.get(payload.pollID);
      if (!poll) break;
      if (poll.isClosed) break;
      if (payload.option < 0 || payload.option >= poll.options.length) break;

      // Idempotent: keyed by memberID, overwrites previous vote
      const newVotes = new Map(poll.votes);
      newVotes.set(payload.voterID, payload.option);
      const updatedPoll = { ...poll, votes: newVotes };

      const newPollsByID = new Map(state.showOfHands.pollsByID);
      newPollsByID.set(payload.pollID, updatedPoll);

      const newPolls = state.showOfHands.polls.map((p) =>
        p.id === payload.pollID ? updatedPoll : p
      );

      s.showOfHands = { polls: newPolls, pollsByID: newPollsByID };
      break;
    }

    case 'pollClosed': {
      const poll = state.showOfHands.pollsByID.get(payload.pollID);
      if (!poll) break;

      const updatedPoll = { ...poll, isClosed: true, closedAt: event.wallClock };

      const newPollsByID = new Map(state.showOfHands.pollsByID);
      newPollsByID.set(payload.pollID, updatedPoll);

      const newPolls = state.showOfHands.polls.map((p) =>
        p.id === payload.pollID ? updatedPoll : p
      );

      s.showOfHands = { polls: newPolls, pollsByID: newPollsByID };
      break;
    }

    // --- Sparks ---
    case 'sparkAdded': {
      const spark = payload.spark;
      // Check tombstone
      if (state.sparkTombstones.has(spark.id)) break;
      // Check duplicate
      if (state.sparks.sparksByID.has(spark.id)) break;

      const newSparks = [...state.sparks.sparks, spark];
      const newSparksByID = new Map(state.sparks.sparksByID);
      newSparksByID.set(spark.id, spark);
      s.sparks = { sparks: newSparks, sparksByID: newSparksByID };
      break;
    }

    case 'sparkExpired': {
      const newTombstones = new Set(state.sparkTombstones);
      newTombstones.add(payload.sparkID);
      s.sparkTombstones = newTombstones;

      const newSparksByID = new Map(state.sparks.sparksByID);
      newSparksByID.delete(payload.sparkID);

      const newSparks = state.sparks.sparks.filter((sp) => sp.id !== payload.sparkID);
      s.sparks = { sparks: newSparks, sparksByID: newSparksByID };
      break;
    }
  }

  return s;
}
