import type { ReactNode } from 'react';
import { colors } from '../../theme/colors';

interface TTLDecayRingProps {
  progress: number; // 0–1
  size: number;
  lineWidth?: number;
  className?: string;
  children?: ReactNode;
}

function hexVertices(cx: number, cy: number, r: number): [number, number][] {
  const pts: [number, number][] = [];
  for (let i = 0; i < 6; i++) {
    const angle = (Math.PI / 3) * i - Math.PI / 2;
    pts.push([cx + r * Math.cos(angle), cy + r * Math.sin(angle)]);
  }
  return pts;
}

function hexPerimeter(r: number): number {
  // Each side is r, 6 sides
  return 6 * r;
}

export default function TTLDecayRing({
  progress,
  size,
  lineWidth = 6,
  className,
  children,
}: TTLDecayRingProps) {
  const half = size / 2;
  const r = half - lineWidth;
  const pts = hexVertices(half, half, r);
  const perim = hexPerimeter(r);

  // Determine color based on progress
  let strokeColor: string;
  if (progress < 0.5) {
    strokeColor = colors.coral;
  } else if (progress < 0.8) {
    strokeColor = colors.dustyRose;
  } else {
    strokeColor = colors.mauve;
  }

  // Build path string for the hexagon
  const pathD = pts.map((p, i) => `${i === 0 ? 'M' : 'L'}${p[0]},${p[1]}`).join(' ') + ' Z';

  // The foreground ring trims from the end based on progress
  const dashLen = perim * (1 - progress);
  const gapLen = perim;

  return (
    <div className={`relative inline-flex items-center justify-center ${className ?? ''}`} style={{ width: size, height: size }}>
      <svg width={size} height={size} className="absolute inset-0">
        {/* Background hex */}
        <path
          d={pathD}
          fill="none"
          stroke={colors.stone}
          strokeWidth={lineWidth}
          strokeLinejoin="round"
          opacity={0.3}
        />
        {/* Foreground hex with progress */}
        <path
          d={pathD}
          fill="none"
          stroke={strokeColor}
          strokeWidth={lineWidth}
          strokeLinejoin="round"
          strokeDasharray={`${dashLen} ${gapLen}`}
          strokeDashoffset={0}
          style={{ transition: 'stroke-dasharray 1s ease, stroke 0.5s ease' }}
        />
      </svg>
      {children && (
        <div className="relative z-10 flex flex-col items-center justify-center">
          {children}
        </div>
      )}
    </div>
  );
}
