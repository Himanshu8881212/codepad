import {Img, Interactive, staticFile, useCurrentFrame} from 'remotion';
import {enter, font, gradientText, mono, ramp} from '../ui/theme';

const EndInner = () => {
  const f = useCurrentFrame();
  return (
    <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', fontFamily: font, scale: `${1 + 0.03 * ramp(f, 0, 170)}`}}>
      <Img src={staticFile('icon.png')} style={{width: 300, height: 300, scale: `${0.6 + 0.4 * ramp(f, 0, 26)}`, opacity: ramp(f, 0, 14),
        rotate: `${(1 - ramp(f, 0, 30)) * -12}deg`, filter: 'drop-shadow(0 30px 80px rgba(56,189,248,0.45))'}} />
      <div style={{fontSize: 150, fontWeight: 800, letterSpacing: -5, color: 'white', marginTop: 10, ...enter(f, 10)}}>CodePad</div>
      <div style={{fontSize: 48, color: 'rgba(255,255,255,0.7)', marginTop: 6, ...enter(f, 18)}}>
        <span style={gradientText}>Free. Open source. Yours.</span>
      </div>
      <div style={{marginTop: 56, padding: '24px 46px', borderRadius: 60, background: 'rgba(255,255,255,0.1)', border: '1.5px solid rgba(255,255,255,0.2)',
        fontFamily: mono, fontSize: 38, color: 'white', ...enter(f, 30)}}>github.com/Himanshu8881212/codepad</div>
      <div style={{fontSize: 30, color: 'rgba(255,255,255,0.5)', marginTop: 26, ...enter(f, 40)}}>macOS 15+ · Apple Silicon · Xbox &amp; PlayStation</div>
    </div>
  );
};
export const End = Interactive.create({Component: EndInner, layout: 'absolute-fill', schema: {...Interactive.backgroundSchema}});
