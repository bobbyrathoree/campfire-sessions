import { type Event, sortEventsDeterministically } from './models/event';

function isLifecycleEvent(event: Event): boolean {
  switch (event.payload.type) {
    case 'fireStarted':
    case 'fireExtended':
    case 'memberJoined':
    case 'memberLeft':
    case 'memberRenamed':
      return true;
    default:
      return false;
  }
}

export class EventStore {
  private events: Map<string, Event> = new Map();
  private insertionOrder: string[] = [];
  private readonly maxCapacity: number;

  constructor(maxCapacity: number = 10_000) {
    this.maxCapacity = maxCapacity;
  }

  /** Append an event if not already present. Returns true if inserted. */
  append(event: Event): boolean {
    if (this.events.has(event.id)) {
      return false;
    }

    this.events.set(event.id, event);
    this.insertionOrder.push(event.id);

    // Trim oldest non-lifecycle events if over capacity
    while (this.insertionOrder.length > this.maxCapacity) {
      const idx = this.insertionOrder.findIndex((id) => {
        const ev = this.events.get(id);
        if (!ev) return true;
        return !isLifecycleEvent(ev);
      });

      if (idx >= 0) {
        const removedID = this.insertionOrder.splice(idx, 1)[0];
        this.events.delete(removedID);
      } else {
        // All events are lifecycle events - remove oldest as last resort
        const oldestID = this.insertionOrder.shift()!;
        this.events.delete(oldestID);
      }
    }

    return true;
  }

  /** Append multiple events, returning count of newly inserted */
  appendBatch(newEvents: Event[]): number {
    let insertedCount = 0;
    for (const event of newEvents) {
      if (this.append(event)) {
        insertedCount += 1;
      }
    }
    return insertedCount;
  }

  /** Check if event exists */
  contains(eventID: string): boolean {
    return this.events.has(eventID);
  }

  /** Get specific event by ID */
  getEvent(id: string): Event | undefined {
    return this.events.get(id);
  }

  /** Get all events sorted by Lamport timestamp (deterministic order) */
  allEventsSorted(): Event[] {
    return sortEventsDeterministically(Array.from(this.events.values()));
  }

  /** Get count of events */
  get count(): number {
    return this.events.size;
  }

  /** Check if empty */
  get isEmpty(): boolean {
    return this.events.size === 0;
  }

  /** Clear all events */
  clear(): void {
    this.events.clear();
    this.insertionOrder = [];
  }

  /** Export all events for sync */
  export(): Event[] {
    return this.allEventsSorted();
  }

  /** Import events from sync (deduplicates automatically) */
  importEvents(newEvents: Event[]): number {
    return this.appendBatch(newEvents);
  }
}
