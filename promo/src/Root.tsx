import {Composition, Folder} from 'remotion';
import {Promo} from './Promo';
import {Hook} from './scenes/Hook';
import {ColdOpen} from './scenes/ColdOpen';
import {Turn} from './scenes/Turn';
import {Talk} from './scenes/Talk';
import {Agents} from './scenes/Agents';
import {ButtonMap} from './scenes/Map';
import {Trust} from './scenes/Trust';
import {End} from './scenes/End';

export const RemotionRoot: React.FC = () => (
  <>
    <Composition id="CodePadPromo" component={Promo} durationInFrames={1140} fps={30} width={1920} height={1080} />
    <Folder name="Scenes">
      <Composition id="ColdOpen" component={ColdOpen} durationInFrames={96} fps={30} width={1920} height={1080}
        defaultProps={{style: {backgroundColor: '#0A0B18'}}} />
      <Composition id="Turn" component={Turn} durationInFrames={69} fps={30} width={1920} height={1080}
        defaultProps={{style: {justifyContent: 'center', alignItems: 'center', backgroundColor: '#0A0B18'}}} />
      <Composition id="Hook" component={Hook} durationInFrames={120} fps={30} width={1920} height={1080}
        defaultProps={{style: {justifyContent: 'center', alignItems: 'center', backgroundColor: '#0A0B18'}}} />
      <Composition id="Talk" component={Talk} durationInFrames={225} fps={30} width={1920} height={1080}
        defaultProps={{style: {justifyContent: 'center', alignItems: 'center', backgroundColor: '#0A0B18'}}} />
      <Composition id="Agents" component={Agents} durationInFrames={135} fps={30} width={1920} height={1080}
        defaultProps={{style: {justifyContent: 'center', alignItems: 'center', backgroundColor: '#0A0B18'}}} />
      <Composition id="ButtonMap" component={ButtonMap} durationInFrames={180} fps={30} width={1920} height={1080}
        defaultProps={{style: {backgroundColor: '#0A0B18'}}} />
      <Composition id="Trust" component={Trust} durationInFrames={135} fps={30} width={1920} height={1080}
        defaultProps={{style: {justifyContent: 'center', alignItems: 'center', backgroundColor: '#0A0B18'}}} />
      <Composition id="End" component={End} durationInFrames={180} fps={30} width={1920} height={1080}
        defaultProps={{style: {justifyContent: 'center', alignItems: 'center', backgroundColor: '#0A0B18'}}} />
    </Folder>
  </>
);
