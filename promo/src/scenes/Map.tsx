import {Interactive, useCurrentFrame, useVideoConfig} from 'remotion';
import {Controller} from '../ui/Controller';
import {enter, font, glass, gradientText} from '../ui/theme';

// [button, label, x, y] around a centred controller; each pops in and lights its button.
const callouts: [string, string, number, number][] = [
  ['LT', 'Hold to talk', 330, 170], ['X', 'Switch model', 1380, 230], ['Y', 'Thinking effort', 1380, 360],
  ['up', 'Plan mode', 300, 440], ['B', 'Delete a word', 1380, 490], ['view', 'Stop the agent', 300, 570],
  ['A', 'Submit', 1380, 620], ['menu', 'Command menu', 300, 700], ['left', 'LT + ◀ ▶  switch tabs', 300, 830],
];

const MapInner = () => {
  const f = useCurrentFrame(); const {durationInFrames: d} = useVideoConfig();
  const step = Math.min(callouts.length - 1, Math.floor((f - 20) / 13));
  return (
    <div style={{width: '100%', height: '100%', position: 'relative', fontFamily: font, scale: `${1 + 0.03 * f / d}`}}>
      <div style={{position: 'absolute', top: 70, width: '100%', textAlign: 'center', fontSize: 92, fontWeight: 800, letterSpacing: -3, color: 'white', ...enter(f, 0, d)}}>
        Every button <span style={gradientText}>does something.</span>
      </div>
      <Controller width={760} lit={f >= 20 ? [callouts[step][0]] : []} style={{position: 'absolute', left: 580, top: 330, ...enter(f, 6, d)}} />
      {callouts.map(([k, label, x, y], i) => (
        <div key={k} style={{position: 'absolute', left: x < 960 ? x - 60 : x, top: y + 40, ...glass, borderRadius: 22, padding: '16px 28px',
          fontSize: 34, fontWeight: 600, color: i === step ? 'white' : 'rgba(255,255,255,0.75)',
          borderColor: i === step ? 'rgba(56,189,248,0.8)' : 'rgba(255,255,255,0.16)', ...enter(f, 20 + i * 13, d, 20)}}>
          {label}
        </div>
      ))}
    </div>
  );
};
export const ButtonMap = Interactive.create({Component: MapInner, layout: 'absolute-fill', schema: {...Interactive.backgroundSchema}});
