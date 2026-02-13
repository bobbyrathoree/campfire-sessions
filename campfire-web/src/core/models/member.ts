import { type MemberID, createMemberID, shortHex } from './types';

export interface Member {
  readonly id: MemberID;
  displayName: string;
  readonly joinedAt: Date;
}

/** Create a new member with a fresh ID */
export function createMember(displayName: string): Member {
  return {
    id: createMemberID(),
    displayName,
    joinedAt: new Date(),
  };
}

/** Create a member with specific ID */
export function makeMember(id: MemberID, displayName: string, joinedAt: Date = new Date()): Member {
  return { id, displayName, joinedAt };
}

/** Display string: "name (shortHex)" */
export function memberToString(member: Member): string {
  return `${member.displayName} (${shortHex(member.id)})`;
}
