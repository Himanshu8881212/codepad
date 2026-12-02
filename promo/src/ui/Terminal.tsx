import React from 'react';
import {glass, mono} from './theme';

/** A macOS-style glass terminal window. */
export const Terminal: React.FC<{readonly title: string; readonly children: React.ReactNode; readonly style?: React.CSSProperties; readonly width?: number}> =
  ({title, children, style, width = 820}) => (
    <div style={{...glass, width, padding: 0, overflow: 'hidden', ...style}}>
      <div style={{display: 'flex', alignItems: 'center', gap: 10, padding: '20px 26px', borderBottom: '1px solid rgba(255,255,255,0.08)'}}>
        {['#FF5F57', '#FEBC2E', '#28C840'].map((c) => <div key={c} style={{width: 15, height: 15, borderRadius: 8, background: c}} />)}
        <div style={{flex: 1, textAlign: 'center', color: 'rgba(255,255,255,0.55)', fontSize: 20, fontFamily: mono, marginRight: 60}}>{title}</div>
      </div>
      <div style={{padding: '28px 34px 34px', fontFamily: mono, fontSize: 28, lineHeight: 1.6, color: '#E2E8F0', minHeight: 260}}>{children}</div>
    </div>
  );

/** Text that types itself between frames `start` and `end`. */
export const typed = (text: string, frame: number, start: number, end: number) => {
  const n = Math.round(Math.max(0, Math.min(1, (frame - start) / (end - start))) * text.length);
  return text.slice(0, n);
};

export const Caret: React.FC<{readonly frame: number}> = ({frame}) => (
  <span style={{display: 'inline-block', width: 14, height: 32, marginLeft: 3, verticalAlign: -5, background: '#38BDF8', opacity: Math.floor(frame / 15) % 2 ? 0.2 : 1}} />
);
