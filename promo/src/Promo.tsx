import {Audio} from '@remotion/media';
import {AbsoluteFill, interpolate, Sequence, staticFile, Track, useVideoConfig} from 'remotion';
import {Aurora} from './ui/Aurora';
import {ColdOpen} from './scenes/ColdOpen';
import {Turn} from './scenes/Turn';
import {Hook} from './scenes/Hook';
import {Talk} from './scenes/Talk';
import {Agents} from './scenes/Agents';
import {ButtonMap} from './scenes/Map';
import {Trust} from './scenes/Trust';
import {End} from './scenes/End';

const center = {justifyContent: 'center', alignItems: 'center'} as const;
const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;

export const Promo = () => {
  const {fps, durationInFrames: d} = useVideoConfig();
  return (
    <AbsoluteFill style={{backgroundColor: '#05060D'}}>
      <Aurora />
      <Track name="Scenes">
        <ColdOpen name="Cold open" durationInFrames={3.2 * fps} />
        <Turn name="Turn" from={3.2 * fps} durationInFrames={2.3 * fps} style={center} />
        <Hook name="Hero reveal" from={5.5 * fps} durationInFrames={4 * fps} style={center} />
        <Talk name="Talk and send" from={9.5 * fps} durationInFrames={7.5 * fps} style={center} />
        <Agents name="Agents" from={17 * fps} durationInFrames={4.5 * fps} style={center} />
        <ButtonMap name="Button map" from={21.5 * fps} durationInFrames={6 * fps} />
        <Trust name="Pads and privacy" from={27.5 * fps} durationInFrames={4.5 * fps} style={center} />
        <End name="End card" from={32 * fps} durationInFrames={6 * fps} style={center} />
      </Track>

      {/* Score: a soft pad throughout; the beat drops on the hero reveal and leaves for the end card. */}
      <Audio name="Pad" src={staticFile('pad.mp3')}
        volume={(f) => interpolate(f, [0, 1.5 * fps, d - 2 * fps, d], [0, 0.55, 0.55, 0], clamp)} />
      <Audio name="Beat" src={staticFile('beat.mp3')}
        volume={(f) => interpolate(f, [5.5 * fps - 1, 5.5 * fps, 32 * fps, 33 * fps], [0, 0.7, 0.7, 0], clamp)} />

      {/* Sound design */}
      {Array.from({length: 22}, (_, i) => (
        <Sequence key={i} name="Key clack" from={6 + i * 4 + (i % 3)} durationInFrames={10} layout="none">
          <Audio src={staticFile('mouse-click.wav')} volume={0.25} />
        </Sequence>
      ))}
      <Sequence name="Whoosh into reveal" from={5.5 * fps - 6} durationInFrames={fps} layout="none"><Audio src={staticFile('whoosh.wav')} volume={0.9} /></Sequence>
      <Sequence name="A press" from={9.5 * fps + 150} durationInFrames={fps} layout="none"><Audio src={staticFile('switch.wav')} volume={0.8} /></Sequence>
      <Sequence name="Tests pass" from={9.5 * fps + 190} durationInFrames={2 * fps} layout="none"><Audio src={staticFile('ding.wav')} volume={0.45} /></Sequence>
      <Sequence name="Whoosh agents" from={17 * fps - 4} durationInFrames={fps} layout="none"><Audio src={staticFile('whip.wav')} volume={0.6} /></Sequence>
      <Sequence name="Whoosh map" from={21.5 * fps - 4} durationInFrames={fps} layout="none"><Audio src={staticFile('whoosh.wav')} volume={0.7} /></Sequence>
      {Array.from({length: 9}, (_, i) => (
        <Sequence key={`c${i}`} name="Callout tick" from={21.5 * fps + 20 + i * 13} durationInFrames={10} layout="none">
          <Audio src={staticFile('mouse-click.wav')} volume={0.45} />
        </Sequence>
      ))}
      <Sequence name="Whoosh trust" from={27.5 * fps - 4} durationInFrames={fps} layout="none"><Audio src={staticFile('whip.wav')} volume={0.6} /></Sequence>
      <Sequence name="Logo" from={32 * fps} durationInFrames={2 * fps} layout="none"><Audio src={staticFile('ding.wav')} volume={0.6} /></Sequence>
    </AbsoluteFill>
  );
};
