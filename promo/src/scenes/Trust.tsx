import {Interactive, useCurrentFrame, useVideoConfig} from 'remotion';
import {Controller} from '../ui/Controller';
import {enter, font, glass, gradientText, ramp} from '../ui/theme';

const TrustInner = () => {
  const f = useCurrentFrame(); const {durationInFrames: d} = useVideoConfig();
  const ps = Math.floor(f / 24) % 2 === 1;
  return (
    <div style={{scale: `${1 + 0.035 * f / d}`, display: 'flex', alignItems: 'center', gap: 110, fontFamily: font}}>
      <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', ...enter(f, 0, d)}}>
        <Controller width={620} pad={ps ? 'ps' : 'xbox'} lit={['A', 'B', 'X', 'Y']} />
        <div style={{fontSize: 56, fontWeight: 750, color: 'white', marginTop: 34}}>
          <span style={{opacity: ps ? 0.4 : 1}}>Xbox</span> <span style={{opacity: 0.4}}>&amp;</span> <span style={{opacity: ps ? 1 : 0.4}}>PlayStation</span>
        </div>
      </div>
      <div style={{display: 'flex', flexDirection: 'column', gap: 26, width: 780}}>
        <div style={{fontSize: 96, fontWeight: 800, letterSpacing: -3, color: 'white', lineHeight: 1.03, ...enter(f, 10, d)}}>
          Your voice <span style={gradientText}>never leaves your Mac.</span>
        </div>
        <div style={{display: 'flex', gap: 18, flexWrap: 'wrap', marginTop: 20}}>
          {['No cloud', 'No account', 'No telemetry', '~10 ms', 'Neural Engine'].map((t, i) => (
            <div key={t} style={{...glass, borderRadius: 40, padding: '18px 34px', fontSize: 36, fontWeight: 600, color: 'white', ...enter(f, 26 + i * 6, d, 30),
              scale: `${0.9 + 0.1 * ramp(f, 26 + i * 6, 40 + i * 6)}`}}>{t}</div>
          ))}
        </div>
      </div>
    </div>
  );
};
export const Trust = Interactive.create({Component: TrustInner, layout: 'absolute-fill', schema: {...Interactive.backgroundSchema}});
