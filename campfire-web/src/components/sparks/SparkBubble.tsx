import { colors } from '../../theme/colors';
import type { Spark } from '../../core/features/sparks';
import { sparkLifetimeProgress } from '../../core/features/sparks';

interface SparkBubbleProps {
  spark: Spark;
  containerHeight: number;
  baseX: number;
  baseY: number;
}

export default function SparkBubble({ spark, containerHeight, baseX, baseY }: SparkBubbleProps) {
  const progress = sparkLifetimeProgress(spark);

  // Float upward + sine wave drift
  const yOffset = progress * containerHeight * 0.6;
  const xDrift = Math.sin(progress * Math.PI * 4) * 20;

  // Opacity: fade in 0–10%, hold, fade out 70–100%
  let opacity: number;
  if (progress < 0.1) {
    opacity = progress * 10;
  } else if (progress > 0.7) {
    opacity = (1.0 - progress) / 0.3;
  } else {
    opacity = 1.0;
  }

  // Scale
  let scale: number;
  if (progress < 0.1) {
    scale = 0.8 + progress * 2;
  } else if (progress > 0.85) {
    scale = 1.0 - (progress - 0.85) * 1.5;
  } else {
    scale = 1.0;
  }

  return (
    <div
      className="absolute pointer-events-none"
      style={{
        left: baseX + xDrift,
        top: baseY - yOffset,
        opacity: Math.max(0, opacity),
        transform: `translate(-50%, -50%) scale(${Math.max(0.3, scale)})`,
        transition: 'left 0.5s ease, top 0.5s ease',
      }}
    >
      <div
        className="px-4 py-3 rounded-full shadow-md max-w-[200px] text-sm"
        style={{
          backgroundColor: colors.sparkColor,
          color: colors.mauve,
          boxShadow: `0 2px 8px ${colors.peach}4D`,
        }}
      >
        {spark.text}
      </div>
    </div>
  );
}
