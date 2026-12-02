import {Interactive, useCurrentFrame, useVideoConfig} from 'remotion';
import {enter, font, gradientText, ramp} from '../ui/theme';

/** The turn: one question, delivered slowly, the payoff word last. */
const TurnInner = () => {
  const f = useCurrentFrame(); const {durationInFrames: d} = useVideoConfig();
  return (
    <div style={{fontFamily: font, textAlign: 'center', scale: `${1 + 0.05 * ramp(f, 0, d)}`}}>
      <div style={{fontSize: 92, fontWeight: 700, color: 'rgba(255,255,255,0.8)', letterSpacing: -2, ...enter(f, 0, d)}}>What if you could just</div>
      <div style={{fontSize: 210, fontWeight: 850, letterSpacing: -8, marginTop: 10, ...gradientText, ...enter(f, 22, d, 60)}}>lean back?</div>
    </div>
  );
};
export const Turn = Interactive.create({Component: TurnInner, layout: 'absolute-fill', schema: {...Interactive.backgroundSchema}});
