import type { MemberID } from '../models/types';

export interface ActiveTimerConfig {
  readonly durationSeconds: number;
  readonly starterID: MemberID;
  readonly startedAtCounter: number;
}

export type TimerState =
  | { kind: 'idle' }
  | { kind: 'running'; config: ActiveTimerConfig }
  | { kind: 'paused'; config: ActiveTimerConfig; elapsedAtPause: number }
  | { kind: 'completed'; config: ActiveTimerConfig };

export interface EmbersState {
  timerState: TimerState;
  accumulatedElapsedSeconds: number;
  lastResumeTime: Date | null;
}

/** Create empty embers state */
export function createEmbersState(): EmbersState {
  return {
    timerState: { kind: 'idle' },
    accumulatedElapsedSeconds: 0,
    lastResumeTime: null,
  };
}

/** Check if timer is currently running */
export function isRunning(state: EmbersState): boolean {
  return state.timerState.kind === 'running';
}

/** Check if timer is paused */
export function isPaused(state: EmbersState): boolean {
  return state.timerState.kind === 'paused';
}

/** Check if timer is idle */
export function isIdle(state: EmbersState): boolean {
  return state.timerState.kind === 'idle';
}

/** Check if timer is completed */
export function isCompleted(state: EmbersState): boolean {
  return state.timerState.kind === 'completed';
}

/** Get the active timer config if any */
export function activeConfig(state: EmbersState): ActiveTimerConfig | null {
  const ts = state.timerState;
  if (ts.kind === 'running' || ts.kind === 'paused' || ts.kind === 'completed') {
    return ts.config;
  }
  return null;
}

/** Get total duration in seconds */
export function totalDurationSeconds(state: EmbersState): number {
  return activeConfig(state)?.durationSeconds ?? 0;
}

/** Compute remaining seconds at runtime */
export function embersRemainingSeconds(state: EmbersState, now: Date = new Date()): number {
  const config = activeConfig(state);
  if (!config) return 0;

  let currentElapsed: number;
  const ts = state.timerState;

  switch (ts.kind) {
    case 'running': {
      if (state.lastResumeTime) {
        const sinceResume = Math.floor((now.getTime() - state.lastResumeTime.getTime()) / 1000);
        currentElapsed = state.accumulatedElapsedSeconds + sinceResume;
      } else {
        currentElapsed = state.accumulatedElapsedSeconds;
      }
      break;
    }
    case 'paused':
      currentElapsed = ts.elapsedAtPause;
      break;
    case 'completed':
      currentElapsed = config.durationSeconds;
      break;
    case 'idle':
      return 0;
  }

  return Math.max(0, config.durationSeconds - currentElapsed);
}

/** Compute progress (0.0 to 1.0) */
export function embersProgress(state: EmbersState, now: Date = new Date()): number {
  const config = activeConfig(state);
  if (!config || config.durationSeconds <= 0) return 0;
  const remaining = embersRemainingSeconds(state, now);
  return 1.0 - remaining / config.durationSeconds;
}
