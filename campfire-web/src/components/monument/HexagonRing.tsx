interface HexagonRingProps {
  size: number;
  lineWidth?: number;
  className?: string;
}

function hexPoints(cx: number, cy: number, r: number): string {
  const pts: string[] = [];
  for (let i = 0; i < 6; i++) {
    const angle = (Math.PI / 3) * i - Math.PI / 2;
    pts.push(`${cx + r * Math.cos(angle)},${cy + r * Math.sin(angle)}`);
  }
  return pts.join(' ');
}

export default function HexagonRing({ size, lineWidth = 3, className }: HexagonRingProps) {
  const half = size / 2;
  const r = half - lineWidth;

  return (
    <svg width={size} height={size} className={className}>
      <polygon
        points={hexPoints(half, half, r)}
        fill="none"
        stroke="currentColor"
        strokeWidth={lineWidth}
        strokeLinejoin="round"
      />
    </svg>
  );
}

export { hexPoints };
