import { useState } from 'react';
import { useFireContext } from '../hooks/useFireViewModel';
import GeometricCheckbox from '../components/ui/GeometricCheckbox';
import type { LogbookItem } from '../core/features/logbook';
import type { Member } from '../core/models/member';

export default function LogbookView() {
  const {
    logbookItems,
    members,
    anonymousSettings,
    defaultAnonymous,
    addLogbookItem,
    toggleLogbookItem,
    removeLogbookItem,
  } = useFireContext();

  const [newItemText, setNewItemText] = useState('');
  const [isAnonymous, setIsAnonymous] = useState(defaultAnonymous);

  const handleAdd = () => {
    const trimmed = newItemText.trim();
    if (!trimmed) return;
    addLogbookItem(trimmed, isAnonymous);
    setNewItemText('');
  };

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === 'Enter') {
      e.preventDefault();
      handleAdd();
    }
  };

  return (
    <div className="flex flex-col h-full bg-cream">
      {/* Input section */}
      <div className="px-4 py-3 flex flex-col gap-2">
        <div className="flex gap-2 items-center">
          <input
            type="text"
            value={newItemText}
            onChange={e => setNewItemText(e.target.value)}
            onKeyDown={handleKeyDown}
            placeholder="Add a task..."
            className="flex-1 px-3 py-2.5 bg-surface text-mauve text-sm rounded-lg
              placeholder-dusty-rose/60 outline-none focus:ring-2 focus:ring-coral/30"
          />
          <button
            onClick={handleAdd}
            disabled={!newItemText.trim()}
            className="cursor-pointer disabled:opacity-40"
          >
            <svg width="28" height="28" viewBox="0 0 28 28" fill="none">
              <circle cx="14" cy="14" r="14" fill={newItemText.trim() ? '#F28482' : '#D4A5A5'} />
              <path d="M14 8v12M8 14h12" stroke="#FFF5EE" strokeWidth="2" strokeLinecap="round" />
            </svg>
          </button>
        </div>

        {/* Anonymous toggle */}
        {anonymousSettings.allowAnonymousLogbook && (
          <button
            className="flex items-center gap-1.5 text-xs cursor-pointer self-start"
            onClick={() => setIsAnonymous(!isAnonymous)}
          >
            <span className={isAnonymous ? 'text-coral' : 'text-dusty-rose'}>
              {isAnonymous ? '🙈' : '👁'}
            </span>
            <span className={isAnonymous ? 'text-coral' : 'text-dusty-rose'}>
              {isAnonymous ? 'Anonymous' : 'Visible'}
            </span>
          </button>
        )}
      </div>

      {/* Items list or empty state */}
      {logbookItems.length === 0 ? (
        <div className="flex-1 flex flex-col items-center justify-center gap-3">
          <svg width="48" height="48" viewBox="0 0 24 24" fill="none" stroke="#D4A5A580" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round">
            <path d="M4 7h7M4 12h7M4 17h7M15 7l2 2 4-4M15 17l2 2 4-4"/>
          </svg>
          <p className="text-sm font-semibold text-mauve">No tasks yet</p>
          <p className="text-xs text-dusty-rose">Add something to track together</p>
        </div>
      ) : (
        <div className="flex-1 overflow-y-auto px-4 pb-4">
          <div className="flex flex-col gap-3 pt-1">
            {logbookItems.map(item => (
              <LogbookItemCard
                key={item.id}
                item={item}
                members={members}
                onToggle={checked => toggleLogbookItem(item.id, checked)}
                onDelete={() => removeLogbookItem(item.id)}
              />
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

function LogbookItemCard({
  item,
  members,
  onToggle,
  onDelete,
}: {
  item: LogbookItem;
  members: Member[];
  onToggle: (checked: boolean) => void;
  onDelete: () => void;
}) {
  const creator = item.createdBy
    ? members.find(m => m.id === item.createdBy)
    : null;

  return (
    <div className="flex items-start gap-3 p-3 bg-surface rounded-lg shadow-[0_2px_4px_rgba(139,115,85,0.06)]">
      <GeometricCheckbox checked={item.isChecked} onChange={onToggle} />

      <div className="flex-1 min-w-0">
        <p
          className={`text-sm leading-snug ${
            item.isChecked
              ? 'text-dusty-rose line-through'
              : 'text-mauve'
          }`}
        >
          {item.text}
        </p>
        <div className="flex items-center gap-2 mt-1 text-[10px] text-dusty-rose/70">
          {item.isAnonymous ? (
            <span>Anonymous</span>
          ) : creator ? (
            <span>{creator.displayName}</span>
          ) : null}
        </div>
      </div>

      {/* Delete button */}
      <button
        onClick={onDelete}
        className="text-dusty-rose/50 hover:text-error transition-colors cursor-pointer flex-shrink-0 mt-0.5"
      >
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
          <path d="M3 6h18M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/>
        </svg>
      </button>
    </div>
  );
}
