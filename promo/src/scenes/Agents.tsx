import {Interactive, useCurrentFrame, useVideoConfig} from 'remotion';
import {enter, font, glass, gradientText, mono} from '../ui/theme';

const agents = [
  ['Claude Code', '/model · /effort · plan'],
  ['Codex', '/model · /permissions'],
  ['OpenCode', '/models · agents · undo'],
  ['Pi', '/model · tree · fork'],
];

const AgentsInner = () => {
  const f = useCurrentFrame(); const {durationInFrames: d} = useVideoConfig();
  return (
    <div style={{scale: `${1 + 0.035 * f / d}`, display: 'flex', flexDirection: 'column', alignItems: 'center', fontFamily: font}}>
      <div style={{fontSize: 120, fontWeight: 800, letterSpacing: -4, color: 'white', ...enter(f, 0, d)}}>
        One pad. <span style={gradientText}>Every agent.</span>
      </div>
      <div style={{display: 'flex', gap: 28, marginTop: 90}}>
        {agents.map(([name, cmds], i) => (
          <div key={name} style={{...glass, width: 405, height: 290, padding: 40, display: 'flex', flexDirection: 'column', justifyContent: 'space-between',
            ...enter(f, 14 + i * 7, d, 80)}}>
            <div style={{fontSize: 30, color: 'rgba(255,255,255,0.45)', fontFamily: mono}}>0{i + 1}</div>
            <div>
              <div style={{fontSize: 46, fontWeight: 750, color: 'white', whiteSpace: 'nowrap'}}>{name}</div>
              <div style={{fontSize: 21, color: 'rgba(255,255,255,0.55)', fontFamily: mono, marginTop: 12, whiteSpace: 'nowrap'}}>{cmds}</div>
            </div>
          </div>
        ))}
      </div>
      <div style={{fontSize: 40, color: 'rgba(255,255,255,0.6)', marginTop: 70, ...enter(f, 45, d)}}>
        Detects which agent is in front. Speaks its native commands.
      </div>
    </div>
  );
};
export const Agents = Interactive.create({Component: AgentsInner, layout: 'absolute-fill', schema: {...Interactive.backgroundSchema}});
