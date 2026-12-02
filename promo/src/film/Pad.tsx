import React from 'react';
import {useCurrentFrame} from 'remotion';
import {ink, p, paper, signal} from './kit';

type Props = {
  /** Frame the line drawing starts drawing itself. */
  readonly drawAt?: number;
  /** Parts filled in signal orange: LT RT LB RB A B X Y up down left right view menu LS RS */
  readonly lit?: string[];
  readonly labels?: 'xbox' | 'ps';
  readonly width?: number;
  readonly color?: string;
  readonly style?: React.CSSProperties;
};

const faces = {xbox: {A: 'A', B: 'B', X: 'X', Y: 'Y'}, ps: {A: '✕', B: '○', X: '□', Y: '△'}};

/** A technical line drawing of a controller that draws itself in. */
export const Pad: React.FC<Props> = ({drawAt = -100, lit = [], labels = 'xbox', width = 900, color = ink, style}) => {
  const f = useCurrentFrame();
  const d = (delay: number) => ({pathLength: 1, strokeDasharray: 1, strokeDashoffset: 1 - p(f, drawAt + delay, drawAt + delay + 30)});
  const fill = (k: string) => (lit.includes(k) ? signal : paper);
  const stroke = {stroke: color, strokeWidth: 3, strokeLinejoin: 'round' as const, strokeLinecap: 'round' as const};
  const btn = (k: 'A' | 'B' | 'X' | 'Y', cx: number, cy: number, i: number) => (
    <g key={k} opacity={p(f, drawAt + 30 + i * 3, drawAt + 40 + i * 3)}>
      <circle cx={cx} cy={cy} r={19} fill={fill(k)} {...stroke} />
      <text x={cx} y={cy + 7} textAnchor="middle" fontSize={20} fill={lit.includes(k) ? paper : color} fontFamily="JetBrains Mono, monospace">{faces[labels][k]}</text>
    </g>
  );
  const rr = (k: string, x: number, y: number, w: number, h: number, r: number, delay: number) => (
    <rect key={k} x={x} y={y} width={w} height={h} rx={r} fill={fill(k)} {...stroke} {...d(delay)} />
  );
  return (
    <svg viewBox="-10 0 620 410" width={width} style={{overflow: 'visible', ...style}}>
      {rr('LT', 108, 22, 104, 42, 16, 6)}{rr('RT', 388, 22, 104, 42, 16, 6)}
      {rr('LB', 96, 50, 128, 20, 10, 10)}{rr('RB', 376, 50, 128, 20, 10, 10)}
      <path fill={paper} {...stroke} {...d(0)}
        d="M150 62 H450 C522 62 562 104 574 164 C588 236 600 300 586 342 C571 384 518 392 488 362 C458 332 440 292 400 282 H200 C160 292 142 332 112 362 C82 392 29 384 14 342 C0 300 12 236 26 164 C38 104 78 62 150 62 Z" />
      <g transform="translate(150 178)">
        <path fill={paper} {...stroke} {...d(14)} d="M-14 -46 H14 V-14 H46 V14 H14 V46 H-14 V14 H-46 V-14 H-14 Z" />
        {lit.includes('up') && <rect x={-12} y={-44} width={24} height={30} fill={signal} />}
        {lit.includes('down') && <rect x={-12} y={14} width={24} height={30} fill={signal} />}
        {lit.includes('left') && <rect x={-44} y={-12} width={30} height={24} fill={signal} />}
        {lit.includes('right') && <rect x={14} y={-12} width={30} height={24} fill={signal} />}
      </g>
      {btn('Y', 450, 132, 0)}{btn('X', 406, 176, 1)}{btn('B', 494, 176, 2)}{btn('A', 450, 220, 3)}
      {rr('view', 250, 160, 30, 16, 8, 20)}{rr('menu', 320, 160, 30, 16, 8, 20)}
      {[['LS', 228, 252], ['RS', 372, 252]].map(([k, x, y], i) => (
        <g key={k as string}>
          <circle cx={x as number} cy={y as number} r={38} fill={paper} {...stroke} {...d(18 + i * 3)} />
          <circle cx={x as number} cy={y as number} r={24} fill={fill(k as string)} {...stroke} {...d(22 + i * 3)} />
        </g>
      ))}
    </svg>
  );
};
