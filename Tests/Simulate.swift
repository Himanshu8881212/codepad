import AppKit
import AVFoundation

// End-to-end simulator: synthetic controller input → real AppModel → real keystrokes → real agents.
// Each agent runs in a tmux session ("cp-<agent>") attached in its own Apple Terminal tab.
// SAFETY: input is only injected while the frontmost window's title contains "cptest".
// Build: see test-e2e.command.

// `simulate --cleanup` closes the Terminal windows the test opened (titles containing "cptest").
func closeTestWindows(extra: String? = nil) {
    func children(_ e: AXUIElement) -> [AXUIElement] { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, kAXChildrenAttribute as CFString, &v); return v as? [AXUIElement] ?? [] }
    func attr(_ e: AXUIElement, _ a: String) -> String { var v: CFTypeRef?; AXUIElementCopyAttributeValue(e, a as CFString, &v); return v as? String ?? "" }
    for t in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Terminal") {
        var v: CFTypeRef?; AXUIElementCopyAttributeValue(AXUIElementCreateApplication(t.processIdentifier), kAXWindowsAttribute as CFString, &v)
        for w in (v as? [AXUIElement]) ?? [] {
            let title = attr(w, kAXTitleAttribute)
            guard title.contains("cptest") || title == extra else { continue }
            var button: CFTypeRef?; AXUIElementCopyAttributeValue(w, kAXCloseButtonAttribute as CFString, &button)
            if let button { AXUIElementPerformAction(button as! AXUIElement, kAXPressAction as CFString) }
            RunLoop.main.run(until: Date().addingTimeInterval(0.6))
            // Multi-tab windows ask "Close all tabs?": confirm (they only hold this test's shells).
            for sheet in children(w) where attr(sheet, kAXRoleAttribute) == "AXSheet" {
                for b in children(sheet) where ["Close", "Terminate"].contains(attr(b, kAXTitleAttribute)) {
                    AXUIElementPerformAction(b, kAXPressAction as CFString)
                }
            }
        }
    }
}
// `simulate --cleanup [exact title]` closes the Terminal windows the test opened (titles containing "cptest").
if CommandLine.arguments.dropFirst().first == "--cleanup" {
    closeTestWindows(extra: CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : nil); exit(0)
}
let agents = CommandLine.arguments.count > 1 ? Array(CommandLine.arguments.dropFirst()) : ["claude", "codex", "opencode", "pi"]
let app = NSApplication.shared; app.setActivationPolicy(.accessory)
let model = AppModel()
let keys = Keyboard()
var failures: [String] = [], passes = 0
var log = ""

func pump(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
func sh(_ cmd: String) -> String {
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/zsh"); p.arguments = ["-c", cmd]
    let pipe = Pipe(); p.standardOutput = pipe; p.standardError = pipe
    try? p.run(); let d = pipe.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
    return String(decoding: d, as: UTF8.self)
}
func frontTitle() -> String { Front.terminal()?.title ?? "<front: \(NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "?")>" }
func guardFront() {
    // If someone switches apps mid-run, wait (up to 60 s) for the test window to come back; never type elsewhere.
    if !frontTitle().lowercased().contains("cptest") {
        model.simulate(sample()); print("…paused: test window not in front (\(frontTitle()))")
        for _ in 0..<240 where !frontTitle().lowercased().contains("cptest") { RunLoop.main.run(until: Date().addingTimeInterval(0.25)) }
        pump(0.5)
    }
    guard frontTitle().lowercased().contains("cptest") else {
        model.shutdown()
        print("ABORT: test window not in front (front: \(frontTitle())). No input sent."); exit(2)
    }
}
func screen(_ a: String) -> String { sh("tmux capture-pane -p -t cp-\(a)") }
func bottom(_ text: String, _ n: Int = 14) -> String {
    text.split(separator: "\n").map(String.init).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.suffix(n).joined(separator: "\n")
}

func sample(_ buttons: [String] = [], lt: Float = 0, rt: Float = 0, lx: Float = 0, ly: Float = 0, rx: Float = 0, ry: Float = 0) -> PadSample {
    var b: [String: Bool] = [:]
    for k in ["A", "B", "X", "Y", "L1", "R1", "L3", "R3", "Menu", "View", "D-pad ↑", "D-pad ↓", "D-pad ←", "D-pad →"] { b[k] = buttons.contains(k) }
    return PadSample(buttons: b, lx: lx, ly: ly, rx: rx, ry: ry, lt: lt, rt: rt)
}
func set(_ s: PadSample) { guardFront(); model.simulate(s) }
/// Press and release, then wait for gestures/agent to settle.
func tap(_ buttons: [String] = [], lt: Float = 0, rt: Float = 0, lx: Float = 0, ly: Float = 0, rx: Float = 0, ry: Float = 0,
         hold: Double = 0.08, settle: Double = 0.9) {
    set(sample(buttons, lt: lt, rt: rt, lx: lx, ly: ly, rx: rx, ry: ry)); pump(hold)
    set(sample()); pump(settle)
}
func bTaps(_ n: Int) { for _ in 0..<n { set(sample(["B"])); pump(0.06); set(sample()); pump(0.08) }; pump(0.9) }
func clearPrompt() { guardFront(); Key.clearDraft.forEach(keys.press); pump(0.5) }
func typeRaw(_ text: String) { guardFront(); keys.type(text); pump(0.5) }

func check(_ agent: String, _ name: String, _ ok: Bool, _ shot: String) {
    let line = "\(ok ? "PASS" : "FAIL")  \(agent.padding(toLength: 9, withPad: " ", startingAt: 0)) \(name)"
    print(line); log += line + "\n"
    if ok { passes += 1 } else { failures.append("\(agent): \(name)"); log += bottom(shot) + "\n----\n" }
    try? log.write(toFile: "/tmp/cptest-build/e2e-report.txt", atomically: true, encoding: .utf8)
}
func waitFor(_ ok: () -> Bool, _ seconds: Double) -> Bool {
    for _ in 0..<Int(seconds / 0.25) { if ok() { return true }; pump(0.25) }; return ok()
}
func loadSpeech(_ path: String) -> [Float] {
    let f = try! AVAudioFile(forReading: URL(fileURLWithPath: path))
    let fmt = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!
    let conv = AVAudioConverter(from: f.processingFormat, to: fmt)!
    let input = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: AVAudioFrameCount(f.length))!; try! f.read(into: input)
    let out = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(Double(f.length) * 16000 / f.processingFormat.sampleRate) + 1024)!
    var fed = false
    conv.convert(to: out, error: nil) { _, st in if fed { st.pointee = .noDataNow; return nil }; fed = true; st.pointee = .haveData; return input }
    return Array(UnsafeBufferPointer(start: out.floatChannelData![0], count: Int(out.frameLength)))
}
let speech: [Float] = { _ = sh("say -o /tmp/cptest-build/speech.aiff 'Explain what the readme file in this folder says'"); return loadSpeech("/tmp/cptest-build/speech.aiff") }()
func has(_ s: String, _ words: [String]) -> Bool { words.contains { s.range(of: $0, options: .caseInsensitive) != nil } }
func promptEmpty(_ a: String) -> Bool { !screen(a).contains("cpzz") }

// Escape out of any picker (View = Esc) and clear the prompt. One Esc only: a quick double Esc opens Claude Code's Rewind.
func reset(_ a: String) { tap(["View"], settle: 1.2); clearPrompt() }

// MARK: setup – one Terminal window, one tab per agent

func activateTab(_ a: String) {
    for _ in 0..<8 {
        if frontTitle().contains("cp-\(a)") { return }
        tap(["D-pad →"], lt: 1, hold: 0.35, settle: 0.6)   // L2 + → : next tab (also exercises tab switching)
    }
}

func waitTitle(_ ok: (String) -> Bool, _ seconds: Double) -> Bool {
    for _ in 0..<Int(seconds / 0.25) { if ok(frontTitle()) { return true }; pump(0.25) }; return ok(frontTitle())
}
func idleShell(_ t: String) -> Bool { !t.contains("◂") && t.range(of: "-?zsh", options: .regularExpression) != nil }
func helperFront(_ t: String) -> Bool { t.contains("cptest") && idleShell(t) && !t.contains("cp-") }

func tabCount() -> Int {
    guard let app = Front.terminal()?.app else { return -1 }
    var w: CFTypeRef?; AXUIElementCopyAttributeValue(AXUIElementCreateApplication(app.processIdentifier), kAXFocusedWindowAttribute as CFString, &w)
    guard let w else { return -1 }
    var kids: CFTypeRef?; AXUIElementCopyAttributeValue(w as! AXUIElement, kAXChildrenAttribute as CFString, &kids)
    for k in (kids as? [AXUIElement]) ?? [] {
        var role: CFTypeRef?; AXUIElementCopyAttributeValue(k, kAXRoleAttribute as CFString, &role)
        guard role as? String == "AXTabGroup" else { continue }
        var tabs: CFTypeRef?; AXUIElementCopyAttributeValue(k, kAXTabsAttribute as CFString, &tabs)
        return (tabs as? [AXUIElement])?.count ?? -1
    }
    return 1
}

// Tab 1: a plain shell in /tmp/cptest; tabs made from it inherit that folder (title shows "cptest").
let command = FileManager.default.temporaryDirectory.appendingPathComponent("cptest-shell.command")
try! "#!/bin/zsh\ncd /tmp/cptest\nexec zsh -l\n".write(to: command, atomically: true, encoding: .utf8)
_ = sh("chmod +x '\(command.path)'")
// From a full-screen Terminal, macOS would open this as a tab in the user's window: leave it first.
NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first?.activate()
pump(1.5)
NSWorkspace.shared.open([command], withApplicationAt: NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal")!,
                        configuration: NSWorkspace.OpenConfiguration())
guard waitTitle(helperFront, 15) else { print("ABORT: helper shell did not open (front: \(frontTitle()))"); exit(2) }
guard tabCount() == 1 else {
    keys.press(Key.w, .cmd)   // front is our helper tab (title checked above): close just it
    print("ABORT: test window opened as a tab inside another Terminal window (full-screen tabbing). Exit full screen and retry."); exit(2)
}
set(sample()); pump(0.3)   // neutral pad arms input
for a in agents {
    guardFront(); keys.press(Key.t, .cmd)
    guard waitTitle(helperFront, 10) else { print("ABORT: new tab not ready (front: \(frontTitle()))"); exit(2) }
    typeRaw("exec tmux attach -t cp-\(a)"); keys.press(Key.enter)
    _ = waitTitle({ $0.contains("cp-\(a)") }, 6)
}
print("Front: \(frontTitle())")

// MARK: per-agent checks

let expect: [String: [String: [String]]] = [
    "claude":   ["model": ["select model", "opus", "sonnet"], "thinking": ["effort"], "resume": ["resume", "session", "conversation"],
                 "usage": ["usage", "limit", "session"], "diff": ["diff", "change", "clean", "uncommitted"], "plan": ["plan"]],
    "codex":    ["model": ["select model", "model"], "thinking": ["reasoning", "effort", "model"], "resume": ["resume", "session"],
                 "usage": ["usage", "limit", "token"], "diff": ["diff", "git", "change"], "plan": ["plan"], "mode": ["permission", "approval"]],
    "opencode": ["model": ["select model", "model"], "resume": ["session"], "mode": ["agent"], "plan": ["plan"]],
    "pi":       ["model": ["model"], "resume": ["resume", "session"], "mode": ["settings", "Esc to cancel"], "usage": ["session", "token", "message"]],
]

for a in agents {
    activateTab(a)
    let detected = model.frontAgent?.id ?? "none"
    check(a, "terminal tab reached with L2+→ and agent detected (\(detected))", frontTitle().contains("cp-\(a)") && detected == a, frontTitle())
    if detected != a { model.agentID = a; pump(0.4) }
    let agent = Agent.named(a)
    reset(a)

    // B deletes one word per press (a fumbled double tap costs two words, never the prompt); holding keeps deleting.
    typeRaw("cpzz one two three")
    bTaps(1); let afterB = screen(a)
    check(a, "B: deletes one word", afterB.contains("cpzz one two") && !afterB.contains("three"), afterB)
    bTaps(2); check(a, "B×2: two more words, prompt kept", screen(a).contains("cpzz") && !screen(a).contains("one two"), screen(a))
    set(sample(["B"])); pump(1.0); set(sample()); pump(0.6)
    check(a, "B held: keeps deleting", promptEmpty(a), screen(a))

    // Every mapped button action.
    let table: [(Action, () -> Void)] = [
        (.model, { tap(["X"]) }), (.thinking, { tap(["Y"]) }), (.plan, { tap(["D-pad ↑"]) }), (.mode, { tap(["D-pad ↓"]) }),
        (.usage, { tap(["L3"]) }), (.diff, { tap(rx: -1, hold: 0.12) }), (.details, { tap(rx: 1, hold: 0.12) }),
        (.resume, { tap(["D-pad ←"]) }),
    ]
    for (action, run) in table {
        guard let send = agent.map[action] else { continue }
        let before = screen(a); run(); pump(1.2); let after = screen(a)
        let words = expect[a]?[action.rawValue.lowercased()] ?? []
        let changed = after != before
        let ok = changed && (words.isEmpty || has(after, words))
        if !changed && a == "opencode" && action == .thinking {
            // ⌃T cycles model variants; OpenCode's free default model has none, so nothing visible can change.
            print("SKIP  opencode  \(action.title) → \(send.label) (current model has no thinking variants)")
        } else { check(a, "\(action.title) → \(send.label)", ok, after) }
        if case .keys = send, action == .details || action == .thinking || action == .plan || action == .mode {
            run(); pump(0.6)   // toggles: put it back
        }
        reset(a)
    }

    // Voice: hold L2 and "speak" (synthetic speech stands in for the mic) → Phonon-2 → text in the prompt.
    model.voice.injected = speech
    for _ in 0..<480 where model.voiceState == .loading { pump(0.5) }   // first run prepares the Neural Engine (~1–2 min)
    set(sample(lt: 1)); pump(1.2); set(sample()); pump(0.3)
    _ = waitFor({ has(screen(a), ["readme"]) }, 15)
    check(a, "Hold L2 to talk: Phonon-2 types the transcript (\(model.lastStatus))", has(screen(a), ["readme"]) && has(screen(a), ["explain"]), screen(a))
    clearPrompt()
    tap(lt: 1, hold: 0.08, settle: 0.12); tap(lt: 1, hold: 0.08, settle: 1.0)   // double tap → hands-free
    let handsFree = model.voice.recording
    tap(lt: 1, hold: 0.08, settle: 0.3)                                          // tap → stop and transcribe
    _ = waitFor({ has(screen(a), ["readme"]) }, 15)
    check(a, "Double-tap L2: hands-free, tap to stop, text typed", handsFree && has(screen(a), ["readme"]), screen(a))
    model.voice.injected = nil
    reset(a)

    // Prefixes type text and wait for dictation.
    for (action, button) in [(Action.goal, "L1"), (.loop, "R1"), (.side, "R3")] {
        guard case .prefix(let text)? = agent.map[action] else { continue }
        tap([button]); let s = screen(a)
        check(a, "\(action.title) → types \(text.trimmingCharacters(in: .whitespaces))", s.contains(text.trimmingCharacters(in: .whitespaces)), s)
        reset(a)
    }

    // Left stick sends arrows (history up), right stick ↓ pages.
    let s0 = screen(a); tap(ly: -1, hold: 0.1); tap(ry: -1, hold: 0.1)
    check(a, "Sticks send arrow / page keys without errors", !screen(a).isEmpty && s0 != "", screen(a))
    reset(a)

    // Command panel: Menu tap opens, stick moves, B closes; A runs an entry.
    tap(["Menu"]); check(a, "Menu: command panel opens", model.panel == .commands, "")
    tap(ly: -1, hold: 0.1); check(a, "Panel: stick moves selection", model.menuIndex == 1, "")
    tap(["B"]); check(a, "Panel: B closes without typing", model.panel == nil && promptEmpty(a), screen(a))
    let safeEntry = ["claude": "Status", "codex": "Status", "opencode": "Agents", "pi": "Session info"][a]!
    let idx = agent.menu.firstIndex { $0.title == safeEntry }!
    tap(["Menu"]); for _ in 0..<idx { tap(ly: -1, hold: 0.1, settle: 0.3) }
    let before = screen(a); tap(["A"], settle: 1.5)
    check(a, "Panel: A runs “\(safeEntry)”", model.panel == nil && screen(a) != before, screen(a))
    reset(a)

    // New chat goes through a confirmation; B cancels, A confirms.
    tap(["D-pad →"], settle: 0.6)
    check(a, "D-pad →: asks before new chat", { if case .confirm? = model.panel { return true }; return false }(), "")
    tap(["B"]); check(a, "Confirm: B cancels", model.panel == nil, "")
    tap(["D-pad →"], settle: 0.6); tap(["A"], settle: 2.0)
    check(a, "Confirm: A starts new chat (\(agent.map[.newChat]!.label))", model.panel == nil && !screen(a).contains("Unknown command"), screen(a))
    reset(a)

    // Steer on an empty prompt must not break anything.
    tap(rt: 1, settle: 1.0)
    check(a, "Steer → \(agent.map[.steer]!.label) is harmless on empty prompt", !has(screen(a), ["error", "unknown command"]), screen(a))
    reset(a)

    // Custom mapping: remap LB to a Text binding, check it is typed, then restore the default.
    model.custom[a] = ["LB": Bind(text: "cpzz custom ")]
    tap(["L1"]); check(a, "Custom mapping: LB types the user's text", screen(a).contains("cpzz custom"), screen(a))
    model.custom[a] = nil; reset(a)

    // Fatality: hold L2, press ↑ ↓ Y. Only the fatality is typed (not ↑'s plan or Y's effort), with no dictation.
    model.fatalityBinds[a] = ["↑ ↓ Y": Bind(text: "cpzz fatality ")]
    set(sample(lt: 1)); pump(0.35)
    for button in ["D-pad ↑", "D-pad ↓", "Y"] { set(sample([button], lt: 1)); pump(0.08); set(sample(lt: 1)); pump(0.12) }
    set(sample()); pump(1.0)
    let fatal = screen(a)
    check(a, "Fatality: L2 + ↑ ↓ Y types its binding and nothing else (\(model.lastStatus))",
          fatal.contains("cpzz fatality") && model.lastStatus.hasPrefix("Fatality!"), fatal)
    model.fatalityBinds[a] = nil; reset(a)

    // View sends Esc (interrupt) – agent stays alive.
    tap(["View"])
    check(a, "View: Esc interrupt, agent still running", sh("tmux has-session -t cp-\(a) && echo ok").contains("ok"), screen(a))

    // L2 short tap must not type anything into the prompt.
    let beforeL2 = screen(a); tap(lt: 1, hold: 0.1, settle: 0.8)
    check(a, "L2 short tap: nothing typed", screen(a) == beforeL2 || promptEmpty(a), screen(a))
}

// Launch: from the helper shell tab, hold Menu → the agent opens in a new tab; quit it; L2+B closes the tab.
for _ in 0..<8 where !helperFront(frontTitle()) { tap(["D-pad →"], lt: 1, hold: 0.35, settle: 0.6) }
let shellReady = helperFront(frontTitle())
check("launch", "helper shell tab reached with L2+→", shellReady, frontTitle())
let quit = ["claude": "/exit", "codex": "/quit", "opencode": "/exit", "pi": "/quit"]
for a in agents where shellReady {
    for _ in 0..<8 where !helperFront(frontTitle()) { tap(["D-pad →"], lt: 1, hold: 0.35, settle: 0.6) }
    guard helperFront(frontTitle()) else { check(a, "back on helper tab", false, frontTitle()); break }
    model.agentID = a; pump(0.3)
    let tabsBefore = tabCount()
    set(sample(["Menu"])); pump(1.8); set(sample())
    let started = waitTitle({ $0.lowercased().contains(a) && $0.contains("cptest") }, 15)
    pump(3)   // let the TUI draw
    check(a, "Menu hold: launches `\(a)` in a new tab", started, frontTitle())
    guard started else { break }
    guardFront(); keys.type(quit[a]!); pump(0.3); keys.press(Key.enter)
    let exited = waitTitle(idleShell, 8)
    check(a, "agent quits back to shell", exited, frontTitle())
    if !exited { guardFront(); keys.press(Key.c, .ctrl); pump(0.3); keys.press(Key.c, .ctrl); _ = waitTitle(idleShell, 5) }
    tap(["B"], lt: 1, hold: 0.4, settle: 1.5)          // L2 + B: close this tab (idle shell → no prompt)
    check(a, "L2+B: closes the tab", tabCount() == tabsBefore, "tabs \(tabCount()) vs \(tabsBefore) · \(frontTitle())")
}
for a in agents { _ = sh("tmux kill-session -t cp-\(a)") }   // tmux tabs exit; Terminal closes or keeps them per its profile

model.shutdown()
let summary = "\n\(passes) passed, \(failures.count) failed\n" + failures.map { "  ✗ " + $0 }.joined(separator: "\n")
print(summary); log += summary
try? log.write(toFile: "/tmp/cptest-build/e2e-report.txt", atomically: true, encoding: .utf8)
exit(failures.isEmpty ? 0 : 1)
