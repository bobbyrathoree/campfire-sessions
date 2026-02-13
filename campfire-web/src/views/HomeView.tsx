import { useState } from 'react';
import { useFireContext, STANDARD, FULLY_ANONYMOUS, TRANSPARENT, type AnonymousSettings } from '../hooks/useFireViewModel';
import MonumentView from '../components/monument/MonumentView';
import MonumentButton from '../components/ui/MonumentButton';
import Sheet from '../components/ui/Sheet';

type AnonymousMode = 'standard' | 'anonymous' | 'transparent';

const modeSettings: Record<AnonymousMode, AnonymousSettings> = {
  standard: STANDARD,
  anonymous: FULLY_ANONYMOUS,
  transparent: TRANSPARENT,
};

const modeLabels: Record<AnonymousMode, string> = {
  standard: 'Standard',
  anonymous: 'Anonymous',
  transparent: 'Transparent',
};

const modeDescriptions: Record<AnonymousMode, string> = {
  standard: 'Names visible, anonymous optional',
  anonymous: 'Everything anonymous by default',
  transparent: 'All identities visible',
};

const ttlOptions = [30, 60, 120, 180, 240];

function formatDuration(minutes: number): string {
  if (minutes >= 60) return `${minutes / 60}h`;
  return `${minutes}m`;
}

export default function HomeView() {
  const { localDisplayName, setLocalDisplayName, startFire } = useFireContext();

  const [showingCreateSheet, setShowingCreateSheet] = useState(false);
  const [spaceName, setSpaceName] = useState('');
  const [ttlMinutes, setTtlMinutes] = useState(120);
  const [anonymousMode, setAnonymousMode] = useState<AnonymousMode>('standard');

  const handleBegin = () => {
    setShowingCreateSheet(true);
  };

  const handleCreate = () => {
    if (!spaceName.trim()) return;
    startFire(
      spaceName.trim(),
      ttlMinutes * 60,
      false,
      modeSettings[anonymousMode],
    );
    setShowingCreateSheet(false);
    setSpaceName('');
  };

  return (
    <div className="flex-1 flex flex-col relative overflow-hidden"
      style={{
        background: 'linear-gradient(180deg, #B8D4E3 0%, #FFF5EE 35%, #FFE4D6 65%, #FFB5A7 100%)',
      }}
    >
      <div className="flex-1 flex flex-col items-center justify-center px-6">
        {/* Monument section */}
        <div className="flex flex-col items-center gap-6 mb-8">
          {/* Monument visual with glow */}
          <MonumentView activityLevel={0.3} ttlProgress={0} size={140} />

          {/* Title + tagline */}
          <div className="flex flex-col items-center gap-2">
            <h1 className="text-3xl font-light text-mauve">Gather</h1>
            <p className="text-sm text-dusty-rose text-center">
              Create a space. Collaborate in silence.
            </p>
          </div>
        </div>

        {/* Identity input */}
        <div className="w-full max-w-[320px] mb-6">
          <label className="block text-xs text-dusty-rose mb-2">Your name</label>
          <input
            type="text"
            value={localDisplayName}
            onChange={e => setLocalDisplayName(e.target.value)}
            placeholder="Anonymous"
            className="w-full px-4 py-3 bg-surface text-mauve text-sm rounded-lg
              shadow-[0_2px_4px_rgba(139,115,85,0.08)]
              placeholder-dusty-rose/60 outline-none
              focus:ring-2 focus:ring-coral/30 transition-all"
          />
        </div>

        {/* Begin button */}
        <MonumentButton label="Begin" icon="→" onClick={handleBegin} />

        {/* Nearby spaces */}
        <div className="w-full max-w-[320px] mt-8">
          <h3 className="text-sm font-semibold text-mauve mb-3">Nearby Spaces</h3>
          <div className="flex flex-col items-center py-6 bg-surface/60 rounded-2xl">
            <span className="text-3xl text-dusty-rose/50 mb-2">&#10024;</span>
            <p className="text-sm text-dusty-rose">No spaces nearby</p>
            <p className="text-xs text-dusty-rose/70 mt-1">Begin to create one</p>
          </div>
        </div>
      </div>

      {/* Create Fire Sheet */}
      <Sheet
        isOpen={showingCreateSheet}
        onClose={() => setShowingCreateSheet(false)}
        title="New Space"
      >
        <div className="flex flex-col gap-6">
          {/* Space name */}
          <div>
            <label className="block text-sm font-semibold text-mauve mb-2">Space Name</label>
            <input
              type="text"
              value={spaceName}
              onChange={e => setSpaceName(e.target.value)}
              placeholder="Sprint Planning"
              className="w-full px-4 py-3 bg-surface text-mauve text-sm rounded-lg
                placeholder-dusty-rose/60 outline-none focus:ring-2 focus:ring-coral/30"
            />
          </div>

          {/* Duration */}
          <div>
            <label className="block text-sm font-semibold text-mauve mb-2">Duration</label>
            <div className="flex gap-1 bg-surface rounded-lg p-1">
              {ttlOptions.map(mins => (
                <button
                  key={mins}
                  onClick={() => setTtlMinutes(mins)}
                  className={`
                    flex-1 py-2 text-xs font-medium rounded-md transition-all cursor-pointer
                    ${ttlMinutes === mins
                      ? 'bg-coral text-cream shadow-sm'
                      : 'text-dusty-rose hover:text-mauve'
                    }
                  `}
                >
                  {formatDuration(mins)}
                </button>
              ))}
            </div>
          </div>

          {/* Identity mode */}
          <div>
            <label className="block text-sm font-semibold text-mauve mb-2">Identity Mode</label>
            <div className="flex gap-1 bg-surface rounded-lg p-1">
              {(Object.keys(modeLabels) as AnonymousMode[]).map(mode => (
                <button
                  key={mode}
                  onClick={() => setAnonymousMode(mode)}
                  className={`
                    flex-1 py-2 text-xs font-medium rounded-md transition-all cursor-pointer
                    ${anonymousMode === mode
                      ? 'bg-coral text-cream shadow-sm'
                      : 'text-dusty-rose hover:text-mauve'
                    }
                  `}
                >
                  {modeLabels[mode]}
                </button>
              ))}
            </div>
            <p className="text-xs text-dusty-rose mt-2">{modeDescriptions[anonymousMode]}</p>
          </div>

          {/* Create button */}
          <div className="flex justify-center pt-2">
            <MonumentButton
              label="Create Space"
              icon="→"
              onClick={handleCreate}
              disabled={!spaceName.trim()}
            />
          </div>
        </div>
      </Sheet>
    </div>
  );
}
