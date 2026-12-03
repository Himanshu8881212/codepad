import Foundation

@main
struct CoreTests {
    static func main() {
        var n = 0
        func check(_ ok: @autoclosure () -> Bool, _ label: String) { n += 1; if !ok() { fatalError("FAIL: \(label)") } }

        // B: one word per press, repeat only while held, ramping up.
        var b = KeyRepeat()
        check(b.update(pressed: true, now: 0), "press deletes"); check(!b.update(pressed: true, now: 0.3), "no repeat before delay")
        check(b.update(pressed: true, now: 0.41), "repeat"); check(!b.update(pressed: true, now: 0.45), "slow gap")
        check(!b.update(pressed: false, now: 0.5), "release stops"); check(b.update(pressed: true, now: 0.55), "fumbled 2nd tap = 1 word")
        _ = b.update(pressed: false, now: 0.6); b.reset()
        var fired = 0; for i in 0...40 { if b.update(pressed: true, now: Double(i) * 0.05) { fired += 1 } }
        check(fired > 12 && fired < 25, "ramps up while held (\(fired))")

        // Keep-awake: only after `every` idle seconds, then again `every` later; any input restarts the wait.
        var ka = KeepAwake(every: 240)
        check(!ka.due(now: 200, lastInput: 0), "not yet"); check(ka.due(now: 240, lastInput: 0), "idle → nudge")
        check(!ka.due(now: 300, lastInput: 0), "spaced out"); check(ka.due(now: 480, lastInput: 0), "again")
        check(!ka.due(now: 700, lastInput: 600), "input resets"); check(ka.due(now: 840, lastInput: 600), "idle again")

        // Sticks and triggers.
        var axis = AxisLatch()
        check(axis.update(x: 0.2, y: 0.3, now: 0) == nil, "deadzone"); check(axis.update(x: 0.9, y: 0.89, now: 0.1) == nil, "diagonal")
        check(axis.update(x: 0.9, y: 0, now: 0.2, repeats: false) == .right, "flick"); check(axis.update(x: 0.9, y: 0, now: 1, repeats: false) == nil, "no repeat")
        _ = axis.update(x: 0, y: 0, now: 1.1); check(axis.update(x: 0, y: 0.9, now: 1.2) == .up, "up"); check(axis.update(x: 0, y: 0.9, now: 1.6) == .up, "repeat")
        var trig = TriggerGate(pressAt: 0.45, releaseAt: 0.2)
        check(!trig.sample(0.44) && trig.sample(0.46) && trig.sample(0.3) && !trig.sample(0.19), "hysteresis")

        // Push-to-talk gestures.
        var flow = FlowGesture(); flow.press(0); check(flow.held, "hold talks"); flow.release(0.9); check(!flow.held && !flow.handsFree, "release ends")
        flow.reset(); flow.press(0); flow.release(0.08); flow.press(0.3); check(flow.handsFree, "double tap hands-free")
        flow.release(0.4); check(flow.handsFree, "hands-free continues"); flow.press(6); check(!flow.handsFree, "tap stops"); flow.release(6.05)
        flow.press(7); flow.release(7.05); flow.press(8); check(!flow.handsFree, "slow taps are not a double tap")

        // Menu: tap vs hold, hold fires once.
        var menu = MenuHold()
        _ = menu.update(pressed: true, now: 0); check(menu.update(pressed: false, now: 0.2) == .tap, "tap")
        _ = menu.update(pressed: true, now: 1); check(menu.update(pressed: true, now: 2.49) == nil, "not early")
        check(menu.update(pressed: true, now: 2.5) == .launch, "launch"); check(menu.update(pressed: true, now: 4) == nil, "once")
        check(menu.update(pressed: false, now: 5) == nil, "silent release")

        // L2 chords.
        var c = TabChord()
        func u(_ lt: Bool, _ l: Bool, _ r: Bool, _ back: Bool = false, _ t: TimeInterval, hf: Bool = false) -> [TabInputAction] {
            c.update(lt: lt, left: l, right: r, back: back, handsFree: hf, now: t)
        }
        check(u(true, false, false, false, 0).isEmpty, "L2 waits"); check(u(true, true, false, false, 0.1) == [.tabLeft], "L2+left")
        _ = u(true, false, false, false, 0.2); check(u(true, false, true, false, 0.5) == [.tabRight], "repeat while held")
        check(u(false, false, false, false, 0.6).isEmpty, "chord release silent")
        c.reset(); _ = u(true, false, false, false, 1); check(u(true, false, false, false, 1.25) == [.voiceDown], "hold dictates")
        check(u(false, false, false, false, 2) == [.voiceUp], "release")
        c.reset(); _ = u(true, false, false, false, 3); check(u(false, false, false, false, 3.1) == [.voiceTap], "tap")
        c.reset(); _ = u(false, true, false, false, 4); check(u(true, true, false, false, 4.1) == [.tabLeft], "dpad first")
        c.reset(); _ = u(false, true, false, false, 5); check(u(false, false, false, false, 5.05) == [.resume], "plain left")
        c.reset(); _ = u(false, false, true, false, 6); check(u(false, false, false, false, 6.05) == [.newSession], "plain right")
        c.reset(); _ = u(true, false, false, false, 7); check(u(true, false, false, true, 7.1) == [.closeTab], "L2+B")
        c.reset(); check(u(true, false, false, false, 8, hf: true) == [.voiceDown], "stop hands-free")
        check(u(true, true, false, false, 8.1, hf: true) == [.waitForDictation], "no tab during hands-free")

        // Agents: every agent covers the essentials; commands are well formed.
        for a in Agent.all {
            for essential in [Action.model, .resume, .newChat, .steer] { check(a.map[essential] != nil, "\(a.id) has \(essential)") }
            for send in Array(a.map.values) + a.menu.map(\.send) {
                switch send {
                case .command(let s): check(s.hasPrefix("/") && !s.contains(" ") && !s.contains("\n"), "\(a.id) command \(s)")
                case .prefix(let s): check(s.hasPrefix("/") && s.hasSuffix(" "), "\(a.id) prefix \(s)")
                case .keys(let k): check(!k.isEmpty, "\(a.id) keys")
                }
            }
            check(!a.menu.isEmpty && !a.launch.isEmpty, "\(a.id) menu + launch")
        }
        check(Agent.detect(title: "✳ Claude Code")?.id == "claude", "claude title")
        check(Agent.detect(title: "himanshu — codex — 120×40")?.id == "codex", "codex process title")
        check(Agent.detect(title: "OpenCode")?.id == "opencode", "opencode")
        check(Agent.detect(title: "π - myrepo")?.id == "pi", "pi glyph")
        check(Agent.detect(title: "project — pi — 80×24")?.id == "pi", "pi process")
        check(Agent.detect(title: "api-server — zsh") == nil, "no false pi")
        check(Agent.detect(title: "README — claude.md") == nil, "filename not agent")
        check(Agent.named("nope").id == "claude", "fallback agent")
        check(PadStyle.playstation.name("A") == "✕" && PadStyle.xbox.name("L1") == "LB", "pad names")

        // Updates: numeric version order.
        check(Version.isNewer("2.3", than: "2.2.1") && Version.isNewer("2.10.0", than: "2.9.9") && Version.isNewer("3", than: "2.99"), "newer")
        check(!Version.isNewer("2.2.1", than: "2.2.1") && !Version.isNewer("2.2", than: "2.2.0") && !Version.isNewer("2.2.0", than: "2.2.1"), "not newer")

        // Custom bindings: key names round-trip, profiles validate, bad input is rejected by name.
        check(KeyNames.parse("ctrl+x ctrl+s") == [Stroke(code: Key.x, mods: .ctrl), Stroke(code: Key.s, mods: .ctrl)], "key chords")
        check(KeyNames.parse("Shift+Tab") == [Stroke(code: Key.tab, mods: .shift)] && KeyNames.parse("escape") == [Stroke(code: Key.escape)], "aliases")
        check(KeyNames.parse("ctrl+") == nil && KeyNames.parse("hyper+o") == nil && KeyNames.parse("") == nil, "bad keys")
        for a in Agent.all { for (_, send) in a.map { check(Bind(send).send == send, "\(a.id) default round-trips \(send.label)") } }
        check(Bind(command: "/review").send == .command("/review") && Bind(text: "/goal ").send == .prefix("/goal "), "bind kinds")
        check(Bind(command: "/a", keys: "esc").send == nil && Bind().send == nil, "exactly one kind")
        let prof = Profile(name: "Mine", agents: ["claude": ["X": Bind(command: "/review"), "LB": Bind(keys: "ctrl+o")]])
        check((try? Profile.load(prof.data())) == prof, "profile round-trip")
        check((try? Profile.load(Data(#"{"codepad":1,"name":"x","agents":{"claude":{"Z":{"command":"/a"}}}}"#.utf8))) == nil, "unknown button rejected")
        check((try? Profile.load(Data(#"{"codepad":1,"name":"x","agents":{"vim":{}}}"#.utf8))) == nil, "unknown agent rejected")
        check((try? Profile.load(Data(#"{"hello":1}"#.utf8))) == nil, "not a profile")
        check(Set(Slot.all.map(\.id)).count == Slot.all.count && Slot.all.allSatisfy { s in Agent.claude.map[s.action] != nil }, "slots")

        // Fatalities: combos parse from arrows or words; ← → can't come first (L2 + ←/→ switches tabs).
        check(Fatality.parse("down down x") == "↓ ↓ X" && Fatality.parse("↑, ↑ Y") == "↑ ↑ Y" && Fatality.parse("up lb square") == "↑ L1 X", "combo words")
        check(Fatality.parse("left down A") == nil && Fatality.parse("down") == nil && Fatality.parse("down B") == nil
              && Fatality.parse("↑ ↑ ↑ ↑ ↑ ↑ ↑") == nil && Fatality.parse("") == nil, "bad combos")
        for a in Agent.all {
            let d = Fatality.defaults(a)
            check(!d.isEmpty && d.keys.allSatisfy { Fatality.parse($0) == $0 }, "\(a.id) has valid built-in fatalities")
        }
        check(Fatality.defaults(.claude)["↓ ↓ X"]?.send == .command("/compact") && Fatality.defaults(.opencode)["↓ ← A"]?.title == "Undo", "built-ins")
        let combos: Set = ["↓ ↓ X", "↑ ↑ Y", "↑ ↑", "↑ ↑ Y A"]
        var ci = ComboInput()
        check(ci.press("↓", combos: combos) == nil && ci.press("↓", combos: combos) == nil, "combo waits")
        check(ci.press("X", combos: combos) == .fire("↓ ↓ X"), "fires on the last button")
        check(ci.press("Y", combos: combos) == nil && ci.release(combos: combos) == nil, "one fatality per hold")
        _ = ci.press("↑", combos: combos); _ = ci.press("↑", combos: combos)
        check(ci.release(combos: combos) == .fire("↑ ↑"), "a combo that starts a longer one fires on release")
        _ = ci.press("↑", combos: combos); _ = ci.press("↑", combos: combos); _ = ci.press("Y", combos: combos)
        check(ci.press("A", combos: combos) == .fire("↑ ↑ Y A"), "longest combo")
        _ = ci.release(combos: combos)
        check(ci.press("A", combos: combos) == .miss("A") && ci.release(combos: combos) == nil, "unknown combo misses once")
        check(!ci.active && ci.release(combos: combos) == nil, "plain L2 hold is not a combo")
        let fp = Profile(name: "F", agents: [:], fatalities: ["claude": ["↓ ↓ X": Bind(), "↑ ↓ Y": Bind(command: "/review")]])
        check((try? Profile.load(fp.data())) == fp, "fatality profile round-trip (incl. turned off)")
        check((try? Profile.load(Data(#"{"codepad":1,"name":"x","agents":{},"fatalities":{"claude":{"← ↓ X":{"command":"/a"}}}}"#.utf8))) == nil, "bad combo rejected")
        check((try? Profile.load(Data(#"{"codepad":1,"name":"x","agents":{}}"#.utf8))) != nil, "profiles without fatalities still load")

        for f in (try? FileManager.default.contentsOfDirectory(atPath: "profiles")) ?? [] where f.hasSuffix(".codepad.json") {
            check((try? Profile.load(Data(contentsOf: URL(fileURLWithPath: "profiles/" + f)))) != nil, "shared profile \(f) loads")
        }

        print("PASS: \(n) assertions")
    }
}
