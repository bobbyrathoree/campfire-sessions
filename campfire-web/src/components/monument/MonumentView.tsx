import { colors } from '../../theme/colors';

interface MonumentViewProps {
  activityLevel: number; // 0–1
  ttlProgress?: number; // 0–1
  size?: number;
}

export default function MonumentView({
  activityLevel,
  ttlProgress: _ttlProgress,
  size = 140,
}: MonumentViewProps) {
  void _ttlProgress;
  const layerColors = [colors.stone, colors.dustyRose, colors.peach, colors.coral, colors.peach];
  const layerCount = 5;
  const blockW = size * 0.5;
  const blockH = size * 0.12;
  const skewX = size * 0.15;
  const gap = size * 0.04;

  return (
    <div className="relative flex items-center justify-center" style={{ width: size, height: size }}>
      {/* Glow aura */}
      <div
        className="absolute rounded-full blur-xl"
        style={{
          width: size * 0.85,
          height: size * 0.85,
          background: `radial-gradient(circle, ${colors.peach}40 0%, transparent 70%)`,
          opacity: 0.5 + activityLevel * 0.5,
        }}
      />

      {/* Floating animation wrapper */}
      <div
        className="relative"
        style={{
          animation: 'monument-float 3s ease-in-out infinite',
        }}
      >
        <svg
          width={size}
          height={size}
          viewBox={`0 0 ${size} ${size}`}
        >
          {layerColors.map((color, i) => {
            const yBase = size * 0.7 - i * (blockH + gap);
            const width = blockW - i * (blockW * 0.06);
            const xCenter = size / 2;
            const opacity = 0.7 + (i / layerCount) * 0.3;

            // Isometric parallelogram
            const x1 = xCenter - width / 2;
            const x2 = xCenter + width / 2;
            const x3 = x2 + skewX * 0.3;
            const x4 = x1 + skewX * 0.3;

            return (
              <polygon
                key={i}
                points={`${x1},${yBase + blockH} ${x2},${yBase + blockH} ${x3},${yBase} ${x4},${yBase}`}
                fill={color}
                opacity={opacity}
              />
            );
          })}
        </svg>
      </div>

      <style>{`
        @keyframes monument-float {
          0%, 100% { transform: translateY(0px); }
          50% { transform: translateY(-6px); }
        }
      `}</style>
    </div>
  );
}
