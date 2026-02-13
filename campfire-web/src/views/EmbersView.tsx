import { useState } from 'react';
import { useFireContext } from '../hooks/useFireViewModel';
import TTLDecayRing from '../components/monument/TTLDecayRing';
import MonumentButton from '../components/ui/MonumentButton';
import Sheet from '../components/ui/Sheet';
import { embersRemainingSeconds, embersProgress } from '../core/features/embers';

const presetDurations = [
  { minutes: 5, label: '5 min' },
  { minutes: 10, label: '10 min' },
  { minutes: 15, label: '15 min' },
  { minutes: 25, label: '25 min' },
  { minutes: 30, label: '30 min' },
  { minutes: 45, label: '45 min' },
  { minutes: 60, label: '1 hour' },
];

function formatTime(seconds: number): string {
  const mins = Math.floor(seconds / 60);
  const secs = seconds % 60;
  return `${String(mins).padStart(2, '0')}:${String(secs).padStart(2, '0')}`;
}

export default function EmbersView() {
  const {
    embersState,
    startTimer,
    pauseTimer,
    resumeTimer,
    resetTimer,
  } = useFireContext();

  const [showingDurationPicker, setShowingDurationPicker] = useState(false);

  const remaining = embersRemainingSeconds(embersState);
  const progress = embersProgress(embersState);
  const timerKind = embersState.timerState.kind;

  // Status color
  let statusColor = '#D4A5A5';
  if (progress > 0.9) statusColor = '#E07A5F';
  else if (progress > 0.75) statusColor = '#FFCB77';
  else if (timerKind === 'running') statusColor = '#F28482';

  const statusText =
    timerKind === 'running' ? 'Running' :
    timerKind === 'paused' ? 'Paused' :
    timerKind === 'completed' ? 'Complete!' : '';

  return (
    <div className="flex-1 flex flex-col items-center justify-center bg-cream px-4">
      {/* Timer display */}
      <div className="flex flex-col items-center gap-6 mb-8">
        <TTLDecayRing progress={progress} size={240} lineWidth={8}>
          <div className="flex flex-col items-center gap-2">
            <span
              className="text-[56px] font-extralight text-mauve tabular-nums"
              style={{ fontVariantNumeric: 'tabular-nums' }}
            >
              {formatTime(remaining)}
            </span>
            {timerKind !== 'idle' && (
              <div className="flex items-center gap-1.5">
                <div
                  className="w-2 h-2 rounded-full"
                  style={{
                    backgroundColor: statusColor,
                    animation: timerKind === 'running' ? 'pulse-dot 1.5s ease-in-out infinite' : undefined,
                  }}
                />
                <span className="text-xs text-dusty-rose">{statusText}</span>
              </div>
            )}
          </div>
        </TTLDecayRing>
      </div>

      {/* Controls */}
      <div className="flex flex-col items-center gap-4">
        {timerKind === 'idle' && (
          <MonumentButton
            label="Start Timer"
            icon="⏳"
            onClick={() => setShowingDurationPicker(true)}
          />
        )}

        {timerKind === 'running' && (
          <div className="flex items-center gap-6">
            <MonumentButton
              label="Pause"
              icon="⏸"
              variant="secondary"
              onClick={pauseTimer}
            />
            <button
              className="w-11 h-11 flex items-center justify-center text-dusty-rose cursor-pointer"
              onClick={resetTimer}
            >
              <svg width="24" height="24" viewBox="0 0 24 24" fill="currentColor">
                <rect x="6" y="6" width="12" height="12" rx="2" />
              </svg>
            </button>
          </div>
        )}

        {timerKind === 'paused' && (
          <div className="flex items-center gap-6">
            <MonumentButton
              label="Resume"
              icon="▶"
              onClick={resumeTimer}
            />
            <button
              className="w-11 h-11 flex items-center justify-center text-dusty-rose cursor-pointer"
              onClick={resetTimer}
            >
              <svg width="24" height="24" viewBox="0 0 24 24" fill="currentColor">
                <rect x="6" y="6" width="12" height="12" rx="2" />
              </svg>
            </button>
          </div>
        )}

        {timerKind === 'completed' && (
          <div className="flex flex-col items-center gap-3">
            <p className="text-lg font-semibold text-coral">Time's Up!</p>
            <MonumentButton
              label="New Timer"
              icon="⏳"
              onClick={() => setShowingDurationPicker(true)}
            />
            <button
              className="text-sm text-dusty-rose cursor-pointer"
              onClick={resetTimer}
            >
              Dismiss
            </button>
          </div>
        )}
      </div>

      {/* Duration Picker Sheet */}
      <Sheet
        isOpen={showingDurationPicker}
        onClose={() => setShowingDurationPicker(false)}
        title="Set Timer"
      >
        <div className="flex flex-col gap-2">
          {presetDurations.map(({ minutes, label }) => (
            <button
              key={minutes}
              className="flex items-center justify-between px-4 py-3 bg-surface rounded-lg cursor-pointer hover:bg-stone/20 transition-colors"
              onClick={() => {
                startTimer(minutes * 60);
                setShowingDurationPicker(false);
              }}
            >
              <span className="text-sm font-semibold text-mauve">{label}</span>
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#D4A5A5" strokeWidth="2" strokeLinecap="round">
                <path d="M9 18l6-6-6-6" />
              </svg>
            </button>
          ))}
        </div>
      </Sheet>

      <style>{`
        @keyframes pulse-dot {
          0%, 100% { transform: scale(1); opacity: 1; }
          50% { transform: scale(1.3); opacity: 0.7; }
        }
      `}</style>
    </div>
  );
}
