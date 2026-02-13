import { useState } from 'react';
import { useFireContext } from '../hooks/useFireViewModel';
import Sheet from '../components/ui/Sheet';
import MonumentButton from '../components/ui/MonumentButton';
import type { Poll } from '../core/features/polls';
import { pollVoteCounts, pollTotalVotes } from '../core/features/polls';
import type { Member } from '../core/models/member';

export default function ShowOfHandsView() {
  const { allPolls, members, anonymousSettings, defaultAnonymous } = useFireContext();
  const [showingCreatePoll, setShowingCreatePoll] = useState(false);

  const activePolls = allPolls.filter(p => !p.isClosed);
  const closedPolls = allPolls.filter(p => p.isClosed);

  return (
    <div className="flex-1 flex flex-col bg-cream relative overflow-hidden">
      {allPolls.length === 0 ? (
        /* Empty state */
        <div className="flex-1 flex flex-col items-center justify-center gap-3">
          <svg width="48" height="48" viewBox="0 0 24 24" fill="none" stroke="#D4A5A580" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round">
            <path d="M18 9V5a2 2 0 0 0-4 0V9M14 9V3a2 2 0 0 0-4 0v6M10 9V5a2 2 0 0 0-4 0v9c0 4 3 7 7 7h1c4 0 7-3 7-7v-3a2 2 0 0 0-4 0v2"/>
          </svg>
          <p className="text-sm font-semibold text-mauve">No polls yet</p>
          <p className="text-xs text-dusty-rose">Create a poll to get quick feedback</p>
        </div>
      ) : (
        /* Polls list */
        <div className="flex-1 overflow-y-auto px-4 py-3 pb-20">
          {activePolls.length > 0 && (
            <div className="mb-4">
              <p className="text-xs text-dusty-rose mb-2 mt-2">Active Polls</p>
              <div className="flex flex-col gap-3">
                {activePolls.map(poll => (
                  <PollCard key={poll.id} poll={poll} members={members} isActive />
                ))}
              </div>
            </div>
          )}

          {closedPolls.length > 0 && (
            <div>
              <p className="text-xs text-dusty-rose mb-2 mt-2">Past Polls</p>
              <div className="flex flex-col gap-3">
                {closedPolls.map(poll => (
                  <PollCard key={poll.id} poll={poll} members={members} isActive={false} />
                ))}
              </div>
            </div>
          )}
        </div>
      )}

      {/* Hexagonal FAB */}
      <div className="absolute bottom-4 right-4">
        <button
          className="relative w-13 h-13 flex items-center justify-center cursor-pointer"
          onClick={() => setShowingCreatePoll(true)}
        >
          <svg width="52" height="52" viewBox="0 0 52 52">
            <polygon
              points="26,2 48,14 48,38 26,50 4,38 4,14"
              fill="#F28482"
              filter="drop-shadow(0 4px 8px rgba(242,132,130,0.4))"
            />
          </svg>
          <span className="absolute text-cream font-bold text-xl">+</span>
        </button>
      </div>

      {/* Create Poll Sheet */}
      <Sheet
        isOpen={showingCreatePoll}
        onClose={() => setShowingCreatePoll(false)}
        title="New Poll"
      >
        <CreatePollForm
          onClose={() => setShowingCreatePoll(false)}
          anonymousSettings={anonymousSettings}
          defaultAnonymous={defaultAnonymous}
        />
      </Sheet>
    </div>
  );
}

function PollCard({
  poll,
  members,
  isActive,
}: {
  poll: Poll;
  members: Member[];
  isActive: boolean;
}) {
  const { submitVote, closePoll, hasVotedOnPoll, getMyVote, localMemberID } = useFireContext();

  const voted = hasVotedOnPoll(poll.id);
  const myVote = getMyVote(poll.id);
  const voteCounts = pollVoteCounts(poll);
  const totalVotes = pollTotalVotes(poll);
  const maxVotes = Math.max(...voteCounts, 0);
  const showResults = voted || poll.isClosed;

  const creator = poll.createdBy
    ? members.find(m => m.id === poll.createdBy)
    : null;

  return (
    <div
      className={`p-3 bg-surface rounded-2xl shadow-[0_2px_4px_rgba(139,115,85,0.06)] ${
        poll.isClosed ? 'opacity-80' : ''
      }`}
    >
      {/* Header */}
      <div className="flex items-start justify-between mb-2">
        <div>
          <p className="text-sm font-semibold text-mauve">{poll.question}</p>
          {poll.isAnonymous ? (
            <p className="text-[10px] text-dusty-rose/70 mt-0.5">Anonymous poll</p>
          ) : creator ? (
            <p className="text-[10px] text-dusty-rose/70 mt-0.5">by {creator.displayName}</p>
          ) : null}
        </div>
        {!poll.isClosed && (
          <span className="text-xs text-dusty-rose">
            {totalVotes} vote{totalVotes === 1 ? '' : 's'}
          </span>
        )}
      </div>

      {/* Anonymous voting indicator */}
      {poll.hasAnonymousVoting && !poll.isClosed && (
        <p className="text-[10px] text-coral/80 mb-2">Votes are anonymous</p>
      )}

      {/* Options */}
      <div className="flex flex-col gap-1.5">
        {poll.options.map((option, index) => {
          const votes = voteCounts[index];
          const pct = totalVotes > 0 ? votes / totalVotes : 0;
          const isWinner = poll.isClosed && votes === maxVotes && maxVotes > 0;
          const isMyVote = myVote === index;
          const canVote = isActive && !voted;

          return (
            <button
              key={index}
              onClick={() => canVote && submitVote(poll.id, index)}
              disabled={!canVote}
              className={`relative flex items-center min-h-[40px] px-3 py-2 rounded
                bg-cream border transition-all
                ${canVote ? 'border-stone cursor-pointer hover:border-coral/40' : 'border-transparent cursor-default'}
              `}
            >
              {/* Progress bar */}
              {showResults && (
                <div
                  className={`absolute inset-0 rounded transition-all duration-500 ${
                    isWinner ? 'bg-coral/20' : 'bg-stone/50'
                  }`}
                  style={{ width: `${pct * 100}%` }}
                />
              )}

              {/* Content */}
              <div className="relative flex items-center gap-2 flex-1">
                {/* Vote indicator */}
                {isMyVote ? (
                  <div className="w-5 h-5 rounded bg-coral flex items-center justify-center flex-shrink-0">
                    <svg width="10" height="10" viewBox="0 0 24 24" fill="none" stroke="#FFF5EE" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round">
                      <path d="M20 6L9 17l-5-5" />
                    </svg>
                  </div>
                ) : canVote ? (
                  <div className="w-5 h-5 rounded border-2 border-stone flex-shrink-0" />
                ) : null}

                <span className={`text-sm ${isWinner ? 'text-coral font-medium' : 'text-mauve'}`}>
                  {option}
                </span>
              </div>

              {showResults && (
                <span className="relative text-xs text-dusty-rose ml-2">
                  {Math.round(pct * 100)}%
                </span>
              )}
            </button>
          );
        })}
      </div>

      {/* Footer */}
      <div className="flex items-center justify-between mt-2">
        <span className="text-[10px] text-dusty-rose">
          {poll.isClosed ? 'Closed' : ''}
        </span>
        {!poll.isClosed && poll.createdBy === localMemberID && (
          <button
            className="text-xs text-coral cursor-pointer"
            onClick={() => closePoll(poll.id)}
          >
            Close Poll
          </button>
        )}
      </div>
    </div>
  );
}

function CreatePollForm({
  onClose,
  anonymousSettings,
  defaultAnonymous,
}: {
  onClose: () => void;
  anonymousSettings: { allowAnonymousPolls: boolean; allowAnonymousVoting: boolean };
  defaultAnonymous: boolean;
}) {
  const { createNewPoll } = useFireContext();

  const [question, setQuestion] = useState('');
  const [options, setOptions] = useState(['', '']);
  const [isAnonymous, setIsAnonymous] = useState(defaultAnonymous);
  const [hasAnonymousVoting, setHasAnonymousVoting] = useState(defaultAnonymous);

  const validOptions = options.filter(o => o.trim());
  const isValid = question.trim() && validOptions.length >= 2;

  const handleCreate = () => {
    if (!isValid) return;
    createNewPoll(
      question.trim(),
      validOptions.map(o => o.trim()),
      isAnonymous,
      hasAnonymousVoting,
    );
    onClose();
  };

  return (
    <div className="flex flex-col gap-5">
      {/* Question */}
      <div>
        <label className="block text-sm font-semibold text-mauve mb-2">Question</label>
        <input
          type="text"
          value={question}
          onChange={e => setQuestion(e.target.value)}
          placeholder="What should we decide?"
          className="w-full px-3 py-2.5 bg-surface text-mauve text-sm rounded-lg
            placeholder-dusty-rose/60 outline-none focus:ring-2 focus:ring-coral/30"
        />
      </div>

      {/* Options */}
      <div>
        <label className="block text-sm font-semibold text-mauve mb-2">Options</label>
        <div className="flex flex-col gap-2">
          {options.map((opt, i) => (
            <div key={i} className="flex items-center gap-2">
              <input
                type="text"
                value={opt}
                onChange={e => {
                  const next = [...options];
                  next[i] = e.target.value;
                  setOptions(next);
                }}
                placeholder={`Option ${i + 1}`}
                className="flex-1 px-3 py-2.5 bg-surface text-mauve text-sm rounded-lg
                  placeholder-dusty-rose/60 outline-none focus:ring-2 focus:ring-coral/30"
              />
              {options.length > 2 && (
                <button
                  className="text-dusty-rose cursor-pointer"
                  onClick={() => setOptions(options.filter((_, j) => j !== i))}
                >
                  <svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor">
                    <path d="M12 2C6.47 2 2 6.47 2 12s4.47 10 10 10 10-4.47 10-10S17.53 2 12 2zm5 13.59L15.59 17 12 13.41 8.41 17 7 15.59 10.59 12 7 8.41 8.41 7 12 10.59 15.59 7 17 8.41 13.41 12 17 15.59z"/>
                  </svg>
                </button>
              )}
            </div>
          ))}

          {options.length < 5 && (
            <button
              className="flex items-center gap-1.5 text-sm text-coral cursor-pointer self-start mt-1"
              onClick={() => setOptions([...options, ''])}
            >
              <span>+</span>
              <span>Add Option</span>
            </button>
          )}
        </div>
      </div>

      {/* Anonymous toggles */}
      {anonymousSettings.allowAnonymousPolls && (
        <div className="flex flex-col gap-3">
          <label className="flex items-center gap-3 cursor-pointer">
            <input
              type="checkbox"
              checked={isAnonymous}
              onChange={e => setIsAnonymous(e.target.checked)}
              className="accent-coral w-4 h-4"
            />
            <span className="text-sm text-mauve">Anonymous poll</span>
          </label>

          {anonymousSettings.allowAnonymousVoting && (
            <label className="flex items-center gap-3 cursor-pointer">
              <input
                type="checkbox"
                checked={hasAnonymousVoting}
                onChange={e => setHasAnonymousVoting(e.target.checked)}
                className="accent-coral w-4 h-4"
              />
              <span className="text-sm text-mauve">Anonymous voting</span>
            </label>
          )}
        </div>
      )}

      {/* Create button */}
      <div className="flex justify-center pt-2">
        <MonumentButton
          label="Create Poll"
          onClick={handleCreate}
          disabled={!isValid}
        />
      </div>
    </div>
  );
}
