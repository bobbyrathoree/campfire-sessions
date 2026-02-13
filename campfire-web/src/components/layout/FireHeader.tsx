import { useFireContext } from '../../hooks/useFireViewModel';
import TTLDecayRing from '../monument/TTLDecayRing';

export default function FireHeader() {
  const {
    fireName,
    lifetimeProgress,
    memberCount,
    setShowingMemberSheet,
    setShowingSettingsSheet,
  } = useFireContext();

  return (
    <div className="flex items-center gap-3 px-4 py-2 bg-cream/95 shadow-[0_2px_4px_rgba(139,115,85,0.08)]">
      {/* Left: name + settings */}
      <button
        className="flex items-center gap-2 cursor-pointer"
        onClick={() => setShowingSettingsSheet(true)}
      >
        <TTLDecayRing progress={lifetimeProgress} size={32} lineWidth={3} />
        <span className="font-semibold text-sm text-mauve">{fireName}</span>
      </button>

      <div className="flex-1" />

      {/* TTL mini ring */}
      <TTLDecayRing progress={lifetimeProgress} size={28} lineWidth={2} />

      {/* Member count badge */}
      <button
        className="flex items-center gap-1 bg-dusty-rose text-cream text-xs font-semibold px-2 py-1 rounded-full cursor-pointer"
        onClick={() => setShowingMemberSheet(true)}
      >
        <svg width="12" height="12" viewBox="0 0 24 24" fill="currentColor">
          <path d="M16 11c1.66 0 2.99-1.34 2.99-3S17.66 5 16 5c-1.66 0-3 1.34-3 3s1.34 3 3 3zm-8 0c1.66 0 2.99-1.34 2.99-3S9.66 5 8 5C6.34 5 5 6.34 5 8s1.34 3 3 3zm0 2c-2.33 0-7 1.17-7 3.5V19h14v-2.5c0-2.33-4.67-3.5-7-3.5zm8 0c-.29 0-.62.02-.97.05 1.16.84 1.97 1.97 1.97 3.45V19h6v-2.5c0-2.33-4.67-3.5-7-3.5z"/>
        </svg>
        {memberCount}
      </button>
    </div>
  );
}
