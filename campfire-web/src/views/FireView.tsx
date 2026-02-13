import { useState } from 'react';
import { useFireContext } from '../hooks/useFireViewModel';
import FireHeader from '../components/layout/FireHeader';
import FireTabBar from '../components/layout/FireTabBar';
import Sheet from '../components/ui/Sheet';
import MonumentButton from '../components/ui/MonumentButton';
import TTLDecayRing from '../components/monument/TTLDecayRing';
import MonumentView from '../components/monument/MonumentView';
import LogbookView from './LogbookView';
import EmbersView from './EmbersView';
import SparksView from './SparksView';
import ShowOfHandsView from './ShowOfHandsView';

export default function FireView() {
  const {
    selectedTab,
    showingMemberSheet,
    showingSettingsSheet,
    setShowingMemberSheet,
    setShowingSettingsSheet,
  } = useFireContext();

  return (
    <div className="flex-1 flex flex-col bg-cream overflow-hidden">
      <FireHeader />

      {/* Tab content */}
      <div className="flex-1 overflow-hidden">
        {selectedTab === 'logbook' && <LogbookView />}
        {selectedTab === 'embers' && <EmbersView />}
        {selectedTab === 'sparks' && <SparksView />}
        {selectedTab === 'showOfHands' && <ShowOfHandsView />}
      </div>

      <FireTabBar />

      {/* Member List Sheet */}
      <Sheet
        isOpen={showingMemberSheet}
        onClose={() => setShowingMemberSheet(false)}
        title="Gathered"
      >
        <MemberList />
      </Sheet>

      {/* Settings Sheet */}
      <Sheet
        isOpen={showingSettingsSheet}
        onClose={() => setShowingSettingsSheet(false)}
        title="Space Settings"
      >
        <SettingsContent />
      </Sheet>
    </div>
  );
}

function MemberList() {
  const { members, localMemberID } = useFireContext();

  return (
    <div className="flex flex-col">
      {members.map(member => {
        const isMe = member.id === localMemberID;
        const initials = getInitials(member.displayName);
        const avatarColor = getAvatarColor(member.displayName);

        return (
          <div key={member.id} className="flex items-center gap-3 py-3 border-b border-stone/30">
            {/* Avatar */}
            <div
              className="w-10 h-10 rounded-full flex items-center justify-center text-cream text-sm font-medium flex-shrink-0"
              style={{ backgroundColor: avatarColor }}
            >
              {initials}
            </div>
            <div className="flex flex-col">
              <span className="text-sm font-semibold text-mauve">{member.displayName}</span>
              {isMe && <span className="text-xs text-dusty-rose">You</span>}
            </div>
          </div>
        );
      })}
    </div>
  );
}

function SettingsContent() {
  const {
    fireName,
    memberCount,
    activityLevel,
    lifetimeProgress,
    remainingSeconds,
    addWood,
    leaveFire,
    defaultAnonymous,
    setShowingSettingsSheet,
  } = useFireContext();

  const [showLeaveConfirm, setShowLeaveConfirm] = useState(false);

  const mins = Math.floor(remainingSeconds / 60);
  const secs = remainingSeconds % 60;
  const timeStr = `${String(mins).padStart(2, '0')}:${String(secs).padStart(2, '0')}`;

  return (
    <div className="flex flex-col items-center gap-6">
      {/* Monument */}
      <MonumentView activityLevel={activityLevel} ttlProgress={lifetimeProgress} size={150} />

      <h2 className="text-lg font-semibold text-mauve">{fireName}</h2>
      <p className="text-sm text-dusty-rose">{memberCount} gathered</p>

      {/* TTL Ring */}
      <TTLDecayRing progress={lifetimeProgress} size={140} lineWidth={6}>
        <span className="text-2xl font-light text-mauve tabular-nums">{timeStr}</span>
      </TTLDecayRing>
      <p className="text-xs text-dusty-rose">Time Remaining</p>

      {/* Extend */}
      <MonumentButton label="Extend (+30 min)" icon="+" onClick={() => addWood(30)} />

      {/* Anonymous indicator */}
      {defaultAnonymous && (
        <div className="flex items-center gap-2 text-xs text-dusty-rose bg-surface px-4 py-2 rounded-lg">
          <span>&#128065;&#65039;&#8205;&#128488;&#65039;</span>
          <span>Anonymous mode enabled</span>
        </div>
      )}

      {/* Leave */}
      {!showLeaveConfirm ? (
        <button
          className="flex items-center gap-2 text-sm font-semibold text-error mt-4 cursor-pointer"
          onClick={() => setShowLeaveConfirm(true)}
        >
          Leave Space
        </button>
      ) : (
        <div className="flex flex-col items-center gap-3 mt-4">
          <p className="text-sm text-mauve">Leave this space?</p>
          <div className="flex gap-3">
            <button
              className="px-4 py-2 rounded-full bg-error text-cream text-sm font-semibold cursor-pointer"
              onClick={() => {
                leaveFire();
                setShowingSettingsSheet(false);
              }}
            >
              Leave
            </button>
            <button
              className="px-4 py-2 rounded-full bg-surface text-dusty-rose text-sm cursor-pointer"
              onClick={() => setShowLeaveConfirm(false)}
            >
              Cancel
            </button>
          </div>
        </div>
      )}
    </div>
  );
}

function getInitials(name: string): string {
  const parts = name.split(' ');
  if (parts.length >= 2) {
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
  return name.slice(0, 2).toUpperCase();
}

const avatarColors = ['#F28482', '#D4A5A5', '#FFB5A7', '#B8D4E3'];
function getAvatarColor(name: string): string {
  let hash = 0;
  for (let i = 0; i < name.length; i++) {
    hash = ((hash << 5) - hash + name.charCodeAt(i)) | 0;
  }
  return avatarColors[Math.abs(hash) % avatarColors.length];
}

