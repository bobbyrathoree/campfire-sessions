export interface AnonymousSettings {
  readonly defaultAnonymous: boolean;
  readonly allowAnonymousLogbook: boolean;
  readonly allowAnonymousPolls: boolean;
  readonly allowAnonymousVoting: boolean;
}

/** Standard Fire - identity visible by default, anonymous optional */
export const STANDARD: AnonymousSettings = {
  defaultAnonymous: false,
  allowAnonymousLogbook: true,
  allowAnonymousPolls: true,
  allowAnonymousVoting: true,
};

/** Fully anonymous Fire - everything is anonymous by default */
export const FULLY_ANONYMOUS: AnonymousSettings = {
  defaultAnonymous: true,
  allowAnonymousLogbook: true,
  allowAnonymousPolls: true,
  allowAnonymousVoting: true,
};

/** Transparent Fire - no anonymous options (team accountability) */
export const TRANSPARENT: AnonymousSettings = {
  defaultAnonymous: false,
  allowAnonymousLogbook: false,
  allowAnonymousPolls: false,
  allowAnonymousVoting: false,
};

export const ANONYMOUS_NAME = 'Anonymous';

export function createAnonymousSettings(
  opts: Partial<AnonymousSettings> = {}
): AnonymousSettings {
  return { ...STANDARD, ...opts };
}
