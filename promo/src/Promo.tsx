import {Audio} from '@remotion/media';
import {AbsoluteFill, interpolate, Sequence, staticFile, Track, useVideoConfig} from 'remotion';
import {Agents, ButtonMap, ColdOpen, End, How, Notes, Reveal, Turn} from './film/Scenes';

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;

export const Promo = () => {
  const {fps, durationInFrames: d} = useVideoConfig();
  return (
    <AbsoluteFill style={{backgroundColor: '#0F0E0D'}}>
      <Track name="Scenes">
        <ColdOpen name="Cold open" durationInFrames={3.4 * fps} />
        <Turn name="Turn" from={3.4 * fps} durationInFrames={2.2 * fps} />
        <Reveal name="Reveal" from={5.6 * fps} durationInFrames={4.2 * fps} />
        <How name="How it works" from={9.8 * fps} durationInFrames={7.6 * fps} />
        <Agents name="Agents" from={17.4 * fps} durationInFrames={4.4 * fps} />
        <ButtonMap name="Button map" from={21.8 * fps} durationInFrames={6 * fps} />
        <Notes name="Notes" from={27.8 * fps} durationInFrames={4.4 * fps} />
        <End name="End card" from={32.2 * fps} durationInFrames={5.8 * fps} />
      </Track>

      {/* Score: pad from the turn, the beat from the reveal, both out under the end card. */}
      <Audio name="Pad" src={staticFile('pad.mp3')} volume={(f) => interpolate(f, [3.4 * fps, 4.4 * fps, d - 2 * fps, d], [0, 0.5, 0.5, 0], clamp)} />
      <Audio name="Beat" src={staticFile('beat.mp3')} volume={(f) => interpolate(f, [5.6 * fps - 1, 5.6 * fps, 32.2 * fps, 33 * fps], [0, 0.6, 0.6, 0], clamp)} />

      {Array.from({length: 24}, (_, i) => (
        <Sequence key={i} name="Key" from={8 + i * 4 + ((i * 7) % 3)} durationInFrames={10} layout="none">
          <Audio src={staticFile('mouse-click.wav')} volume={0.22 + ((i * 5) % 4) * 0.04} />
        </Sequence>
      ))}
      <Sequence name="A press" from={9.8 * fps + 140} durationInFrames={fps} layout="none"><Audio src={staticFile('switch.wav')} volume={0.8} /></Sequence>
      {Array.from({length: 9}, (_, i) => (
        <Sequence key={`c${i}`} name="Callout" from={21.8 * fps + 24 + i * 14} durationInFrames={10} layout="none">
          <Audio src={staticFile('mouse-click.wav')} volume={0.4} />
        </Sequence>
      ))}
    </AbsoluteFill>
  );
};
