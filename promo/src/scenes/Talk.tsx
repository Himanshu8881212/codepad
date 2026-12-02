import {Interactive, useCurrentFrame, useVideoConfig} from 'remotion';
import {Controller} from '../ui/Controller';
import {Caret, Terminal, typed} from '../ui/Terminal';
import {cyan, enter, font, gradientText, mono, ramp} from '../ui/theme';

const prompt = 'Add a dark-mode toggle to the settings page and write tests for it';

const TalkInner = () => {
  const f = useCurrentFrame(); const {durationInFrames: d} = useVideoConfig();
  const talking = f > 30 && f < 105;
  const pressed = f > 150;
  return (
    <div style={{scale: `${1 + 0.035 * f / d}`, display: 'flex', alignItems: 'center', gap: 90, fontFamily: font}}>
      <div style={{display: 'flex', flexDirection: 'column', gap: 30, width: 760, ...enter(f, 0, d)}}>
        <div style={{fontSize: 96, fontWeight: 800, letterSpacing: -3, color: 'white', lineHeight: 1.02}}>
          {pressed ? <>Press <span style={gradientText}>A.</span><br />Ship it.</> : <>Hold <span style={gradientText}>LT.</span><br />Just talk.</>}
        </div>
        <div style={{fontSize: 40, color: 'rgba(255,255,255,0.62)'}}>
          {pressed ? 'Your agent gets to work. You lean back.' : 'Speech-to-text runs on your Mac’s Neural Engine. Nothing leaves it.'}
        </div>
        <Controller width={640} lit={talking ? ['LT'] : pressed && f < 175 ? ['A'] : []} style={{marginTop: 20}} />
      </div>
      <div style={{display: 'flex', flexDirection: 'column', gap: 26, ...enter(f, 8, d)}}>
        <Terminal title="~/app — claude">
          <div style={{color: '#94A3B8'}}>✳ Claude Code</div>
          <div style={{marginTop: 14}}>
            <span style={{color: cyan}}>› </span>{typed(prompt, f, 108, 140)}{f < 150 && f > 105 && <Caret frame={f} />}
          </div>
          {pressed && <div style={{marginTop: 18, color: '#A5B4FC', opacity: ramp(f, 155, 165)}}>✻ Thinking… <span style={{color: '#64748B'}}>(reading settings.tsx)</span></div>}
          {f > 175 && <div style={{color: '#4ADE80', opacity: ramp(f, 175, 185)}}>✓ Edited src/settings.tsx</div>}
          {f > 190 && <div style={{color: '#4ADE80', opacity: ramp(f, 190, 200)}}>✓ 6 tests passing</div>}
        </Terminal>
        {/* live waveform while talking */}
        <div style={{display: 'flex', gap: 9, alignItems: 'center', height: 90, paddingLeft: 10, opacity: talking ? 1 : f < 30 ? ramp(f, 20, 30) * 0.3 : 0.25}}>
          <div style={{fontSize: 26, color: 'rgba(255,255,255,0.7)', marginRight: 18, fontFamily: mono}}>{talking ? '● Listening' : f >= 105 && f < 150 ? '⚡ Phonon-2 · 10 ms' : '○ Mic off'}</div>
          {Array.from({length: 26}, (_, i) => (
            <div key={i} style={{width: 8, borderRadius: 4, background: 'linear-gradient(#5EEAD4, #818CF8)',
              height: talking ? 14 + Math.abs(Math.sin(f * 0.35 + i * 0.7) * Math.sin(f * 0.11 + i)) * 76 : 10}} />
          ))}
        </div>
      </div>
    </div>
  );
};
export const Talk = Interactive.create({Component: TalkInner, layout: 'absolute-fill', schema: {...Interactive.backgroundSchema}});
