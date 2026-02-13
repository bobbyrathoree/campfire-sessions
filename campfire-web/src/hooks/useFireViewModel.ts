import {
  createContext,
  useContext,
  useState,
  useRef,
  useEffect,
  useMemo,
  useCallback,
  type ReactNode,
} from 'react';
import { createElement } from 'react';
import { EventStore } from '../core/eventStore';
import { reduce } from '../core/stateReducer';
import { createClock, tick } from '../core/models/lamportClock';
import { createMemberID, type MemberID, type FireID, createFireID } from '../core/models/types';
import { type FireState, isFireActive, fireRemainingSeconds, fireLifetimeProgress, memberList } from '../core/models/fireState';
import { createEvent, createFireConfig, type EventPayload } from '../core/models/event';
import { type Member, makeMember } from '../core/models/member';
import { type AnonymousSettings, STANDARD, FULLY_ANONYMOUS, TRANSPARENT } from '../core/features/anonymous';
import { createLogbookItem, createAnonymousLogbookItem, type LogbookItem } from '../core/features/logbook';
import { type EmbersState, createEmbersState, embersRemainingSeconds, isRunning as embersIsRunning } from '../core/features/embers';
import { createPoll, type Poll, hasVoted as pollHasVoted, getVote as pollGetVote } from '../core/features/polls';
import { createSpark, type Spark, isSparkActive, sparkLifetimeProgress } from '../core/features/sparks';
import type { LamportClock } from '../core/models/lamportClock';

export type FireTab = 'logbook' | 'embers' | 'sparks' | 'showOfHands';

interface FireContextValue {
  // State
  fireState: FireState | null;
  isInFire: boolean;
  localMemberID: MemberID | null;
  localDisplayName: string;
  selectedTab: FireTab;
  showingMemberSheet: boolean;
  showingSettingsSheet: boolean;

  // Setters
  setLocalDisplayName: (name: string) => void;
  setSelectedTab: (tab: FireTab) => void;
  setShowingMemberSheet: (show: boolean) => void;
  setShowingSettingsSheet: (show: boolean) => void;

  // Actions
  startFire: (name: string, ttlSeconds?: number, isProtected?: boolean, anonymousSettings?: AnonymousSettings) => void;
  leaveFire: () => void;
  addWood: (additionalMinutes?: number) => void;
  addLogbookItem: (text: string, anonymous?: boolean) => void;
  toggleLogbookItem: (itemID: string, checked: boolean) => void;
  removeLogbookItem: (itemID: string) => void;
  startTimer: (durationSeconds: number) => void;
  pauseTimer: () => void;
  resumeTimer: () => void;
  resetTimer: () => void;
  createNewPoll: (question: string, options: string[], anonymous?: boolean, anonymousVoting?: boolean) => void;
  submitVote: (pollID: string, option: number) => void;
  closePoll: (pollID: string) => void;
  addSpark: (text: string) => void;
  hasVotedOnPoll: (pollID: string) => boolean;
  getMyVote: (pollID: string) => number | undefined;

  // Computed
  fireName: string;
  isActive: boolean;
  remainingSeconds: number;
  totalTTLSeconds: number;
  lifetimeProgress: number;
  memberCount: number;
  members: Member[];
  logbookItems: LogbookItem[];
  embersState: EmbersState;
  currentPoll: Poll | undefined;
  allPolls: Poll[];
  activeSparks: Spark[];
  activityLevel: number;
  anonymousSettings: AnonymousSettings;
  defaultAnonymous: boolean;

  // Timer tick for re-render
  _tick: number;
}

const FireContext = createContext<FireContextValue | null>(null);

export function useFireContext(): FireContextValue {
  const ctx = useContext(FireContext);
  if (!ctx) throw new Error('useFireContext must be used within a FireProvider');
  return ctx;
}

export function FireProvider({ children }: { children: ReactNode }) {
  const [fireState, setFireState] = useState<FireState | null>(null);
  const [isInFire, setIsInFire] = useState(false);
  const [localMemberID, setLocalMemberID] = useState<MemberID | null>(null);
  const [localDisplayName, setLocalDisplayName] = useState('');
  const [selectedTab, setSelectedTab] = useState<FireTab>('logbook');
  const [showingMemberSheet, setShowingMemberSheet] = useState(false);
  const [showingSettingsSheet, setShowingSettingsSheet] = useState(false);
  const [_tick, setTick] = useState(0);

  const eventStoreRef = useRef(new EventStore());
  const clockRef = useRef<LamportClock | null>(null);
  const fireIDRef = useRef<FireID | null>(null);

  const appendEvent = useCallback((payload: EventPayload) => {
    const fid = fireIDRef.current;
    const mid = localMemberID;
    const clk = clockRef.current;
    if (!fid || !mid || !clk) return;

    const [newClock, tickedClock] = tick(clk);
    clockRef.current = newClock;

    const event = createEvent(fid, tickedClock, mid, payload);
    eventStoreRef.current.append(event);

    const newState = reduce(eventStoreRef.current.allEventsSorted(), fid);
    setFireState(newState);
  }, [localMemberID]);

  const startFire = useCallback((
    name: string,
    ttlSeconds: number = 7200,
    isProtected: boolean = false,
    anonymousSettings: AnonymousSettings = STANDARD,
  ) => {
    const newFireID = createFireID();
    const memberID = createMemberID();
    const displayName = localDisplayName.trim() || 'Anonymous';
    const member = makeMember(memberID, displayName);

    fireIDRef.current = newFireID;
    setLocalMemberID(memberID);
    clockRef.current = createClock(memberID);

    // Create fire started event
    const config = createFireConfig(name, {
      ttlSeconds,
      isProtected,
      anonymousSettings,
    });

    const [clk1, ts1] = tick(clockRef.current);
    clockRef.current = clk1;
    const e1 = createEvent(newFireID, ts1, memberID, { type: 'fireStarted', config });
    eventStoreRef.current.append(e1);

    // Join as first member
    const [clk2, ts2] = tick(clockRef.current);
    clockRef.current = clk2;
    const e2 = createEvent(newFireID, ts2, memberID, { type: 'memberJoined', member });
    eventStoreRef.current.append(e2);

    const newState = reduce(eventStoreRef.current.allEventsSorted(), newFireID);
    setFireState(newState);
    setIsInFire(true);
    setSelectedTab('logbook');
  }, [localDisplayName]);

  const leaveFire = useCallback(() => {
    if (localMemberID) {
      appendEvent({ type: 'memberLeft', memberID: localMemberID });
    }
    cleanup();
  }, [localMemberID, appendEvent]);

  const cleanup = useCallback(() => {
    eventStoreRef.current.clear();
    fireIDRef.current = null;
    setLocalMemberID(null);
    clockRef.current = null;
    setFireState(null);
    setIsInFire(false);
  }, []);

  const addWood = useCallback((additionalMinutes: number = 30) => {
    appendEvent({ type: 'fireExtended', additionalSeconds: additionalMinutes * 60 });
  }, [appendEvent]);

  const addLogbookItem = useCallback((text: string, anonymous: boolean = false) => {
    if (!localMemberID) return;
    const item = anonymous
      ? createAnonymousLogbookItem(text)
      : createLogbookItem(text, localMemberID);
    appendEvent({ type: 'logbookItemAdded', item });
  }, [localMemberID, appendEvent]);

  const toggleLogbookItem = useCallback((itemID: string, checked: boolean) => {
    appendEvent({ type: 'logbookItemToggled', itemID, checked });
  }, [appendEvent]);

  const removeLogbookItem = useCallback((itemID: string) => {
    appendEvent({ type: 'logbookItemRemoved', itemID });
  }, [appendEvent]);

  const startTimer = useCallback((durationSeconds: number) => {
    if (!localMemberID) return;
    appendEvent({ type: 'timerStarted', durationSeconds, starterID: localMemberID });
  }, [localMemberID, appendEvent]);

  const pauseTimer = useCallback(() => {
    if (!fireState) return;
    const embers = fireState.embers;
    if (!embersIsRunning(embers)) return;
    let elapsed = embers.accumulatedElapsedSeconds;
    if (embers.lastResumeTime) {
      elapsed += Math.floor((Date.now() - embers.lastResumeTime.getTime()) / 1000);
    }
    appendEvent({ type: 'timerPaused', elapsedSeconds: elapsed });
  }, [fireState, appendEvent]);

  const resumeTimer = useCallback(() => {
    if (!fireState) return;
    appendEvent({ type: 'timerResumed', elapsedSeconds: fireState.embers.accumulatedElapsedSeconds });
  }, [fireState, appendEvent]);

  const resetTimer = useCallback(() => {
    appendEvent({ type: 'timerReset' });
  }, [appendEvent]);

  const createNewPoll = useCallback((
    question: string,
    options: string[],
    anonymous: boolean = false,
    anonymousVoting: boolean = false,
  ) => {
    if (!localMemberID) return;
    const poll = createPoll(question, options, localMemberID, {
      isAnonymous: anonymous,
      hasAnonymousVoting: anonymousVoting,
    });
    if (poll) appendEvent({ type: 'pollCreated', poll });
  }, [localMemberID, appendEvent]);

  const submitVote = useCallback((pollID: string, option: number) => {
    if (!localMemberID) return;
    appendEvent({ type: 'voteSubmitted', pollID, voterID: localMemberID, option });
  }, [localMemberID, appendEvent]);

  const closePoll = useCallback((pollID: string) => {
    appendEvent({ type: 'pollClosed', pollID });
  }, [appendEvent]);

  const addSpark = useCallback((text: string) => {
    const spark = createSpark(text);
    appendEvent({ type: 'sparkAdded', spark });
  }, [appendEvent]);

  const hasVotedOnPoll = useCallback((pollID: string): boolean => {
    if (!localMemberID || !fireState) return false;
    const poll = fireState.showOfHands.pollsByID.get(pollID);
    if (!poll) return false;
    return pollHasVoted(poll, localMemberID);
  }, [localMemberID, fireState]);

  const getMyVote = useCallback((pollID: string): number | undefined => {
    if (!localMemberID || !fireState) return undefined;
    const poll = fireState.showOfHands.pollsByID.get(pollID);
    if (!poll) return undefined;
    return pollGetVote(poll, localMemberID);
  }, [localMemberID, fireState]);

  // 1-second interval for TTL, timer completion, spark expiry
  useEffect(() => {
    if (!isInFire) return;

    const interval = setInterval(() => {
      setTick(t => t + 1);

      // Clean up expired sparks
      if (fireState) {
        const now = new Date();
        for (const spark of fireState.sparks.sparks) {
          if (!isSparkActive(spark, now)) {
            appendEvent({ type: 'sparkExpired', sparkID: spark.id });
          }
        }

        // Detect timer completion
        if (embersIsRunning(fireState.embers) && embersRemainingSeconds(fireState.embers) <= 0) {
          appendEvent({ type: 'timerCompleted' });
        }

        // Detect fire expiry
        if (!isFireActive(fireState)) {
          setIsInFire(false);
          setTimeout(() => {
            eventStoreRef.current.clear();
            fireIDRef.current = null;
            setLocalMemberID(null);
            clockRef.current = null;
            setFireState(null);
          }, 500);
        }
      }
    }, 1000);

    return () => clearInterval(interval);
  }, [isInFire, fireState, appendEvent]);

  // Computed values
  const fireName = fireState?.config.name ?? '';
  const isActive = fireState ? isFireActive(fireState) : false;
  const remainingSeconds = fireState ? fireRemainingSeconds(fireState) : 0;
  const totalTTLSecondsVal = fireState?.totalTTLSeconds ?? 0;
  const lifetimeProgressVal = fireState ? fireLifetimeProgress(fireState) : 0;
  const membersVal = fireState ? memberList(fireState) : [];
  const memberCount = membersVal.length;
  const logbookItemsVal = fireState?.logbook.items ?? [];
  const embersStateVal = fireState?.embers ?? createEmbersState();
  const allPollsVal = fireState?.showOfHands.polls ?? [];
  const currentPollVal = allPollsVal.find(p => !p.isClosed);
  const activeSparksVal = useMemo(() => {
    if (!fireState) return [];
    const now = new Date();
    return fireState.sparks.sparks.filter(s => isSparkActive(s, now));
  }, [fireState, _tick]);
  const activityLevelVal = useMemo(() => {
    const recent = activeSparksVal.filter(s => sparkLifetimeProgress(s) < 0.5);
    return Math.min(1.0, recent.length / 5.0);
  }, [activeSparksVal]);
  const anonymousSettingsVal = fireState?.config.anonymousSettings ?? STANDARD;
  const defaultAnonymousVal = anonymousSettingsVal.defaultAnonymous;

  const value: FireContextValue = {
    fireState,
    isInFire,
    localMemberID,
    localDisplayName,
    selectedTab,
    showingMemberSheet,
    showingSettingsSheet,
    setLocalDisplayName,
    setSelectedTab,
    setShowingMemberSheet,
    setShowingSettingsSheet,
    startFire,
    leaveFire,
    addWood,
    addLogbookItem,
    toggleLogbookItem,
    removeLogbookItem,
    startTimer,
    pauseTimer,
    resumeTimer,
    resetTimer,
    createNewPoll: createNewPoll,
    submitVote,
    closePoll,
    addSpark,
    hasVotedOnPoll,
    getMyVote,
    fireName,
    isActive,
    remainingSeconds,
    totalTTLSeconds: totalTTLSecondsVal,
    lifetimeProgress: lifetimeProgressVal,
    memberCount,
    members: membersVal,
    logbookItems: logbookItemsVal,
    embersState: embersStateVal,
    currentPoll: currentPollVal,
    allPolls: allPollsVal,
    activeSparks: activeSparksVal,
    activityLevel: activityLevelVal,
    anonymousSettings: anonymousSettingsVal,
    defaultAnonymous: defaultAnonymousVal,
    _tick,
  };

  return createElement(FireContext.Provider, { value }, children);
}

export { STANDARD, FULLY_ANONYMOUS, TRANSPARENT };
export type { AnonymousSettings };
