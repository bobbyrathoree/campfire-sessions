import { useState, useRef, useCallback, useEffect } from 'react';
import { useFireContext } from '../hooks/useFireViewModel';
import SparkBubble from '../components/sparks/SparkBubble';
import { MAX_LENGTH } from '../core/features/sparks';

interface SparkPos {
  baseX: number;
  baseY: number;
}

export default function SparksView() {
  const { activeSparks, addSpark } = useFireContext();

  const [sparkText, setSparkText] = useState('');
  const [showingInput, setShowingInput] = useState(false);
  const containerRef = useRef<HTMLDivElement>(null);
  const positionsRef = useRef<Map<string, SparkPos>>(new Map());
  const inputRef = useRef<HTMLInputElement>(null);

  const containerHeight = containerRef.current?.clientHeight ?? 500;
  const containerWidth = containerRef.current?.clientWidth ?? 350;

  // Generate stable position for each spark
  const getPosition = useCallback((sparkId: string): SparkPos => {
    const existing = positionsRef.current.get(sparkId);
    if (existing) return existing;

    const pos: SparkPos = {
      baseX: containerWidth * 0.15 + Math.random() * containerWidth * 0.7,
      baseY: containerHeight * 0.7 + (Math.random() - 0.5) * 60,
    };
    positionsRef.current.set(sparkId, pos);
    return pos;
  }, [containerWidth, containerHeight]);

  const handleSubmit = () => {
    const text = sparkText.trim();
    if (!text) return;
    addSpark(text);
    setSparkText('');
    setShowingInput(false);
  };

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === 'Enter') {
      e.preventDefault();
      handleSubmit();
    }
  };

  useEffect(() => {
    if (showingInput && inputRef.current) {
      inputRef.current.focus();
    }
  }, [showingInput]);

  return (
    <div className="flex-1 flex flex-col relative bg-cream overflow-hidden" ref={containerRef}>
      {/* Floating sparks field */}
      <div className="flex-1 relative">
        {activeSparks.map(spark => {
          const pos = getPosition(spark.id);
          return (
            <SparkBubble
              key={spark.id}
              spark={spark}
              containerHeight={containerHeight}
              baseX={pos.baseX}
              baseY={pos.baseY}
            />
          );
        })}

        {/* Empty state */}
        {activeSparks.length === 0 && !showingInput && (
          <div className="absolute inset-0 flex flex-col items-center justify-center gap-4 px-8 pointer-events-none">
            <span className="text-5xl text-dusty-rose/40">&#10024;</span>
            <p className="text-base font-semibold text-mauve">No sparks yet</p>
            <p className="text-sm text-dusty-rose text-center">
              Share anonymous thoughts that float away
            </p>
          </div>
        )}
      </div>

      {/* Bottom input area */}
      <div className="px-4 pb-4">
        {showingInput ? (
          <div className="flex flex-col gap-2">
            {/* Anonymous notice */}
            <div className="flex items-center gap-1.5 text-xs text-dusty-rose self-center">
              <span>&#128065;&#65039;&#8205;&#128488;&#65039;</span>
              <span>Sparks are always anonymous</span>
            </div>

            {/* Input bubble */}
            <div className="flex items-center gap-2 px-4 py-3 bg-spark-color rounded-full shadow-[0_4px_8px_rgba(139,115,85,0.1)]">
              <input
                ref={inputRef}
                type="text"
                value={sparkText}
                onChange={e => {
                  if (e.target.value.length <= MAX_LENGTH) {
                    setSparkText(e.target.value);
                  }
                }}
                onKeyDown={handleKeyDown}
                placeholder="Share a thought..."
                className="flex-1 bg-transparent text-mauve text-sm outline-none placeholder-dusty-rose/50"
              />
              {sparkText.trim() && (
                <button
                  onClick={handleSubmit}
                  className="cursor-pointer"
                >
                  <svg width="28" height="28" viewBox="0 0 28 28" fill="none">
                    <circle cx="14" cy="14" r="14" fill="#F28482" />
                    <path d="M14 8v12M8 14l6-6 6 6" stroke="#FFF5EE" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
                  </svg>
                </button>
              )}
            </div>

            {/* Char counter */}
            {sparkText && (
              <div className="flex justify-end px-2">
                <span className={`text-[10px] ${
                  sparkText.length > MAX_LENGTH - 20 ? 'text-coral' : 'text-dusty-rose'
                }`}>
                  {sparkText.length}/{MAX_LENGTH}
                </span>
              </div>
            )}
          </div>
        ) : (
          <div className="flex justify-center">
            <button
              className="flex items-center gap-2 px-6 py-3 bg-coral text-cream text-sm font-semibold
                rounded-full shadow-[0_4px_8px_rgba(242,132,130,0.3)] cursor-pointer
                hover:scale-[1.02] active:scale-[0.98] transition-transform"
              onClick={() => setShowingInput(true)}
            >
              <span>&#10024;</span>
              <span>Share a spark</span>
            </button>
          </div>
        )}
      </div>
    </div>
  );
}
