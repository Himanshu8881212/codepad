<div align="center">

<img src="docs/icon.png" width="160" alt="CodePad icon">

# CodePad

**Drive your coding agent from a game controller.**<br>
Claude Code · Codex · OpenCode · Pi — with an Xbox or PlayStation pad and on-device voice.

[![Download](https://img.shields.io/badge/Download-CodePad.dmg-0A84FF?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/Himanshu8881212/codepad/releases/latest/download/CodePad.dmg)

[![CI](https://github.com/Himanshu8881212/codepad/actions/workflows/ci.yml/badge.svg)](https://github.com/Himanshu8881212/codepad/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Himanshu8881212/codepad?color=0A84FF)](https://github.com/Himanshu8881212/codepad/releases)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-black?logo=apple)
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-native-black)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

<a href="https://github.com/Himanshu8881212/codepad/releases/download/film/CodePad-film.mp4"><img src="docs/promo-poster.jpg" width="760" alt="Watch the CodePad film"></a><br>
<sub>▶ <a href="https://github.com/Himanshu8881212/codepad/releases/download/film/CodePad-film.mp4">Watch the 38-second film</a></sub>

<br><br>

<img src="docs/menubar.png" width="360" alt="CodePad in the menu bar"> &nbsp; <img src="docs/onboarding.png" width="330" alt="One-step-at-a-time setup">

</div>

## Why
Lean back, hold the trigger, say what you want, press **A**. CodePad turns a controller into a full remote for terminal coding agents: switch models, toggle plan mode, resume sessions, flip tabs, interrupt, and dictate prompts — without touching the keyboard.

- **Four agents, one controller.** Claude Code, Codex, OpenCode and Pi, each with its own native commands. CodePad reads which agent is in front from the terminal window title.
- **Voice that never leaves your Mac.** Push-to-talk speech recognition with [Phonon-2](https://huggingface.co/FermionResearch/Phonon-2-CoreML) running on the Neural Engine — about 10 ms per sentence, no account, no cloud.
- **Xbox and PlayStation.** Xbox Wireless, DualSense and DualShock; button names in the app follow your pad.
- **Lives in your menu bar.** Click the controller icon for status, default agent and the full button map — no window in your way. Liquid Glass on macOS 26+, works on macOS 15+.
- **Remap anything, share profiles.** Point any action button at your own slash command, skill, text or shortcut, per agent. Export your layout as a `.codepad.json` and import someone else's in one click.
- **Keeps your controller awake.** Pads switch themselves off after ~15 idle minutes; CodePad sends a faint buzz every few idle minutes so yours stays connected (toggle in the menu).
- **Works in your terminal.** Terminal, iTerm2, Ghostty, WezTerm, kitty, Warp, Alacritty, VS Code, Cursor and Zed. Nothing is installed into agent configs.

## Install
1. [Download **CodePad.dmg**](https://github.com/Himanshu8881212/codepad/releases/latest/download/CodePad.dmg) and drag CodePad into **Applications**.
2. Open it. CodePad isn't notarized by Apple (that costs $99/year), so macOS blocks the first launch:
   open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.
   <br><sub>Or in Terminal: <code>xattr -dr com.apple.quarantine /Applications/CodePad.app</code></sub>
3. Follow the four-screen setup: allow **Keyboard** (Accessibility), allow **Microphone**, connect your controller and press **A**. CodePad then lives in the menu bar.

CodePad keeps itself up to date. When a new version is out, it downloads in the background and checks it against the release's checksum. Then **Restart** in the menu bar installs it. Afterwards macOS asks for keyboard access again, because the app isn't notarized. Updating needs CodePad in a folder it can write to, such as Applications.

The first launch prepares the voice model for the Neural Engine (about a minute, once). Requires an Apple Silicon Mac with macOS 15 or later.

> After updating to a new version, macOS may ask you to allow Keyboard access again, because each build is signed locally.

## Controls
 (Xbox name / PlayStation name)
| Button | Action |
|---|---|
| A / ✕ | Submit |
| B / ○ | Delete a word (⌃W) · hold to keep deleting |
| View ⧉ / Create | Stop the agent (Esc) |
| LT / L2 | Hold to talk · double-tap for hands-free |
| X / □ · Y / △ | Model · thinking/effort |
| D-pad ↑ ↓ ← → | Plan · mode/permissions · resume · new chat (asks first) |
| RT / R2 | Steer |
| LB / L1 · RB / R1 · RS / R3 | /goal · /loop · side question (where the agent supports it) |
| LS / L3 | Usage |
| Left stick | Arrow keys |
| Right stick | ↑↓ scroll · ← diff · → expand details |
| LT/L2 + ← → | Previous/next tab (⌃⇥ / ⌃⇧⇥) |
| LT/L2 + B/○ | Close tab (⌘W) |
| ☰ / Options | Tap: the agent's command menu · hold 1.5 s: start the agent in a new tab |

Actions an agent doesn't have are greyed out in the app.

### Fatalities
Hold **LT / L2**, then press a button combo. The combo runs a command, the way a fighting game fatality finishes a match. The pad rumbles at full strength when one lands.

| Combo (while holding LT / L2) | Built-in |
|---|---|
| ↓ ↓ X | Compact |
| ↑ ↑ Y | Copy response |
| ↓ ← A | Rewind (Claude Code) · Undo (OpenCode) |
| ↑ ↓ ↑ ↓ A | Status |

Combos use ↑ ↓ ← → A X Y LB RB, 2 to 6 presses. They can't start with ← or →, which switch tabs. Starting a combo cancels dictation, so nothing you said is typed. Add your own, change or turn off the built-ins in **Customize controls…**. Fatalities are saved in profiles too.


### Customize and share
Menu bar → **Controls** → **Customize controls…** Every action button (X, Y, D-pad, RT, LB, RB, LS, RS) can be remapped per agent:

| Kind | What it does | Examples |
|---|---|---|
| Command | Typed, then sent | `/review`, `/compact`, `/my-skill` |
| Text | Typed and left open for your voice | `/goal `, `/btw ` |
| Keys | A shortcut | `ctrl+o`, `shift+tab`, `ctrl+x ctrl+s`, `esc` |

<img src="docs/customize.png" width="520" alt="Customize controls">

**Export…** saves your layout as a profile; **Import…** loads one. A profile only lists the buttons that differ from the defaults:

```json
{
  "codepad": 1,
  "name": "Reviewer",
  "agents": {
    "claude": { "LB": { "command": "/review" }, "RB": { "keys": "ctrl+o" } },
    "codex":  { "Y":  { "command": "/compact" } }
  }
}
```

Fatalities go under `"fatalities"`, per agent: `"fatalities": { "claude": { "↑ ↓ Y": { "command": "/review" } } }`. An empty binding turns a built-in off.

Buttons: `X Y up down left right RT LB RB LS RS`. Agents: `claude codex opencode pi`. Made a great one? Share it in [Discussions](https://github.com/Himanshu8881212/codepad/discussions) or add it to [`profiles/`](profiles) with a PR.

### Voice
Hold **LT / L2** and speak; release and the text is typed into the agent. Press **A** right away and it submits as soon as the text is in. Double-tap for hands-free, tap again to stop. The microphone is on only while you talk.

## Privacy & security
- **One network call: updates.** With **Auto-update** on (the default), CodePad asks GitHub for the latest release a few times a day and downloads it when it's newer. The request carries nothing about you or your work. Turn it off in the menu bar and CodePad makes no network connections at all. No analytics, no telemetry.
- **Voice stays on device.** Audio is captured only while the trigger is held and transcribed locally by Phonon-2.
- **Two permissions only:** Accessibility (to type keys into your terminal) and Microphone. It only acts when a supported terminal is the front window.
- **Open source.** Every keystroke CodePad can send is listed in [`Sources/InputCore.swift`](Sources/InputCore.swift). Build it yourself in one command.

## Build from source
Requires an Apple Silicon Mac with macOS 15+ and the Command Line Tools (`xcode-select --install`) — no Xcode needed.

    git clone https://github.com/Himanshu8881212/codepad && cd codepad
    ./build.command     # tests, downloads the Phonon-2 weights once (314 MB, checksum-verified), builds build/CodePad.app + DMG

### Tests
- `./build.command` runs the logic tests (gestures, chords and agent mappings) before it builds.
- `./test-e2e.command [claude codex opencode pi]` runs the end-to-end test. It sends simulated controller input through the real input code and real keystrokes, to each agent running in tmux in Apple Terminal, and checks every mapped button on screen. That includes launching each agent with a held Menu and closing its tab with L2+B.
  - It needs tmux and the four agents installed.
  - The terminal you run it from needs Accessibility permission.
  - Leave the Mac alone while it runs, about 5 minutes. It only types into windows whose title contains `cptest`, and pauses whenever another window is in front.
  - It also speaks a sentence with `say`, runs it through Phonon-2 and checks the text appears in each agent.
  - Last run (2 Dec 2026): 115 passed, 0 failed, across Claude Code, Codex, OpenCode and Pi.


The launch film lives in [`promo/`](promo) as a Remotion project.

## Contributing
Branches: `develop` → `test` → `main` (production).

1. Branch from `develop`, open a pull request into `develop`.
2. Merge `develop` into `test` with a PR; CI attaches a test DMG to every run (Actions → run → Artifacts).
3. When it's good, PR `test` into `main`. Bump `CFBundleShortVersionString` in `Info.plist` and the merge publishes a GitHub Release with the DMG automatically.

Every PR runs the logic tests and a full build on a macOS runner.

## Credits
Speech recognition: **Phonon-2** by Fermion Research (weights CC BY 4.0; Swift package and decoder Apache 2.0), derived from NVIDIA Parakeet TDT 0.6B v3. Licence and NOTICE files ship inside the app at `Contents/Resources/Phonon-2/`.

CodePad is an independent project, not affiliated with or endorsed by Anthropic, OpenAI, SST, Microsoft or Sony. Claude, Codex, OpenCode, Xbox, PlayStation and DualSense are trademarks of their respective owners.

MIT licensed — see [LICENSE](LICENSE).
