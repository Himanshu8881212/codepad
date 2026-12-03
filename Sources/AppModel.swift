import AppKit
import SwiftUI
import GameController
import ServiceManagement
import AVFoundation
import UniformTypeIdentifiers

final class AppModel: ObservableObject {
    enum Panel: Equatable { case commands, confirm(String, Send) }

    @Published var controller: String?
    @Published var style = PadStyle.xbox
    @Published var permission = AXIsProcessTrusted()
    @Published var paused = false
    @Published var frontAgent: Agent?          // agent in the focused terminal; nil = no terminal in front
    @Published var status = "Ready"
    @Published var panel: Panel?
    @Published var menuIndex = 0
    @Published var micAllowed = Voice.micAllowed
    @Published var voiceState = Voice.State.loading
    @Published var step = 0             // onboarding page
    @Published var showControls = false // popover: controls list expanded
    @Published var keepAwake = UserDefaults.standard.object(forKey: "keepAwake") as? Bool ?? true {
        didSet { UserDefaults.standard.set(keepAwake, forKey: "keepAwake"); if keepAwake, let p = pad { nudge.send(p) } }   // feel it once when turned on
    }
    @Published var loginEnabled = SMAppService.mainApp.status == .enabled
    @Published var update = Updater.State.idle
    @Published var autoUpdate = UserDefaults.standard.object(forKey: "autoUpdate") as? Bool ?? true {
        didSet { UserDefaults.standard.set(autoUpdate, forKey: "autoUpdate"); if autoUpdate { updater.start() } else { updater.stop() } }
    }
    let updater = Updater()
    @Published var agentID = UserDefaults.standard.string(forKey: "agent") ?? "claude" {
        didSet { UserDefaults.standard.set(agentID, forKey: "agent"); refreshFront() }
    }
    @Published var onboarded = UserDefaults.standard.bool(forKey: "onboarded2") {
        didSet { UserDefaults.standard.set(onboarded, forKey: "onboarded2") }
    }
    /// Per agent, the buttons the user remapped (slot id → binding). Everything else uses the agent's defaults.
    @Published var custom: [String: [String: Bind]] = AppModel.loadProfile()?.agents ?? [:] { didSet { save() } }
    /// Per agent, fatalities the user added, changed or turned off (combo → binding).
    @Published var fatalityBinds: [String: [String: Bind]] = AppModel.loadProfile()?.fatalities ?? [:] { didSet { save() } }
    @Published var editAgentID = "claude"   // agent shown in the mapping editor
    @Published var editorMessage: String?
    @Published var newCombo = ""            // mapping editor: the fatality being added
    var openEditor: (() -> Void)?
    var onChange: (() -> Void)?
    var preferred: Agent { Agent.named(agentID) }
    var agent: Agent { frontAgent ?? preferred }

    // Controller state
    private let keyboard = Keyboard()
    private var pad: GCController?
    private var sample: PadSample?
    private var previous: [String: Bool] = [:]
    private var awake = KeepAwake(), nudge = Nudge(), lastInputAt: TimeInterval = 0
    private var ready = false, wasActive = false, suppressB = false
    private var b = KeyRepeat(), leftAxis = AxisLatch(), rightAxis = AxisLatch(), menu = MenuHold(), chord = TabChord(), combo = ComboInput()
    private var rt = TriggerGate(), lt = TriggerGate(pressAt: 0.45, releaseAt: 0.20), flow = FlowGesture()
    private var timer: Timer?
    let voice = Voice()
    private var triggerWas = false, submitAfterVoice = false
    private var recordingFor: NSRunningApplication?   // the terminal a recording is meant for
    private var lastSlowCheck: TimeInterval = 0, lastFrontCheck: TimeInterval = 0
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
    private var overlay: NSPanel?

    init() {
        GCController.shouldMonitorBackgroundEvents = true
        for name in [Notification.Name.GCControllerDidConnect, .GCControllerDidDisconnect] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.attachController() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refreshFront()
        }
        attachController()
        updater.onChange = { [weak self] in guard let self else { return }; self.update = self.updater.state; self.onChange?() }
        voice.onChange = { [weak self] in guard let self else { return }; self.voiceState = self.voice.state; self.onChange?() }
        voice.load()
        // 60 Hz drives time-based gestures (tap windows, holds, stick repeat). Button edges also arrive via callback.
        let t = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common); timer = t
    }

    // MARK: Settings

    /// First press: macOS's own dialog (its "Open System Settings" adds CodePad to the list). macOS shows that
    /// dialog once, so later presses go straight to the Accessibility settings instead of doing nothing.
    private var askedForAccessibility = false
    func requestAccessibility() {
        if askedForAccessibility, let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url); return
        }
        askedForAccessibility = true
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        permission = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }
    func setLogin(_ on: Bool) {
        do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
        catch { note("Open at Login: \(error.localizedDescription)") }
        loginEnabled = SMAppService.mainApp.status == .enabled
        if on && SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }
    func requestMic() {
        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined { Voice.requestMic { [weak self] ok in self?.micAllowed = ok } }
        else if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") { NSWorkspace.shared.open(url) }
    }
    func setPaused(_ on: Bool) { paused = on; resetInput(); closePanel(); note(on ? "Paused" : "Ready"); onChange?() }

    private func note(_ s: String) { if status != s { status = s } }

    // MARK: Polling

    private func attachController() {
        let found = GCController.controllers().first { $0.extendedGamepad != nil }
        guard found !== pad else { return }
        pad?.extendedGamepad?.valueChangedHandler = nil
        pad = found; sample = nil; previous = [:]; lastInputAt = now; resetInput()
        controller = found.map { $0.vendorName ?? "Controller" }; style = padStyle(found)
        found?.handlerQueue = .main
        found?.extendedGamepad?.valueChangedHandler = { [weak self, weak found] _, _ in
            guard let self, let found, self.pad === found, let s = readPad(found) else { return }
            self.lastInputAt = self.now; self.sample = s; self.process(s, at: self.now)
        }
        onChange?()
    }

    private func tick() {
        let t = now
        if t - lastSlowCheck >= 1 {
            lastSlowCheck = t
            let trusted = AXIsProcessTrusted(); if trusted != permission { permission = trusted; resetInput(); onChange?() }
            if Voice.micAllowed != micAllowed { micAllowed = Voice.micAllowed }
            if pad == nil || !GCController.controllers().contains(where: { $0 === pad }) { attachController() }
            if keepAwake, let p = pad, awake.due(now: t, lastInput: lastInputAt) { nudge.send(p) }
        }
        if t - lastFrontCheck >= 0.25 { lastFrontCheck = t; refreshFront() }   // titles change without app switches
        if let s = sample { process(s, at: t) }
    }

    func refreshFront() {
        let next = Front.terminal().map { Agent.detect(title: $0.title) ?? preferred }
        if next?.id != frontAgent?.id { frontAgent = next; onChange?() }
    }

    private func resetInput() {
        voice.cancel(); recordingFor = nil; submitAfterVoice = false; triggerWas = false; flow.reset(); b.reset(); leftAxis.reset(); rightAxis.reset(); menu.reset(); chord.reset(); combo = ComboInput()
        rt.reset(); lt.reset(); ready = false; suppressB = false
    }

    // MARK: Input

    private func process(_ s: PadSample, at t: TimeInterval) {
        var buttons = s.buttons; buttons["R2"] = rt.sample(s.rt)
        let down = Set(buttons.filter { $0.value && previous[$0.key] != true }.keys)
        previous = buttons
        // Last onboarding page: A finishes, whatever was pressed before.
        if !onboarded && step == 3 && down.contains("A") { setLogin(true); onboarded = true; return }

        let active = !paused && permission && (frontAgent != nil || panel != nil)
        if !active { if wasActive { resetInput() }; wasActive = false; return }
        if !wasActive { wasActive = true; ready = false }
        // After focus/connection changes, wait for a neutral pad so a held button never fires.
        guard ready else { if s.neutral { ready = true }; return }

        if let m = menu.update(pressed: buttons["Menu"] == true, now: t) {
            if m == .launch { launch() } else if panel != nil { closePanel() } else if !flow.held && !flow.handsFree { showPanel(.commands) }
        }
        if panel != nil { panelInput(s, down: down, at: t); return }

        let trigger = lt.sample(s.lt), bHeld = buttons["B"] == true
        if trigger && bHeld { suppressB = true; b.reset() } else if !bHeld { suppressB = false }
        // Start the mic on the trigger's edge so the first word isn't lost while the chord arbitrates.
        if trigger && !triggerWas && !voice.recording { beginRecording() }
        triggerWas = trigger
        // Fatalities: while L2 is held, any combo button starts one, except ← → which switch tabs when pressed first.
        if trigger && !flow.handsFree {
            for name in down.sorted() {
                guard let input = Fatality.buttons[name], combo.active || (input != "←" && input != "→") else { continue }
                if !combo.active { voice.cancel(); flow.reset(); chord.claim() }
                if let r = combo.press(input, combos: Set(fatalities(agent).keys)) { fatality(r) }
                else { note(padCombo(combo.inputs.joined(separator: " ")) + " …") }
            }
        }
        let comboHeld = combo.active
        let actions = chord.update(lt: trigger, left: !comboHeld && buttons["D-pad ←"] == true, right: !comboHeld && buttons["D-pad →"] == true,
                                   back: !comboHeld && bHeld, handsFree: flow.handsFree, now: t)
        if !trigger && comboHeld {
            if let r = combo.release(combos: Set(fatalities(agent).keys)) { fatality(r) }
            ready = false   // buttons still held from the combo must not fire their own actions
        }
        let chordUsed = actions.contains { $0 == .tabLeft || $0 == .tabRight || $0 == .closeTab }
        let listening = "Listening · tap \(style.name("L2")) to stop"
        for a in actions {
            switch a {
            case .voiceDown: flow.press(t); note(flow.handsFree ? listening : "Listening…")
            case .voiceUp:
                flow.release(t)
                if chordUsed { voice.cancel() } else if !flow.handsFree { finishRecording() }
            case .voiceTap:   // short tap: first of a double-tap, or the tap that ends hands-free
                let wasHandsFree = flow.handsFree
                flow.press(t); flow.release(t)
                if flow.handsFree { note(listening) } else if wasHandsFree { finishRecording() } else { voice.cancel() }
            case .tabLeft: voice.cancel(); keyboard.press(Key.prevTab)
            case .tabRight: voice.cancel(); keyboard.press(Key.nextTab)
            case .closeTab: voice.cancel(); suppressB = true; b.reset(); keyboard.press(Key.w, .cmd)
            case .resume: fire(Slot.named("left")!)
            case .newSession: fire(Slot.named("right")!)
            case .waitForDictation: note("Finish speaking first · tap \(style.name("L2")) to stop")
            }
        }

        if !suppressB, b.update(pressed: bHeld && !trigger, now: t) { keyboard.press(Key.deleteWord) }
        if down.contains("View") && !trigger { interrupt() }
        guard !trigger, !bHeld else { return }

        for name in down.sorted() {
            if name == "A" { submit() }
            else if let slot = Slot.forButton(name), slot.id != "left", slot.id != "right" { fire(slot) }   // ← → come through the L2 chord
        }
        if let d = leftAxis.update(x: s.lx, y: s.ly, now: t), !flow.held { keyboard.press(Key.arrow(d)) }
        if let d = rightAxis.update(x: s.rx, y: s.ry, now: t, repeats: false), !flow.held {
            switch d { case .up: keyboard.press(Key.pageUp); case .down: keyboard.press(Key.pageDown)
                       case .left: perform(.diff); case .right: perform(.details) }
        }
    }

    private func panelInput(_ s: PadSample, down: Set<String>, at t: TimeInterval) {
        if let d = leftAxis.update(x: s.lx, y: s.ly, now: t) { move(d) }
        if down.contains("D-pad ↑") { move(.up) }; if down.contains("D-pad ↓") { move(.down) }
        if down.contains("A") { choose() }; if down.contains("B") { closePanel() }
    }
    private func move(_ d: Direction) {
        guard panel == .commands else { return }
        if d == .up { menuIndex = max(0, menuIndex - 1) } else if d == .down { menuIndex = min(agent.menu.count - 1, menuIndex + 1) }
    }

    private func interrupt() {
        guard !flow.held, !flow.handsFree else { note("Stop dictation first"); return }
        keyboard.press(Key.escape); note("Interrupted")
    }

    /// Nothing is sent while recording or while a transcript is still on its way.
    private var voiceIdle: Bool { !flow.held && !flow.handsFree && !voice.recording && voice.pending == 0 }

    private func submit() {
        if voice.pending > 0 && !voice.recording { submitAfterVoice = true; note("Submitting after transcription…"); return }
        guard voiceIdle else { note("Finish speaking first"); return }
        keyboard.press(Key.enter)
    }

    // MARK: Voice

    private func beginRecording() {
        if case .failed(let why) = voiceState { note("Voice unavailable: \(why)"); return }
        guard voice.start() else { note(micAllowed ? "Microphone unavailable" : "Allow the microphone in CodePad to talk"); return }
        recordingFor = NSWorkspace.shared.frontmostApplication
    }

    private func finishRecording() {
        let audio = voice.stop(), target = recordingFor
        recordingFor = nil
        guard !audio.isEmpty else { return }
        note(voiceState == .loading ? "Preparing voice model (first launch only)…" : "Transcribing…")
        voice.transcribe(audio) { [weak self] result in
            guard let self else { return }
            switch result {
            case .failure(let error): self.submitAfterVoice = false; self.note("Couldn't transcribe: \(error.localizedDescription)")
            case .success(let text) where text.isEmpty: self.submitAfterVoice = false; self.note("Didn't catch that")
            case .success(let text):
                // Type only into the terminal it was spoken to; otherwise keep it on the clipboard so nothing is lost.
                if NSWorkspace.shared.frontmostApplication == target, self.frontAgent != nil, !self.paused {
                    self.keyboard.type(text); self.note("“\(text)”")
                    if self.submitAfterVoice { DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self.keyboard.press(Key.enter) } }
                } else {
                    NSPasteboard.general.clearContents(); NSPasteboard.general.setString(text, forType: .string)
                    self.note("Focus changed · transcript copied to clipboard")
                }
                self.submitAfterVoice = false
            }
        }
    }

    /// A remappable button: the user's binding for this agent if there is one, otherwise the default action.
    private func fire(_ slot: Slot) {
        guard let send = custom[agent.id]?[slot.id]?.send else { perform(slot.action); return }
        guard voiceIdle else { note("Finish speaking first"); return }
        deliver(send); note(send.label)
    }

    // MARK: Fatalities

    /// The agent's fatalities: built-ins, then the user's additions and changes (an empty binding turns one off).
    func fatalities(_ agent: Agent) -> [String: MenuEntry] {
        var out = Fatality.defaults(agent)
        for (combo, bind) in fatalityBinds[agent.id] ?? [:] { out[combo] = bind.send.map { MenuEntry(title: $0.label, send: $0) } }
        return out
    }
    /// Every combo the editor lists for an agent, including turned-off built-ins.
    func fatalityCombos(_ agent: Agent) -> [String] {
        Set(Fatality.defaults(agent).keys).union((fatalityBinds[agent.id] ?? [:]).keys).sorted()
    }
    func fatalityBind(_ combo: String, for agent: Agent) -> Bind {
        fatalityBinds[agent.id]?[combo] ?? Fatality.defaults(agent)[combo].map { Bind($0.send) } ?? Bind(command: "")
    }
    /// Stores a fatality; nil deletes a user's combo (or restores a built-in), the built-in's own binding drops the override.
    func setFatality(_ bind: Bind?, _ combo: String, for agent: Agent) {
        var binds = fatalityBinds[agent.id] ?? [:]
        binds[combo] = bind == Fatality.defaults(agent)[combo].map({ Bind($0.send) }) ? nil : bind
        fatalityBinds[agent.id] = binds.isEmpty ? nil : binds
    }
    /// Combo names as this pad labels them: "↓ ↓ X" reads "↓ ↓ □" on a PlayStation pad.
    func padCombo(_ combo: String) -> String { combo.split(separator: " ").map { style.name(String($0)) }.joined(separator: " ") }

    private func fatality(_ r: ComboResult) {
        switch r {
        case .miss(let s): note("No fatality: \(padCombo(s))")
        case .fire(let s):
            guard let f = fatalities(agent)[s] else { return }
            guard voice.pending == 0 else { note("Finish speaking first"); return }
            deliver(f.send); note("Fatality! \(f.title)")
            if let p = pad { nudge.send(p, intensity: 1, duration: 0.3) }
        }
    }

    // MARK: Custom mappings

    func binding(_ slot: Slot, for agent: Agent) -> Bind? { custom[agent.id]?[slot.id] ?? agent.map[slot.action].map(Bind.init) }
    func isCustom(_ slot: Slot, for agent: Agent) -> Bool { custom[agent.id]?[slot.id] != nil }
    /// Stores a binding; one identical to the default (or empty) removes the override.
    func setBinding(_ bind: Bind?, _ slot: Slot, for agent: Agent) {
        var binds = custom[agent.id] ?? [:]
        let isDefault = bind == agent.map[slot.action].map(Bind.init) || (bind?.command ?? bind?.text ?? bind?.keys ?? "").isEmpty
        binds[slot.id] = isDefault ? nil : bind
        custom[agent.id] = binds.isEmpty ? nil : binds
    }
    private static func loadProfile() -> Profile? {
        UserDefaults.standard.data(forKey: "bindings").flatMap { try? Profile.load($0) }
    }
    private var profile: Profile { Profile(name: "Mine", agents: custom, fatalities: fatalityBinds.isEmpty ? nil : fatalityBinds) }
    private func save() { UserDefaults.standard.set(profile.data(), forKey: "bindings") }

    func exportProfile() {
        let panel = NSSavePanel(); panel.nameFieldStringValue = "My CodePad profile.codepad.json"; panel.allowedContentTypes = [.json]
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let name = url.deletingPathExtension().deletingPathExtension().lastPathComponent
        do { var p = profile; p.name = name; try p.data().write(to: url); editorMessage = "Saved “\(name)”" }
        catch { editorMessage = "Export failed: \(error.localizedDescription)" }
    }
    /// Replaces the current mappings with a profile's. Returns an error message, or nil on success.
    @discardableResult func importProfile() -> String? {
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.json]; panel.allowsMultipleSelection = false
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        do { let p = try Profile.load(try Data(contentsOf: url)); custom = p.agents; fatalityBinds = p.fatalities ?? [:]; editorMessage = "Imported “\(p.name)”"; return nil }
        catch { let m = error.localizedDescription; editorMessage = m; return m }
    }

    func perform(_ action: Action) {
        guard voiceIdle else { note("Finish speaking first"); return }
        guard let send = agent.map[action] else { note("\(action.title) isn't available in \(agent.name)"); return }
        if action == .newChat { showPanel(.confirm("Start a new chat?", send)); return }
        deliver(send); note(action.title)
    }

    private func deliver(_ send: Send) {
        switch send {
        case .keys(let strokes): strokes.forEach(keyboard.press)
        case .prefix(let text): keyboard.type(text)
        case .command(let text):
            keyboard.type(text)
            // A separate Return, so TUIs don't read "/cmd\r" as a single pasted chunk.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in self?.keyboard.press(Key.enter) }
        }
    }

    // MARK: Launch

    func launch() {
        guard voiceIdle else { note("Finish speaking first"); return }
        let target = agent
        closePanel()
        if let front = NSWorkspace.shared.frontmostApplication, Terminals.tabbed.contains(front.bundleIdentifier ?? "") {
            keyboard.press(Key.t, .cmd)   // new tab inherits the current directory
            waitForShell(in: front, attempt: 0) { [weak self] in
                guard let self else { return }
                self.keyboard.type(target.launch)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self.keyboard.press(Key.enter) }
            }
        } else {
            do { try Launcher.openInTerminal(target) } catch { note("Couldn't open Terminal: \(error.localizedDescription)"); return }
        }
        note("Starting \(target.name)…")
    }

    /// Text typed while a shell is still starting can be swallowed by its startup scripts,
    /// so wait until the new tab's title shows an idle shell (Terminal: "-zsh", not "python ◂ -zsh").
    // ponytail: title heuristic; terminals that don't show the process fall back to the 6 s timeout.
    private func waitForShell(in app: NSRunningApplication, attempt: Int, then run: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            guard let self else { return }
            guard NSWorkspace.shared.frontmostApplication == app, let title = Front.terminal()?.title else { self.note("Launch cancelled: focus changed"); return }
            let idle = attempt >= 2 && !title.contains("◂") &&
                title.range(of: "(^|[^a-z])-?(zsh|bash|fish|sh)($|[^a-z])", options: .regularExpression) != nil
            if idle || attempt >= 24 { run() } else { self.waitForShell(in: app, attempt: attempt + 1, then: run) }
        }
    }

    // MARK: Panel (non-activating: the terminal keeps keyboard focus)

    func showPanel(_ p: Panel) {
        menuIndex = 0; panel = p
        if overlay == nil {
            let w = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 380, height: 460),
                            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView], backing: .buffered, defer: false)
            w.isFloatingPanel = true; w.level = .floating; w.backgroundColor = .clear; w.isOpaque = false; w.hasShadow = true
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]; w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: CommandPanel(model: self))
            overlay = w
        }
        overlay?.center(); overlay?.orderFrontRegardless()
    }
    func closePanel() {
        guard panel != nil else { return }
        overlay?.orderOut(nil); panel = nil
        chord.reset(); b.reset(); leftAxis.reset(); ready = false   // the A/B that closed it must not also reach the terminal
    }
    func choose(_ index: Int? = nil) {
        switch panel {
        case .commands:
            let entries = agent.menu, i = index ?? menuIndex
            guard entries.indices.contains(i) else { return }
            closePanel(); deliver(entries[i].send); note(entries[i].title)
        case .confirm(let title, let send): closePanel(); deliver(send); note(title.replacingOccurrences(of: "?", with: ""))
        case nil: break
        }
    }

    #if SIMULATE
    /// Test-only (built with -D SIMULATE): feed a synthetic pad state through the real input pipeline.
    func simulate(_ s: PadSample) { sample = s; process(s, at: now) }
    var lastStatus: String { status }
    #endif

    func shutdown() { voice.cancel(); timer?.invalidate() }
}
