import { useFireContext, type FireTab } from '../../hooks/useFireViewModel';

const tabs: { key: FireTab; label: string; icon: string }[] = [
  { key: 'logbook', label: 'Tasks', icon: 'checklist' },
  { key: 'embers', label: 'Timer', icon: 'hourglass' },
  { key: 'sparks', label: 'Sparks', icon: 'sparkle' },
  { key: 'showOfHands', label: 'Polls', icon: 'hand' },
];

function TabIcon({ icon, isSelected }: { icon: string; isSelected: boolean }) {
  const size = 18;
  const weight = isSelected ? 2 : 1.5;
  const color = 'currentColor';

  switch (icon) {
    case 'checklist':
      return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={weight} strokeLinecap="round" strokeLinejoin="round">
          <path d="M4 7h7M4 12h7M4 17h7M15 7l2 2 4-4M15 17l2 2 4-4"/>
        </svg>
      );
    case 'hourglass':
      return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={weight} strokeLinecap="round" strokeLinejoin="round">
          <path d="M6 2h12M6 22h12M7 2v4.4C7 8.07 8.07 9.4 9.6 10l2.4 1.2c.53.27.53 1.04 0 1.3L9.6 13.7C8.07 14.33 7 15.66 7 17.33V22M17 2v4.4c0 1.67-1.07 3-2.6 3.6l-2.4 1.2c-.53.27-.53 1.04 0 1.3l2.4 1.2c1.53.6 2.6 1.93 2.6 3.6V22"/>
        </svg>
      );
    case 'sparkle':
      return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={weight} strokeLinecap="round" strokeLinejoin="round">
          <path d="M12 3l1.5 5.5L19 10l-5.5 1.5L12 17l-1.5-5.5L5 10l5.5-1.5z"/>
          <path d="M18 14l.75 2.25L21 17l-2.25.75L18 20l-.75-2.25L15 17l2.25-.75z"/>
        </svg>
      );
    case 'hand':
      return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={weight} strokeLinecap="round" strokeLinejoin="round">
          <path d="M18 9V5a2 2 0 0 0-4 0V9M14 9V3a2 2 0 0 0-4 0v6M10 9V5a2 2 0 0 0-4 0v9c0 4 3 7 7 7h1c4 0 7-3 7-7v-3a2 2 0 0 0-4 0v2"/>
        </svg>
      );
    default:
      return null;
  }
}

export default function FireTabBar() {
  const { selectedTab, setSelectedTab } = useFireContext();

  return (
    <div className="flex items-stretch bg-cream shadow-[0_-4px_8px_rgba(139,115,85,0.1)]">
      {tabs.map(tab => {
        const isSelected = selectedTab === tab.key;
        return (
          <button
            key={tab.key}
            className={`
              flex-1 flex flex-col items-center gap-0.5 py-2 pb-3 cursor-pointer
              transition-colors duration-200
              ${isSelected ? 'text-coral' : 'text-dusty-rose'}
            `}
            onClick={() => setSelectedTab(tab.key)}
          >
            {/* Icon with hex background when selected */}
            <div className="relative h-9 w-9 flex items-center justify-center">
              {isSelected && (
                <div className="absolute inset-0">
                  <svg width="36" height="36" viewBox="0 0 36 36">
                    <polygon
                      points="18,2 32,10 32,26 18,34 4,26 4,10"
                      fill="currentColor"
                      opacity={0.15}
                    />
                  </svg>
                </div>
              )}
              <TabIcon icon={tab.icon} isSelected={isSelected} />
            </div>
            <span className="text-[10px] font-medium">{tab.label}</span>
          </button>
        );
      })}
    </div>
  );
}
