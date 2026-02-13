// Branded types for type safety

declare const MemberIDBrand: unique symbol;
export type MemberID = string & { readonly [MemberIDBrand]: never };

declare const FireIDBrand: unique symbol;
export type FireID = string & { readonly [FireIDBrand]: never };

/** Create a new MemberID from 8 random bytes (16 hex chars) */
export function createMemberID(): MemberID {
  const bytes = new Uint8Array(8);
  crypto.getRandomValues(bytes);
  const hex = Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
  return hex as MemberID;
}

/** Create a MemberID from an existing hex string */
export function memberIDFromHex(hex: string): MemberID {
  if (hex.length !== 16) {
    throw new Error('MemberID must be exactly 16 hex chars (8 bytes)');
  }
  return hex as MemberID;
}

/** Full hex string representation */
export function hex(id: MemberID): string {
  return id;
}

/** Short display form (first 4 chars) */
export function shortHex(id: MemberID): string {
  return id.slice(0, 4);
}

/** Lexicographic comparison for deterministic tie-breaking */
export function compareMemberID(a: MemberID, b: MemberID): -1 | 0 | 1 {
  if (a < b) return -1;
  if (a > b) return 1;
  return 0;
}

/** Create a new FireID using crypto.randomUUID() */
export function createFireID(): FireID {
  return crypto.randomUUID() as FireID;
}

/** Create a FireID from an existing UUID string */
export function fireIDFromString(uuid: string): FireID {
  return uuid as FireID;
}
