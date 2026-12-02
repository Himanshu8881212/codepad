import {Easing, interpolate} from 'remotion';

export const font = '-apple-system, "SF Pro Display", "Helvetica Neue", sans-serif';
export const mono = '"SF Mono", Menlo, monospace';
export const accent = 'linear-gradient(100deg, #5EEAD4 0%, #38BDF8 45%, #818CF8 100%)';
export const cyan = '#38BDF8';
export const out = Easing.bezier(0.16, 1, 0.3, 1);

/** 0→1 between two frames, eased. */
export const ramp = (frame: number, start: number, end: number) =>
  interpolate(frame, [start, end], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: out});

/** Fade + rise in at `start`, fade out over the last `outFor` frames before `end`. */
export const enter = (frame: number, start: number, end?: number, rise = 40) => {
  const i = ramp(frame, start, start + 18);
  const o = end === undefined ? 1 : 1 - ramp(frame, end - 12, end);
  return {opacity: i * o, translate: `0px ${(1 - i) * rise}px`, filter: `blur(${(1 - i) * 10}px)`};
};

export const gradientText: React.CSSProperties = {
  backgroundImage: accent, WebkitBackgroundClip: 'text', backgroundClip: 'text', color: 'transparent',
};

export const glass: React.CSSProperties = {
  background: 'linear-gradient(160deg, rgba(255,255,255,0.13), rgba(255,255,255,0.04))',
  border: '1.5px solid rgba(255,255,255,0.16)',
  boxShadow: '0 30px 80px rgba(0,0,0,0.45), inset 0 1px 0 rgba(255,255,255,0.25)',
  backdropFilter: 'blur(30px)',
  borderRadius: 32,
};
