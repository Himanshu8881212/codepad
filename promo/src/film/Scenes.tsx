import React from 'react';
import {Img, Interactive, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
import {Folio, Grain, ink, mono, p, paper, Rise, serif, signal, dim} from './kit';
import {Pad} from './Pad';

const typed = (text: string, f: number, a: number, b: number) => text.slice(0, Math.round(p(f, a, b) * text.length));
const caret = (f: number, color = signal) => (
  <span style={{display: 'inline-block', width: '0.55em', height: '1.05em', verticalAlign: '-0.15em', marginLeft: 4, background: color, opacity: Math.floor(f / 14) % 2 ? 0 : 1}} />
);
const Page: React.FC<{readonly children: React.ReactNode; readonly dark?: boolean}> = ({children, dark}) => (
  <div style={{position: 'absolute', inset: 0, background: dark ? '#0F0E0D' : paper, color: dark ? paper : ink, overflow: 'hidden'}}>
    {children}
    <Grain dark={dark} />
  </div>
);

// 1 — Cold open. Late, dark, small. The only motion is the typing.
const grind = 'ok refactor the auth middleware but keep the session logic, actually no, move the token check into a helper and also look at the flaky test in';
const ColdOpenInner = () => {
  const f = useCurrentFrame(); const {durationInFrames: dur} = useVideoConfig();
  return (
    <Page dark>
      <div style={{position: 'absolute', left: 160, top: 120, fontFamily: mono, fontSize: 26, color: 'rgba(237,233,225,0.45)', letterSpacing: 2}}>23:47 · PROMPT 94</div>
      <div style={{position: 'absolute', left: 160, right: 260, top: 380, fontFamily: mono, fontSize: 40, lineHeight: 1.55, color: paper}}>
        <span style={{color: signal}}>›</span> {typed(grind, f, 6, dur - 8)}{caret(f)}
      </div>
      <div style={{position: 'absolute', left: 160, bottom: 130, fontFamily: serif, fontStyle: 'italic', fontSize: 72, color: 'rgba(237,233,225,0.85)', opacity: p(f, 46, 60)}}>Still typing.</div>
    </Page>
  );
};
export const ColdOpen = Interactive.create({Component: ColdOpenInner, layout: 'absolute-fill'});

// 2 — The turn. Cut to paper. One instruction.
const TurnInner = () => (
  <Page>
    <div style={{position: 'absolute', left: 160, top: 300, fontFamily: serif, fontSize: 230, lineHeight: 0.95, letterSpacing: -4}}>
      <Rise at={2}>Put the keyboard</Rise>
      <Rise at={10}><span style={{fontStyle: 'italic', color: signal}}>down.</span></Rise>
    </div>
  </Page>
);
export const Turn = Interactive.create({Component: TurnInner, layout: 'absolute-fill'});

// 3 — Reveal. The controller draws itself, then the name.
const RevealInner = () => {
  const f = useCurrentFrame();
  return (
    <Page>
      <Folio fig="Fig. 01 — The instrument" title="Introduction" />
      <Pad drawAt={0} width={900} style={{position: 'absolute', left: 820, top: 270, rotate: `${-2 + 2 * p(f, 0, 90)}deg`}} />
      <div style={{position: 'absolute', left: 160, top: 170, fontFamily: serif, fontSize: 170, letterSpacing: -3, lineHeight: 1}}>
        <Rise at={40}>CodePad</Rise>
      </div>
      <div style={{position: 'absolute', left: 166, top: 380, width: 560, fontFamily: mono, fontSize: 30, lineHeight: 1.5, color: dim, opacity: p(f, 56, 70)}}>
        A game controller for your coding agent.
      </div>
    </Page>
  );
};
export const Reveal = Interactive.create({Component: RevealInner, layout: 'absolute-fill'});

// 4 — How it works. Three verbs, synced to the drawing and a real-looking terminal.
const prompt = 'add a dark mode toggle to settings and write tests for it';
const HowInner = () => {
  const f = useCurrentFrame();
  const talking = f > 20 && f < 100, sent = f > 140;
  const step = sent ? 2 : f > 100 ? 1 : 0;
  const verbs = ['Hold LT.', 'Say it.', 'Press A.'];
  return (
    <Page>
      <Folio fig="Fig. 02 — Operation" title="How it works" />
      <div style={{position: 'absolute', left: 160, top: 190, fontFamily: serif, fontSize: 132, lineHeight: 1.02, letterSpacing: -2}}>
        {verbs.map((v, i) => (
          <Rise key={v} at={[0, 40, 136][i]} style={{color: i === step ? ink : 'rgba(21,20,18,0.28)'}}>
            {i === step ? <span>{v.split(' ')[0]} <span style={{fontStyle: 'italic', color: signal}}>{v.split(' ').slice(1).join(' ')}</span></span> : v}
          </Rise>
        ))}
      </div>
      <Pad width={500} lit={talking ? ['LT'] : sent && f < 160 ? ['A'] : []} style={{position: 'absolute', left: 150, top: 610}} />
      <div style={{position: 'absolute', left: 900, top: 230, width: 860, height: 600, background: '#0F0E0D', color: paper, borderRadius: 6, padding: '44px 52px', fontFamily: mono, fontSize: 30, lineHeight: 1.6, boxShadow: '0 2px 0 rgba(0,0,0,0.25), 0 40px 80px -30px rgba(0,0,0,0.5)'}}>
        <div style={{color: 'rgba(237,233,225,0.45)', fontSize: 22, letterSpacing: 2, marginBottom: 28}}>~/app · claude code</div>
        <div><span style={{color: signal}}>›</span> {typed(prompt, f, 100, 128)}{f < 140 && f > 96 ? caret(f) : null}</div>
        {talking && (
          <div style={{display: 'flex', gap: 7, alignItems: 'center', height: 70, marginTop: 10}}>
            {Array.from({length: 34}, (_, i) => (
              <div key={i} style={{width: 6, background: signal, height: 6 + Math.abs(Math.sin(f * 0.33 + i * 0.8) * Math.sin(f * 0.09 + i * 0.3)) * 58}} />
            ))}
          </div>
        )}
        {f >= 100 && f < 140 && <div style={{color: 'rgba(237,233,225,0.45)', fontSize: 22, marginTop: 18}}>transcribed on-device · 11 ms</div>}
        {sent && <div style={{marginTop: 26, color: 'rgba(237,233,225,0.6)', opacity: p(f, 146, 152)}}>reading src/settings.tsx …</div>}
        {f > 168 && <div style={{opacity: p(f, 168, 172)}}><span style={{color: signal}}>+</span> src/settings.tsx <span style={{color: 'rgba(237,233,225,0.45)'}}>(+48 −3)</span></div>}
        {f > 184 && <div style={{opacity: p(f, 184, 188)}}><span style={{color: signal}}>+</span> src/settings.test.tsx</div>}
        {f > 200 && <div style={{opacity: p(f, 200, 204), marginTop: 8}}>6 passed</div>}
      </div>
    </Page>
  );
};
export const How = Interactive.create({Component: HowInner, layout: 'absolute-fill'});

// 5 — Compatibility, set like a spec sheet.
const rows = [['Claude Code', '/model  /effort  plan mode  /resume'], ['Codex', '/model  /permissions  /new  /side'], ['OpenCode', '/models  agents  undo  /sessions'], ['Pi', '/model  thinking  /tree  /fork']];
const AgentsInner = () => {
  const f = useCurrentFrame();
  return (
    <Page>
      <Folio fig="Fig. 03 — Compatibility" title="Agents" />
      <div style={{position: 'absolute', left: 160, top: 170, fontFamily: serif, fontSize: 120, letterSpacing: -2}}>
        <Rise at={0}>Speaks four <span style={{fontStyle: 'italic'}}>dialects.</span></Rise>
      </div>
      <div style={{position: 'absolute', left: 160, right: 160, top: 360}}>
        {rows.map(([name, cmds], i) => (
          <div key={name} style={{display: 'flex', alignItems: 'baseline', padding: '20px 0', borderTop: `1.5px solid rgba(21,20,18,${0.25 * p(f, 10 + i * 6, 30 + i * 6)})`, opacity: p(f, 12 + i * 6, 26 + i * 6)}}>
            <div style={{fontFamily: mono, fontSize: 22, color: dim, width: 90}}>0{i + 1}</div>
            <div style={{fontFamily: serif, fontSize: 64, width: 560}}>{name}</div>
            <div style={{fontFamily: mono, fontSize: 26, color: dim, whiteSpace: 'pre'}}>{cmds}</div>
          </div>
        ))}
        <div style={{fontFamily: mono, fontSize: 24, color: dim, paddingTop: 30, borderTop: '1.5px solid rgba(21,20,18,0.25)', opacity: p(f, 50, 64)}}>
          Reads the agent from the terminal window title. Sends its own commands. Installs nothing.
        </div>
      </div>
    </Page>
  );
};
export const Agents = Interactive.create({Component: AgentsInner, layout: 'absolute-fill'});

// 6 — Button map: leader lines from the drawing to each label, one at a time.
const S = 760 / 620, OX = 580, OY = 330;               // pad scale and position on the page
const at = (x: number, y: number) => [OX + (x + 10) * S, OY + y * S];
const calls: [string, string, number, number, number, number][] = [   // key, label, button x/y (pad), label x/y (page)
  ['LT', 'Hold to talk', 160, 40, 250, 250], ['Y', 'Thinking effort', 450, 132, 1480, 330], ['X', 'Switch model', 406, 176, 1480, 430],
  ['B', 'Delete a word', 494, 176, 1480, 530], ['A', 'Send', 450, 220, 1480, 630], ['up', 'Plan mode', 150, 145, 250, 420],
  ['view', 'Interrupt', 265, 168, 250, 560], ['menu', 'Command menu', 335, 168, 250, 700], ['LS', 'Arrow keys', 228, 252, 250, 840],
];
const MapInner = () => {
  const f = useCurrentFrame();
  const step = Math.max(0, Math.min(calls.length - 1, Math.floor((f - 24) / 14)));
  return (
    <Page>
      <Folio fig="Fig. 04 — Controls" title="Every button does something" />
      <Pad width={760} lit={f >= 24 ? [calls[step][0]] : []} style={{position: 'absolute', left: OX, top: OY}} />
      <svg style={{position: 'absolute', inset: 0, width: '100%', height: '100%', overflow: 'visible'}}>
        {calls.map(([k, , bx, by, lx, ly], i) => {
          const [x1, y1] = at(bx, by), x2 = lx < 960 ? lx + 330 : lx - 24, y2 = ly + 18;
          const t = p(f, 24 + i * 14, 34 + i * 14);
          return (
            <g key={k}>
              <line x1={x1} y1={y1} x2={x1 + (x2 - x1) * t} y2={y1 + (y2 - y1) * t} stroke={i === step ? signal : ink} strokeWidth={2} opacity={0.85} />
              <circle cx={x1} cy={y1} r={5} fill={i === step ? signal : ink} opacity={t} />
            </g>
          );
        })}
      </svg>
      {calls.map(([k, label, , , lx, ly], i) => (
        <div key={k} style={{position: 'absolute', left: lx, top: ly, width: lx < 960 ? 320 : 400, textAlign: lx < 960 ? 'right' : 'left', fontFamily: serif, fontSize: 46,
          color: i === step ? signal : ink, opacity: p(f, 28 + i * 14, 38 + i * 14)}}>{label}</div>
      ))}
    </Page>
  );
};
export const ButtonMap = Interactive.create({Component: MapInner, layout: 'absolute-fill'});

// 7 — Privacy and pads. Plain statements.
const NotesInner = () => {
  const f = useCurrentFrame();
  const ps = Math.floor(f / 30) % 2 === 1;
  const notes = ['Speech-to-text runs on the Neural Engine', 'No network calls. No account.', 'Xbox and PlayStation pads', 'Keeps the controller awake'];
  return (
    <Page>
      <Folio fig="Fig. 05 — Notes" title="Privacy" />
      <div style={{position: 'absolute', left: 160, top: 180, fontFamily: serif, fontSize: 124, lineHeight: 1, letterSpacing: -2}}>
        <Rise at={0}>Your voice stays</Rise>
        <Rise at={8}><span style={{fontStyle: 'italic', color: signal}}>on your Mac.</span></Rise>
      </div>
      <div style={{position: 'absolute', left: 166, top: 520, fontFamily: mono, fontSize: 30, lineHeight: 2.1}}>
        {notes.map((n, i) => <div key={n} style={{opacity: p(f, 24 + i * 8, 34 + i * 8)}}><span style={{color: signal}}>—</span> {n}</div>)}
      </div>
      <Pad width={560} labels={ps ? 'ps' : 'xbox'} lit={['A', 'B', 'X', 'Y'].filter((_, i) => Math.floor(f / 8) % 4 === i)} style={{position: 'absolute', left: 1220, top: 500}} />
    </Page>
  );
};
export const Notes = Interactive.create({Component: NotesInner, layout: 'absolute-fill'});

// 8 — End card.
const EndInner = () => {
  const f = useCurrentFrame();
  return (
    <Page>
      <Img src={staticFile('icon.png')} style={{position: 'absolute', left: 150, top: 200, width: 220, height: 220, opacity: p(f, 0, 10), translate: `0px ${(1 - p(f, 0, 20)) * 20}px`}} />
      <div style={{position: 'absolute', left: 160, top: 440, fontFamily: serif, fontSize: 210, letterSpacing: -4, lineHeight: 1}}>
        <Rise at={6}>CodePad</Rise>
      </div>
      <div style={{position: 'absolute', left: 166, top: 690, fontFamily: serif, fontStyle: 'italic', fontSize: 64, opacity: p(f, 20, 34)}}>Free and open source.</div>
      <div style={{position: 'absolute', left: 166, bottom: 140, right: 160, display: 'flex', justifyContent: 'space-between', fontFamily: mono, fontSize: 30, paddingTop: 26, borderTop: `1.5px solid rgba(21,20,18,${0.3 * p(f, 30, 50)})`, opacity: p(f, 32, 46)}}>
        <span>github.com/Himanshu8881212/codepad</span><span style={{color: dim}}>macOS 15+ · Apple Silicon</span>
      </div>
    </Page>
  );
};
export const End = Interactive.create({Component: EndInner, layout: 'absolute-fill'});
