import {AbsoluteFill, useCurrentFrame} from 'remotion';

/** Deep navy backdrop with slow drifting colour glows and a faint grid. */
export const Aurora = () => {
  const f = useCurrentFrame();
  const blob = (x: number, y: number, size: number, color: string, speed: number, phase: number) => (
    <div style={{
      position: 'absolute', width: size, height: size, borderRadius: '50%', background: color, filter: 'blur(140px)', opacity: 0.55,
      left: x + Math.sin(f * speed + phase) * 160, top: y + Math.cos(f * speed * 0.8 + phase) * 110,
    }} />
  );
  return (
    <AbsoluteFill style={{background: 'radial-gradient(ellipse at 50% 30%, #1A1D3A 0%, #0A0B18 60%, #05060D 100%)', overflow: 'hidden'}}>
      {blob(-200, -150, 900, '#2563EB', 0.012, 0)}
      {blob(1200, 300, 800, '#7C3AED', 0.01, 2)}
      {blob(500, 700, 900, '#0EA5E9', 0.009, 4)}
      <AbsoluteFill style={{
        backgroundImage: 'linear-gradient(rgba(255,255,255,0.035) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,0.035) 1px, transparent 1px)',
        backgroundSize: '80px 80px', maskImage: 'radial-gradient(ellipse at center, black 30%, transparent 75%)',
      }} />
    </AbsoluteFill>
  );
};
