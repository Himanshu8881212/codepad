import {Interactive, useCurrentFrame, useVideoConfig, interpolate} from 'remotion';
import {Controller} from '../ui/Controller';
import {enter, font, gradientText, ramp} from '../ui/theme';

const HookInner = () => {
  const f = useCurrentFrame(); const {durationInFrames: d} = useVideoConfig();
  const float = Math.sin(f / 18) * 10;
  return (
    <div style={{scale: `${1 + 0.035 * f / d}`, display: 'flex', flexDirection: 'column', alignItems: 'center', fontFamily: font}}>
      <div style={{fontSize: 150, fontWeight: 800, letterSpacing: -5, color: 'white', lineHeight: 1, position: 'relative', overflow: 'hidden', padding: '10px 20px 28px', ...enter(f, 4, d)}}>
        Coding, but make it <span style={{...gradientText}}>play.</span>
        <div style={{position: 'absolute', inset: 0, background: 'linear-gradient(100deg, transparent 40%, rgba(255,255,255,0.55) 50%, transparent 60%)', mixBlendMode: 'overlay', translate: `${-1400 + 2800 * ramp(f, 14, 50)}px 0px`}} />
      </div>
      <div style={{fontSize: 46, color: 'rgba(255,255,255,0.65)', marginTop: 28, ...enter(f, 22, d)}}>
        Drive AI coding agents from a game controller.
      </div>
      <Controller width={760} lit={f > 60 ? ['A'] : []} style={{marginTop: 70, translate: `0px ${float + (1 - ramp(f, 14, 50)) * 300}px`,
        opacity: ramp(f, 14, 40) * interpolate(f, [d - 12, d], [1, 0], {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'}), rotate: `${(1 - ramp(f, 14, 50)) * -8}deg`}} />
    </div>
  );
};
export const Hook = Interactive.create({Component: HookInner, layout: 'absolute-fill', schema: {...Interactive.backgroundSchema}});
