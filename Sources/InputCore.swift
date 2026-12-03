import Foundation

// Pure gesture + agent logic. No AppKit, so Tests/CoreTests.swift compiles it unchanged.

// MARK: - Gestures

/// B: press deletes a word; keep holding to keep deleting (faster after a second). Nothing else lives on B,
/// so a fumbled double or triple tap only ever costs a word or three.
struct KeyRepeat {
    let delay: TimeInterval = 0.4, slow: TimeInterval = 0.12, fast: TimeInterval = 0.05, rampAfter: TimeInterval = 1.4
    private var since: TimeInterval?, next: TimeInterval = 0
    mutating func update(pressed: Bool, now: TimeInterval) -> Bool {
        guard pressed else { since = nil; return false }
        guard let start = since else { since = now; next = now + delay; return true }
        guard now >= next else { return false }
        next = now + (now - start >= rampAfter ? fast : slow); return true
    }
    mutating func reset() { since = nil }
}

/// Controllers power off after ~15 min without input. When the pad has been idle for `every` seconds,
/// say so, and CodePad sends a faint haptic tick, which counts as activity for the pad.
struct KeepAwake {
    let every: TimeInterval
    private var last: TimeInterval = -.infinity
    init(every: TimeInterval = 240) { self.every = every }
    mutating func due(now: TimeInterval, lastInput: TimeInterval) -> Bool {
        guard now - max(lastInput, last) >= every else { return false }
        last = now; return true
    }
}

enum Direction: String { case up, down, left, right }

struct AxisLatch {
    private(set) var direction: Direction?
    private var repeatAt: TimeInterval = 0
    mutating func update(x: Float, y: Float, now: TimeInterval, repeats: Bool = true) -> Direction? {
        let m = max(abs(x), abs(y))
        if m <= 0.33 { direction = nil; return nil }
        guard m >= 0.70, abs(abs(x) - abs(y)) >= 0.15 else { return nil }
        let next: Direction = abs(x) > abs(y) ? (x > 0 ? .right : .left) : (y > 0 ? .up : .down)
        if let current = direction {
            guard current == next, repeats, now >= repeatAt else { return nil }
            repeatAt = now + 0.14; return current
        }
        direction = next; repeatAt = now + 0.34; return next
    }
    mutating func reset() { self = AxisLatch() }
}

struct TriggerGate {
    let pressAt: Float, releaseAt: Float
    private(set) var pressed = false
    init(pressAt: Float = 0.60, releaseAt: Float = 0.25) { self.pressAt = pressAt; self.releaseAt = releaseAt }
    mutating func sample(_ v: Float) -> Bool {
        if pressed { if v < releaseAt { pressed = false } } else if v >= pressAt { pressed = true }
        return pressed
    }
    mutating func reset() { pressed = false }
}

/// Push-to-talk on L2: hold to talk; double-tap for hands-free, tap again to stop.
struct FlowGesture {
    private(set) var held = false, handsFree = false
    private var pressedAt: TimeInterval = 0, lastShort: TimeInterval?, stopping = false
    mutating func press(_ now: TimeInterval) {
        guard !held else { return }; held = true; pressedAt = now
        if handsFree { handsFree = false; lastShort = nil; stopping = true }
        else if let last = lastShort, now - last < 0.50 { handsFree = true; lastShort = nil }
    }
    mutating func release(_ now: TimeInterval) {
        guard held else { return }; held = false
        lastShort = (!handsFree && !stopping && now - pressedAt < 0.50) ? pressedAt : nil
        stopping = false
    }
    mutating func reset() { self = FlowGesture() }
}

enum MenuAction: Equatable { case tap, launch }
struct MenuHold {
    let holdSeconds: TimeInterval = 1.5
    private var downAt: TimeInterval?, fired = false
    mutating func update(pressed: Bool, now: TimeInterval) -> MenuAction? {
        if pressed {
            guard let began = downAt else { downAt = now; fired = false; return nil }
            if !fired, now - began >= holdSeconds { fired = true; return .launch }
            return nil
        }
        guard let began = downAt else { return nil }
        defer { reset() }
        return fired ? nil : now - began >= holdSeconds ? .launch : .tap
    }
    mutating func reset() { downAt = nil; fired = false }
}

/// L2 + D-pad ←/→ switches tabs, L2 + B closes one. A short grace window keeps a
/// plain L2 hold for dictation and a plain D-pad press for its own action.
enum TabInputAction: Equatable { case voiceDown, voiceUp, voiceTap, tabLeft, tabRight, closeTab, resume, newSession, waitForDictation }
struct TabChord {
    let grace: TimeInterval = 0.24
    private enum Mode { case idle, pending, dictating, switching }
    private var mode = Mode.idle
    private var ltWas = false, leftWas = false, rightWas = false, backWas = false
    private var started: TimeInterval = 0, queued: Direction?, deadline: TimeInterval = 0

    mutating func update(lt: Bool, left: Bool, right: Bool, back: Bool = false, handsFree: Bool, now: TimeInterval) -> [TabInputAction] {
        var out: [TabInputAction] = []
        let ltDown = lt && !ltWas, ltUp = !lt && ltWas
        let leftDown = left && !leftWas, rightDown = right && !rightWas, backDown = back && !backWas
        ltWas = lt; leftWas = left; rightWas = right; backWas = back
        func tab(_ d: Direction) -> TabInputAction { d == .left ? .tabLeft : .tabRight }
        if ltDown {
            started = now
            if handsFree { queued = nil; mode = .dictating; out.append(.voiceDown) }   // tap L2 stops hands-free
            else if back { queued = nil; mode = .switching; out.append(.closeTab) }
            else if let d = queued, now <= deadline { queued = nil; mode = .switching; out.append(tab(d)) }
            else { queued = nil; mode = .pending }
        }
        if backDown && lt && !ltDown {
            if handsFree { out.append(.waitForDictation) }
            else { if mode == .dictating { out.append(.voiceUp) }; mode = .switching; queued = nil; out.append(.closeTab) }
        }
        if leftDown != rightDown && !(lt && back) {
            let d: Direction = leftDown ? .left : .right
            if handsFree { out.append(.waitForDictation) }
            else if lt { if mode == .dictating { out.append(.voiceUp) }; mode = .switching; queued = nil; out.append(tab(d)) }
            else { queued = d; deadline = now + grace }
        }
        if lt, mode == .pending, now - started >= grace { mode = .dictating; out.append(.voiceDown) }
        if ltUp {
            if mode == .dictating { out.append(.voiceUp) } else if mode == .pending { out.append(.voiceTap) }
            mode = .idle
        }
        if !lt, let d = queued, now >= deadline || (!left && !right) {
            queued = nil
            if !handsFree { out.append(d == .left ? .resume : .newSession) }
        }
        return out
    }
    /// A fatality took over this L2 hold: no dictation, no tab switching, a silent release.
    mutating func claim() { mode = .switching; queued = nil }
    mutating func reset() { self = TabChord() }
}

// MARK: - Fatalities: hold L2, then a button combo

enum Fatality {
    /// Pad buttons a combo can use, and how a combo spells them. B (close tab) and the triggers stay out.
    static let buttons: [String: String] = ["D-pad ↑": "↑", "D-pad ↓": "↓", "D-pad ←": "←", "D-pad →": "→",
                                            "A": "A", "X": "X", "Y": "Y", "L1": "L1", "R1": "R1"]
    private static let aliases: [String: String] = ["up": "↑", "down": "↓", "left": "←", "right": "→", "lb": "L1", "rb": "R1",
                                                    "cross": "A", "✕": "A", "square": "X", "□": "X", "triangle": "Y", "△": "Y"]
    /// "down down x", "↓ ↓ X" → "↓ ↓ X". Nil unless 2–6 known buttons that don't start with ← or →,
    /// because L2 + ←/→ already switches tabs.
    static func parse(_ text: String) -> String? {
        let known = Set(buttons.values)
        var out: [String] = []
        for word in text.split(whereSeparator: { $0 == " " || $0 == "," }).map(String.init) {
            let name = aliases[word.lowercased()] ?? word.uppercased()
            guard known.contains(name) else { return nil }
            out.append(name)
        }
        guard (2...6).contains(out.count), out[0] != "←", out[0] != "→" else { return nil }
        return out.joined(separator: " ")
    }

    /// Built-in fatalities: a combo and the agent's menu command it runs, where the agent has one.
    static let starters: [(combo: String, titles: [String])] = [
        ("↓ ↓ X", ["Compact"]), ("↑ ↑ Y", ["Copy response"]), ("↓ ← A", ["Rewind", "Undo"]), ("↑ ↓ ↑ ↓ A", ["Status", "Session info"])]
    static func defaults(_ agent: Agent) -> [String: MenuEntry] {
        var out: [String: MenuEntry] = [:]
        for s in starters { if let e = agent.menu.first(where: { s.titles.contains($0.title) }) { out[s.combo] = e } }
        return out
    }
}

enum ComboResult: Equatable { case fire(String), miss(String) }

/// The buttons pressed during one L2 hold. A combo fires as soon as nothing longer could still match;
/// one that is the start of a longer combo fires when L2 is released.
struct ComboInput {
    private(set) var inputs: [String] = []
    private var done = false
    var active: Bool { !inputs.isEmpty }

    mutating func press(_ input: String, combos: Set<String>) -> ComboResult? {
        guard !done else { return nil }
        inputs.append(input)
        let s = inputs.joined(separator: " "), longer = combos.contains { $0.hasPrefix(s + " ") }
        if longer { return nil }
        done = true
        return combos.contains(s) ? .fire(s) : .miss(s)
    }
    mutating func release(combos: Set<String>) -> ComboResult? {
        defer { self = ComboInput() }
        guard !done, active else { return nil }
        let s = inputs.joined(separator: " ")
        return combos.contains(s) ? .fire(s) : .miss(s)
    }
}

// MARK: - Keys

struct Mods: OptionSet, Hashable { let rawValue: Int
    static let ctrl = Mods(rawValue: 1), shift = Mods(rawValue: 2), cmd = Mods(rawValue: 4), alt = Mods(rawValue: 8) }
struct Stroke: Hashable { let code: UInt16; var mods: Mods = [] }
enum Key {
    static let enter: UInt16 = 36, escape: UInt16 = 53, backspace: UInt16 = 51, tab: UInt16 = 48
    static let up: UInt16 = 126, down: UInt16 = 125, left: UInt16 = 123, right: UInt16 = 124
    static let pageUp: UInt16 = 116, pageDown: UInt16 = 121
    static let c: UInt16 = 8, e: UInt16 = 14, k: UInt16 = 40, o: UInt16 = 31, p: UInt16 = 35, s: UInt16 = 1
    static let t: UInt16 = 17, u: UInt16 = 32, w: UInt16 = 13, x: UInt16 = 7
    static func arrow(_ d: Direction) -> UInt16 { switch d { case .up: return up; case .down: return down; case .left: return left; case .right: return right } }
    // Readline editing: works in all four agents' prompt editors.
    static let deleteWord = Stroke(code: w, mods: .ctrl)   // ⌃W: every agent's readline-style word rubout
    static let clearDraft: [Stroke] = [Stroke(code: e, mods: .ctrl)] + Array(repeating: Stroke(code: u, mods: .ctrl), count: 16) + Array(repeating: Stroke(code: k, mods: .ctrl), count: 16)
    // ⌃⇥ / ⌃⇧⇥ switch tabs in Terminal, iTerm2, Ghostty, WezTerm, kitty, Warp and editors.
    // (Terminal ignores a synthetic ⌘⇧], verified end to end.)
    static let prevTab = Stroke(code: tab, mods: [.ctrl, .shift]), nextTab = Stroke(code: tab, mods: .ctrl)
}

/// Human-writable key names for custom bindings: "ctrl+o", "shift+tab", "ctrl+x ctrl+s", "esc".
enum KeyNames {
    static let codes: [String: UInt16] = [
        "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12, "w": 13, "e": 14, "r": 15,
        "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23, "=": 24, "9": 25, "7": 26, "-": 27, "8": 28, "0": 29,
        "]": 30, "o": 31, "u": 32, "[": 33, "i": 34, "p": 35, "l": 37, "j": 38, "'": 39, "k": 40, ";": 41, "\\": 42, ",": 43, "/": 44,
        "n": 45, "m": 46, ".": 47, "`": 50, "enter": Key.enter, "tab": Key.tab, "space": 49, "backspace": Key.backspace,
        "esc": Key.escape, "up": Key.up, "down": Key.down, "left": Key.left, "right": Key.right, "pageup": Key.pageUp, "pagedown": Key.pageDown]
    static let aliases: [String: String] = ["return": "enter", "escape": "esc", "delete": "backspace"]
    static let mods: [String: Mods] = ["ctrl": .ctrl, "control": .ctrl, "shift": .shift, "cmd": .cmd, "command": .cmd, "alt": .alt, "option": .alt, "opt": .alt]
    static func name(_ code: UInt16) -> String? { codes.first { $0.value == code }?.key }

    /// "ctrl+x ctrl+s" → two strokes; nil if any part is unknown.
    static func parse(_ text: String) -> [Stroke]? {
        let chords = text.lowercased().split(separator: " ").map(String.init)
        guard !chords.isEmpty else { return nil }
        var out: [Stroke] = []
        for chord in chords {
            var parts = chord.split(separator: "+").map(String.init)
            guard let keyName = parts.popLast(), let code = codes[aliases[keyName] ?? keyName] else { return nil }
            var m: Mods = []
            for p in parts { guard let mod = mods[p] else { return nil }; m.insert(mod) }
            out.append(Stroke(code: code, mods: m))
        }
        return out
    }
    static func format(_ strokes: [Stroke]) -> String {
        strokes.map { s in
            var parts: [String] = []
            if s.mods.contains(.ctrl) { parts.append("ctrl") }; if s.mods.contains(.alt) { parts.append("alt") }
            if s.mods.contains(.shift) { parts.append("shift") }; if s.mods.contains(.cmd) { parts.append("cmd") }
            return (parts + [name(s.code) ?? "?"]).joined(separator: "+")
        }.joined(separator: " ")
    }
}

// MARK: - Custom bindings and shareable profiles

/// One button's custom action, as written in a profile file: exactly one of the three.
struct Bind: Codable, Hashable {
    var command: String?   // typed, then Return: "/review", "/my-skill"
    var text: String?      // typed, no Return (you finish it by voice): "/goal "
    var keys: String?      // shortcut: "ctrl+o", "shift+tab", "ctrl+x ctrl+s"

    var send: Send? {
        if let c = command, !c.isEmpty, text == nil, keys == nil { return .command(c) }
        if let t = text, !t.isEmpty, command == nil, keys == nil { return .prefix(t) }
        if let k = keys, command == nil, text == nil, let strokes = KeyNames.parse(k) { return .keys(strokes) }
        return nil
    }
    var isEmpty: Bool { (command ?? text ?? keys ?? "").isEmpty }
    init(command: String? = nil, text: String? = nil, keys: String? = nil) { self.command = command; self.text = text; self.keys = keys }
    init(_ send: Send) {
        switch send {
        case .command(let c): self.init(command: c)
        case .prefix(let t): self.init(text: t)
        case .keys(let k): self.init(keys: KeyNames.format(k))
        }
    }
}

/// A button that can be remapped, and what it does out of the box.
struct Slot: Identifiable { let id: String, button: String, action: Action }
extension Slot {
    static let all: [Slot] = [
        Slot(id: "X", button: "X", action: .model), Slot(id: "Y", button: "Y", action: .thinking),
        Slot(id: "up", button: "D-pad ↑", action: .plan), Slot(id: "down", button: "D-pad ↓", action: .mode),
        Slot(id: "left", button: "D-pad ←", action: .resume), Slot(id: "right", button: "D-pad →", action: .newChat),
        Slot(id: "RT", button: "R2", action: .steer), Slot(id: "LB", button: "L1", action: .goal),
        Slot(id: "RB", button: "R1", action: .loop), Slot(id: "RS", button: "R3", action: .side), Slot(id: "LS", button: "L3", action: .usage)]
    static func named(_ id: String) -> Slot? { all.first { $0.id == id } }
    static func forButton(_ button: String) -> Slot? { all.first { $0.button == button } }
}

/// A shareable controller profile: per agent, the buttons that differ from the defaults.
struct Profile: Codable, Equatable {
    var codepad = 1
    var name: String
    var agents: [String: [String: Bind]]
    /// Per agent, combo ("↓ ↓ X") → binding. An empty binding turns a built-in fatality off.
    var fatalities: [String: [String: Bind]]? = nil

    enum ImportError: LocalizedError {
        case notAProfile, invalid([String])
        var errorDescription: String? {
            switch self {
            case .notAProfile: return "This isn't a CodePad profile."
            case .invalid(let what): return "Can't use: " + what.joined(separator: ", ")
            }
        }
    }
    /// Decodes and checks a profile file; unknown agents or buttons and bad bindings are rejected by name.
    static func load(_ data: Data) throws -> Profile {
        guard let p = try? JSONDecoder().decode(Profile.self, from: data), p.codepad == 1 else { throw ImportError.notAProfile }
        var bad: [String] = []
        for (agent, binds) in p.agents {
            guard Agent.all.contains(where: { $0.id == agent }) else { bad.append("agent \(agent)"); continue }
            for (slot, bind) in binds where Slot.named(slot) == nil || bind.send == nil { bad.append("\(agent).\(slot)") }
        }
        for (agent, combos) in p.fatalities ?? [:] {
            guard Agent.all.contains(where: { $0.id == agent }) else { bad.append("agent \(agent)"); continue }
            for (combo, bind) in combos where Fatality.parse(combo) != combo || (bind.send == nil && !bind.isEmpty) {
                bad.append("\(agent) fatality \(combo)")
            }
        }
        if !bad.isEmpty { throw ImportError.invalid(bad.sorted()) }
        return p
    }
    func data() -> Data {
        let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return (try? e.encode(self)) ?? Data()
    }
}

// MARK: - Agents

enum Send: Hashable {
    case command(String)   // type it, then Return
    case prefix(String)    // type it and wait for dictation
    case keys([Stroke])
    var label: String {
        switch self {
        case .command(let s): return s
        case .prefix(let s): return s.trimmingCharacters(in: .whitespaces) + " …"
        case .keys(let k): return k.map(Self.name).joined(separator: " ")
        }
    }
    private static func name(_ s: Stroke) -> String {
        var out = ""
        if s.mods.contains(.ctrl) { out += "⌃" }; if s.mods.contains(.alt) { out += "⌥" }
        if s.mods.contains(.shift) { out += "⇧" }; if s.mods.contains(.cmd) { out += "⌘" }
        let symbols: [String: String] = ["enter": "↩", "tab": "⇥", "esc": "esc", "space": "space", "backspace": "⌫", "up": "↑", "down": "↓", "left": "←", "right": "→"]
        let n = KeyNames.name(s.code) ?? "?"
        return out + (symbols[n] ?? n.uppercased())
    }
}

enum Action: String, CaseIterable {
    case model, thinking, plan, mode, resume, newChat, usage, diff, details, goal, loop, side, steer
    var title: String {
        switch self {
        case .model: return "Model"; case .thinking: return "Thinking / effort"; case .plan: return "Plan"
        case .mode: return "Mode & permissions"; case .resume: return "Resume session"; case .newChat: return "New chat"
        case .usage: return "Usage"; case .diff: return "Diff"; case .details: return "Expand details"
        case .goal: return "Goal"; case .loop: return "Loop"; case .side: return "Side question"; case .steer: return "Steer"
        }
    }
}

struct MenuEntry: Hashable { let title: String; let send: Send }

struct Agent: Identifiable, Hashable {
    let id: String, name: String, launch: String
    let map: [Action: Send]
    let menu: [MenuEntry]

    static func == (a: Agent, b: Agent) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }

    private static func cmd(_ s: String) -> Send { .command(s) }
    private static func keys(_ s: Stroke...) -> Send { .keys(s) }
    private static let enter = Stroke(code: Key.enter), shiftTab = Stroke(code: Key.tab, mods: .shift)

    static let claude = Agent(id: "claude", name: "Claude Code", launch: "claude", map: [
        .model: cmd("/model"), .thinking: cmd("/effort"), .plan: cmd("/plan"), .mode: keys(shiftTab),
        .resume: cmd("/resume"), .newChat: cmd("/clear"), .usage: cmd("/usage"), .diff: cmd("/diff"),
        .details: keys(Stroke(code: Key.o, mods: .ctrl)), .goal: .prefix("/goal "), .loop: .prefix("/loop "),
        .side: .prefix("/btw "), .steer: keys(Stroke(code: Key.x, mods: .ctrl), Stroke(code: Key.s, mods: .ctrl))],
        menu: [.init(title: "Rewind", send: cmd("/rewind")), .init(title: "Compact", send: cmd("/compact")),
               .init(title: "Context", send: cmd("/context")), .init(title: "Status", send: cmd("/status")),
               .init(title: "Copy response", send: cmd("/copy")), .init(title: "Rename", send: .prefix("/rename ")),
               .init(title: "Permissions", send: cmd("/permissions")), .init(title: "Help", send: cmd("/help"))])

    static let codex = Agent(id: "codex", name: "Codex", launch: "codex", map: [
        .model: cmd("/model"), .thinking: cmd("/model"), .plan: cmd("/plan"), .mode: cmd("/permissions"),
        // no .diff: Codex's /diff pager only closes with "q", which a controller can't send safely
        .resume: cmd("/resume"), .newChat: cmd("/new"), .usage: cmd("/usage"),
        .goal: .prefix("/goal "), .side: .prefix("/side "), .steer: keys(enter)],
        menu: [.init(title: "Compact", send: cmd("/compact")), .init(title: "Status", send: cmd("/status")),
               .init(title: "Review changes", send: cmd("/review")), .init(title: "Copy response", send: cmd("/copy")),
               .init(title: "Fork chat", send: cmd("/fork")), .init(title: "Recap", send: cmd("/recap")),
               .init(title: "Rename", send: .prefix("/rename ")), .init(title: "Generate AGENTS.md", send: cmd("/init"))])

    static let opencode = Agent(id: "opencode", name: "OpenCode", launch: "opencode", map: [
        .model: cmd("/models"), .thinking: keys(Stroke(code: Key.t, mods: .ctrl)), .plan: keys(Stroke(code: Key.tab)),
        .mode: cmd("/agents"), .resume: cmd("/sessions"), .newChat: cmd("/new"),
        .side: .prefix("/btw "), .steer: keys(enter)],
        menu: [.init(title: "Undo", send: cmd("/undo")), .init(title: "Redo", send: cmd("/redo")),
               .init(title: "Compact", send: keys(Stroke(code: Key.x, mods: .ctrl), Stroke(code: Key.c))),
               .init(title: "Agents", send: cmd("/agents")), .init(title: "Open in editor", send: cmd("/editor")),
               .init(title: "Command palette", send: keys(Stroke(code: Key.p, mods: .ctrl)))])

    static let pi = Agent(id: "pi", name: "Pi", launch: "pi", map: [
        .model: cmd("/model"), .thinking: keys(shiftTab), .mode: cmd("/settings"), .resume: cmd("/resume"),
        .newChat: cmd("/new"), .usage: cmd("/session"), .details: keys(Stroke(code: Key.o, mods: .ctrl)), .steer: keys(enter)],
        menu: [.init(title: "Compact", send: cmd("/compact")), .init(title: "Session tree", send: cmd("/tree")),
               .init(title: "Fork", send: cmd("/fork")), .init(title: "Copy response", send: cmd("/copy")),
               .init(title: "Session info", send: cmd("/session")), .init(title: "Rename", send: .prefix("/name ")),
               .init(title: "Hotkeys", send: cmd("/hotkeys")), .init(title: "Reload", send: cmd("/reload"))])

    static let all = [claude, codex, opencode, pi]
    static func named(_ id: String) -> Agent { all.first { $0.id == id } ?? claude }

    /// Which agent a terminal window title shows. Agents set the title or the
    /// terminal shows the running process name; nil means "use the default".
    static func detect(title: String) -> Agent? {
        let t = title.lowercased()
        if t.contains("π") { return pi }
        for (agent, word) in [(opencode, "opencode"), (codex, "codex"), (claude, "claude"), (pi, "pi")] {
            if t.range(of: "(^|[^a-z0-9.])\(word)($|[^a-z0-9.])", options: .regularExpression) != nil { return agent }
        }
        return nil
    }
}

// MARK: - Controller layouts

enum PadStyle { case xbox, playstation
    /// Display names for the logical buttons (Apple maps both pads to the same elements).
    func name(_ button: String) -> String {
        guard self == .playstation else {
            return ["L1": "LB", "R1": "RB", "L2": "LT", "R2": "RT", "L3": "LS", "R3": "RS", "Menu": "☰", "View": "⧉"][button] ?? button
        }
        return ["A": "✕", "B": "○", "X": "□", "Y": "△", "Menu": "Options", "View": "Create"][button] ?? button
    }
}

// MARK: - Versions

enum Version {
    /// "2.10" is newer than "2.9.1"; missing parts count as 0.
    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }
}

// MARK: - Terminals

enum Terminals {
    /// Apps that open a new shell tab on ⌘T.
    static let tabbed: Set<String> = ["com.apple.Terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty", "com.github.wez.wezterm",
                                      "net.kovidgoyal.kitty", "dev.warp.Warp-Stable"]
    /// Also accept input in editors with an integrated terminal.
    static let all: Set<String> = tabbed.union(["org.alacritty", "com.microsoft.VSCode", "com.todesktop.230313mzl4w4u92", "dev.zed.Zed"])
}
