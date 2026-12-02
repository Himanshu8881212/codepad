// The "field manual" kit: paper, ink, one signal colour, editorial serif + mono, film grain.
import React from 'react';
import {Easing, interpolate, useCurrentFrame} from 'remotion';
import {loadFont as serifFont} from '@remotion/google-fonts/InstrumentSerif';
import {loadFont as monoFont} from '@remotion/google-fonts/JetBrainsMono';

export const serif = serifFont('normal', {weights: ['400'], subsets: ['latin']}).fontFamily;
serifFont('italic', {weights: ['400'], subsets: ['latin']});
export const mono = monoFont('normal', {weights: ['400', '500'], subsets: ['latin']}).fontFamily;

export const paper = '#EDE9E1';
export const ink = '#151412';
export const signal = '#FF4A12';
export const dim = 'rgba(21,20,18,0.55)';

// One easing for the whole film: fast out, long settle.
export const ease = Easing.bezier(0.2, 0.9, 0.1, 1);
export const p = (f: number, a: number, b: number) =>
  interpolate(f, [a, b], [0, 1], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: ease});

/** A line of type that rises out of its own baseline (masked), the way print titles are cut in. */
export const Rise: React.FC<{readonly at: number; readonly children: React.ReactNode; readonly style?: React.CSSProperties}> = ({at, children, style}) => {
  const f = useCurrentFrame();
  return (
    <div style={{overflow: 'hidden', paddingBottom: '0.08em', ...style}}>
      <div style={{translate: `0px ${(1 - p(f, at, at + 16)) * 110}%`}}>{children}</div>
    </div>
  );
};

/** Animated film grain (seed changes every 2 frames) plus a soft vignette. */
export const Grain: React.FC<{readonly dark?: boolean}> = ({dark}) => {
  const f = useCurrentFrame();
  return (
    <>
      <svg style={{position: 'absolute', inset: 0, width: '100%', height: '100%', mixBlendMode: dark ? 'screen' : 'multiply', opacity: dark ? 0.09 : 0.16, pointerEvents: 'none'}}>
        <filter id="grain"><feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves="2" seed={Math.floor(f / 2) % 24} stitchTiles="stitch" /><feColorMatrix type="saturate" values="0" /></filter>
        <rect width="100%" height="100%" filter="url(#grain)" />
      </svg>
      <div style={{position: 'absolute', inset: 0, background: 'radial-gradient(ellipse at center, transparent 55%, rgba(0,0,0,0.22) 100%)', pointerEvents: 'none'}} />
    </>
  );
};

/** Running header and footer, like a printed manual. */
export const Folio: React.FC<{readonly fig: string; readonly title: string; readonly dark?: boolean}> = ({fig, title, dark}) => {
  const c = dark ? 'rgba(237,233,225,0.55)' : dim;
  const rule = dark ? 'rgba(237,233,225,0.18)' : 'rgba(21,20,18,0.18)';
  const row: React.CSSProperties = {position: 'absolute', left: 96, right: 96, display: 'flex', justifyContent: 'space-between', fontFamily: mono, fontSize: 20, letterSpacing: 2, color: c, textTransform: 'uppercase'};
  return (
    <>
      <div style={{...row, top: 56, paddingBottom: 18, borderBottom: `1.5px solid ${rule}`}}><span>CodePad — Field manual</span><span>{title}</span></div>
      <div style={{...row, bottom: 52}}><span>{fig}</span><span>github.com/Himanshu8881212/codepad</span></div>
    </>
  );
};
