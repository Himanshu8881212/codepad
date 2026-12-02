import React from 'react';

export type Pad = 'xbox' | 'ps';
type Props = {
  /** Buttons glowing now: LT RT LB RB A B X Y up down left right view menu LS RS */
  readonly lit?: string[];
  readonly pad?: Pad;
  readonly width?: number;
  readonly style?: React.CSSProperties;
};

const face = {
  xbox: {A: ['A', '#4ADE80'], B: ['B', '#F87171'], X: ['X', '#60A5FA'], Y: ['Y', '#FACC15']},
  ps: {A: ['✕', '#93C5FD'], B: ['○', '#FCA5A5'], X: ['□', '#F9A8D4'], Y: ['△', '#5EEAD4']},
} as const;

/** A clean, glassy game controller drawn in SVG. */
export const Controller: React.FC<Props> = ({lit = [], pad = 'xbox', width = 900, style}) => {
  const on = (k: string) => lit.includes(k);
  const glow = (k: string) => (on(k) ? {filter: 'drop-shadow(0 0 14px #38BDF8) drop-shadow(0 0 30px #38BDF8)'} : {});
  const fill = (k: string, base = '#2A2F45') => (on(k) ? 'url(#lit)' : base);
  const btn = (k: 'A' | 'B' | 'X' | 'Y', cx: number, cy: number) => {
    const [label, color] = face[pad][k];
    return (
      <g style={glow(k)}>
        <circle cx={cx} cy={cy} r={21} fill={fill(k, '#1E2236')} stroke="rgba(255,255,255,0.18)" strokeWidth={1.5} />
        <text x={cx} y={cy + 8} textAnchor="middle" fontSize={22} fontWeight={700} fill={on(k) ? '#fff' : color}
          fontFamily='-apple-system, "SF Pro Display", sans-serif'>{label}</text>
      </g>
    );
  };
  return (
    <svg viewBox="0 0 600 400" width={width} style={{overflow: 'visible', ...style}}>
      <defs>
        <linearGradient id="shell" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#F8FAFF" /><stop offset="0.55" stopColor="#DDE3F0" /><stop offset="1" stopColor="#B9C1D6" />
        </linearGradient>
        <linearGradient id="lit" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stopColor="#5EEAD4" /><stop offset="0.5" stopColor="#38BDF8" /><stop offset="1" stopColor="#818CF8" />
        </linearGradient>
        <filter id="shadow" x="-20%" y="-20%" width="140%" height="160%">
          <feDropShadow dx="0" dy="24" stdDeviation="22" floodColor="#000" floodOpacity="0.55" />
        </filter>
      </defs>
      {/* triggers and bumpers */}
      <rect x={105} y={22} width={110} height={44} rx={18} fill={fill('LT', '#9AA3BC')} style={glow('LT')} />
      <rect x={385} y={22} width={110} height={44} rx={18} fill={fill('RT', '#9AA3BC')} style={glow('RT')} />
      <rect x={95} y={50} width={130} height={22} rx={11} fill={fill('LB', '#C3CADB')} style={glow('LB')} />
      <rect x={375} y={50} width={130} height={22} rx={11} fill={fill('RB', '#C3CADB')} style={glow('RB')} />
      {/* shell */}
      <path filter="url(#shadow)" fill="url(#shell)"
        d="M150 62 H450 C522 62 562 104 574 164 C588 236 600 300 586 342 C571 384 518 392 488 362 C458 332 440 292 400 282 H200 C160 292 142 332 112 362 C82 392 29 384 14 342 C0 300 12 236 26 164 C38 104 78 62 150 62 Z" />
      {/* d-pad */}
      <g transform="translate(150 178)">
        <rect x={-15} y={-46} width={30} height={92} rx={8} fill="#2A2F45" />
        <rect x={-46} y={-15} width={92} height={30} rx={8} fill="#2A2F45" />
        <rect x={-15} y={-46} width={30} height={34} rx={8} fill={fill('up')} style={glow('up')} />
        <rect x={-15} y={12} width={30} height={34} rx={8} fill={fill('down')} style={glow('down')} />
        <rect x={-46} y={-15} width={34} height={30} rx={8} fill={fill('left')} style={glow('left')} />
        <rect x={12} y={-15} width={34} height={30} rx={8} fill={fill('right')} style={glow('right')} />
      </g>
      {/* face buttons */}
      {btn('Y', 450, 132)}{btn('X', 406, 176)}{btn('B', 494, 176)}{btn('A', 450, 220)}
      {/* view / menu */}
      <rect x={250} y={160} width={30} height={16} rx={8} fill={fill('view', '#3A4058')} style={glow('view')} />
      <rect x={320} y={160} width={30} height={16} rx={8} fill={fill('menu', '#3A4058')} style={glow('menu')} />
      {/* sticks */}
      {[['LS', 228, 252], ['RS', 372, 252]].map(([k, x, y]) => (
        <g key={k as string} style={glow(k as string)}>
          <circle cx={x as number} cy={y as number} r={40} fill="#1E2236" />
          <circle cx={x as number} cy={y as number} r={29} fill={fill(k as string, '#353B55')} stroke="rgba(255,255,255,0.12)" strokeWidth={2} />
        </g>
      ))}
    </svg>
  );
};
