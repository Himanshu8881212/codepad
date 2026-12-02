import {Interactive, useCurrentFrame, useVideoConfig} from 'remotion';
import {Caret, Terminal, typed} from '../ui/Terminal';
import {enter, font, ramp} from '../ui/theme';

const grind = 'refactor the auth middleware, no wait, keep the session logic, but move the token check into a helper and also fix the flaky test in';

/** The problem: late night, hunched over a keyboard, typing prompt after prompt. */
const ColdOpenInner = () => {
  const f = useCurrentFrame(); const {durationInFrames: d} = useVideoConfig();
  return (
    <div style={{width: '100%', height: '100%', position: 'relative', fontFamily: font, background: `rgba(0,0,0,${0.82 - 0.5 * ramp(f, d - 20, d)})`}}>
      <Terminal title="~/api — zsh — 11:47 PM" width={1100}
        style={{position: 'absolute', left: 410, top: 330, opacity: 0.55, scale: `${1.08 - 0.06 * ramp(f, 0, d)}`, filter: 'blur(1px)'}}>
        <div style={{color: '#64748B'}}>› prompt 94 of tonight</div>
        <div style={{marginTop: 12}}>{typed(grind, f, 4, d - 10)}<Caret frame={f} /></div>
      </Terminal>
      <div style={{position: 'absolute', left: 160, top: 130, fontSize: 64, fontWeight: 700, color: 'white', letterSpacing: -1, ...enter(f, 8)}}>
        11:47 PM.
      </div>
      <div style={{position: 'absolute', left: 160, bottom: 140, fontSize: 64, fontWeight: 700, color: 'rgba(255,255,255,0.85)', letterSpacing: -1, ...enter(f, 40)}}>
        Still typing.
      </div>
    </div>
  );
};
export const ColdOpen = Interactive.create({Component: ColdOpenInner, layout: 'absolute-fill', schema: {...Interactive.backgroundSchema}});
