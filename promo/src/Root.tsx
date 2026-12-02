import {Composition, Folder} from 'remotion';
import {Promo} from './Promo';
import {Agents, ButtonMap, ColdOpen, End, How, Notes, Reveal, Turn} from './film/Scenes';

export const RemotionRoot: React.FC = () => (
  <>
    <Composition id="CodePadPromo" component={Promo} durationInFrames={1140} fps={30} width={1920} height={1080} />
    <Folder name="Scenes">
      <Composition id="ColdOpen" component={ColdOpen} durationInFrames={102} fps={30} width={1920} height={1080} />
      <Composition id="Turn" component={Turn} durationInFrames={66} fps={30} width={1920} height={1080} />
      <Composition id="Reveal" component={Reveal} durationInFrames={126} fps={30} width={1920} height={1080} />
      <Composition id="How" component={How} durationInFrames={228} fps={30} width={1920} height={1080} />
      <Composition id="Agents" component={Agents} durationInFrames={132} fps={30} width={1920} height={1080} />
      <Composition id="ButtonMap" component={ButtonMap} durationInFrames={180} fps={30} width={1920} height={1080} />
      <Composition id="Notes" component={Notes} durationInFrames={132} fps={30} width={1920} height={1080} />
      <Composition id="End" component={End} durationInFrames={174} fps={30} width={1920} height={1080} />
    </Folder>
  </>
);
