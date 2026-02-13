import type { MemberID } from '../models/types';

export interface LogbookItem {
  readonly id: string;
  readonly text: string;
  isChecked: boolean;
  readonly createdBy: MemberID | null;
  readonly createdAt: Date;
  checkedBy: MemberID | null;
  checkedAt: Date | null;
  readonly isAnonymous: boolean;
}

export interface LogbookState {
  items: LogbookItem[];
  itemsByID: Map<string, LogbookItem>;
}

/** Create empty logbook state */
export function createLogbookState(): LogbookState {
  return { items: [], itemsByID: new Map() };
}

/** Create a new logbook item with identity visible */
export function createLogbookItem(text: string, memberID: MemberID): LogbookItem {
  return {
    id: crypto.randomUUID(),
    text,
    isChecked: false,
    createdBy: memberID,
    createdAt: new Date(),
    checkedBy: null,
    checkedAt: null,
    isAnonymous: false,
  };
}

/** Create a new anonymous logbook item */
export function createAnonymousLogbookItem(text: string): LogbookItem {
  return {
    id: crypto.randomUUID(),
    text,
    isChecked: false,
    createdBy: null,
    createdAt: new Date(),
    checkedBy: null,
    checkedAt: null,
    isAnonymous: true,
  };
}

/** Get items in display order (Lamport insertion order from reducer) */
export function displayItems(state: LogbookState): LogbookItem[] {
  return state.items;
}
