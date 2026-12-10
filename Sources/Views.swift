import SwiftUI
import AppKit

// MARK: - Glass primitives (Liquid Glass on macOS 26+, material fallback before)

struct Backdrop: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView(); v.material = .hudWindow; v.blendingMode = .behindWindow; v.state = .active; return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {}
}

extension View {
    @ViewBuilder func glass(_ radius: CGFloat = 20, tint: Color? = nil) -> some View {
        if #available(macOS 26, *) {
            glassEffect(tint.map { .regular.tint($0) } ?? .regular, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
        } else {
            background((tint ?? .clear).opacity(0.25), in: RoundedRectangle(cornerRadius: radius, style: .continuous))
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
        }
    }
    @ViewBuilder func noFocusRing() -> some View {
        if #available(macOS 14, *) { focusEffectDisabled() } else { self }
    }
    @ViewBuilder func glassButton(prominent: Bool = false) -> some View {
        if #available(macOS 26, *) {
            if prominent { buttonStyle(.glassProminent) } else { buttonStyle(.glass) }
        } else {
            if prominent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
        }
    }
}

private struct Keycap: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 11, weight: .semibold, design: .rounded)).lineLimit(1)
            .padding(.horizontal, 8).frame(minWidth: 30, minHeight: 22)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(.background.opacity(0.7)))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(.primary.opacity(0.12)))
            .shadow(color: .black.opacity(0.12), radius: 0.5, y: 1).fixedSize()
    }
}

private struct Dot: View {
    let on: Bool
    var body: some View { Circle().fill(on ? Color.green : Color.secondary.opacity(0.5)).frame(width: 8, height: 8) }
}

// MARK: - Onboarding: one question per screen, big targets, auto-advances

struct Onboarding: View {
    @ObservedObject var model: AppModel
    private let pages = 4
    var body: some View {
        ZStack {
            Backdrop().ignoresSafeArea()
            LinearGradient(colors: [Color(red: 0.16, green: 0.18, blue: 0.42).opacity(0.55), Color(red: 0.05, green: 0.35, blue: 0.5).opacity(0.25)],
                           startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                Group {
                    switch model.step {
                    case 0: welcome
                    case 1: page("keyboard.badge.ellipsis", "Let CodePad press keys",
                                 "It types into your terminal for you. Turn on CodePad in the list that opens.",
                                 done: model.permission, button: "Open Settings", action: model.requestAccessibility)
                    case 2: page("mic.fill", "Talk instead of typing",
                                 "Hold the left trigger and speak. Voice is turned into text right on this Mac.",
                                 done: model.micAllowed, button: "Allow Microphone", action: model.requestMic, skippable: true)
                    default: controllerPage
                    }
                }
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
                .id(model.step)
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    ForEach(0..<pages, id: \.self) { i in
                        Capsule().fill(i == model.step ? Color.primary : Color.primary.opacity(0.2)).frame(width: i == model.step ? 22 : 8, height: 8)
                    }
                }.padding(.bottom, 26)
            }
            .padding(.horizontal, 44)
        }
        .frame(width: 480, height: 560)
        .animation(.smooth(duration: 0.35), value: model.step)
        .onChange(of: model.permission) { _, on in if on && model.step == 1 { next() } }
        .onChange(of: model.micAllowed) { _, on in if on && model.step == 2 { next() } }
    }

    private var welcome: some View {
        VStack(spacing: 18) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 150, height: 150)
                .shadow(color: .cyan.opacity(0.35), radius: 30, y: 10)
            Text("CodePad").font(.system(size: 40, weight: .semibold))
            Text("Code with a controller.\nClaude Code, Codex, OpenCode and Pi.").font(.title3).multilineTextAlignment(.center).foregroundStyle(.secondary)
            big("Get Started") { next() }.padding(.top, 14)
        }
    }

    private func page(_ symbol: String, _ title: String, _ text: String, done: Bool, button: String,
                      action: @escaping () -> Void, skippable: Bool = false) -> some View {
        VStack(spacing: 18) {
            hero(done ? "checkmark" : symbol, done: done)
            Text(title).font(.system(size: 28, weight: .semibold)).multilineTextAlignment(.center)
            Text(text).font(.title3).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.75)).fixedSize(horizontal: false, vertical: true)
            if done { big("Continue") { next() }.padding(.top, 10) }
            else {
                big(button, action: action).padding(.top, 10)
                if skippable { Button("Not now") { next() }.buttonStyle(.plain).foregroundStyle(.secondary) }
            }
        }
    }

    private var controllerPage: some View {
        let connected = model.controller != nil
        return VStack(spacing: 18) {
            hero("gamecontroller.fill", done: connected)
            Text(connected ? "Press \(model.style.name("A")) to start" : "Connect your controller")
                .font(.system(size: 28, weight: .semibold))
            Text(connected ? "\(model.controller!) is ready. CodePad now lives in your menu bar."
                           : "Xbox or PlayStation. Hold its pairing button, then choose it in Bluetooth.")
                .font(.title3).multilineTextAlignment(.center).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if connected { big("Start") { finish() }.padding(.top, 10) }
            else {
                big("Open Bluetooth") { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.BluetoothSettings")!) }.padding(.top, 10)
                Button("Finish without a controller") { finish() }.buttonStyle(.plain).foregroundStyle(.secondary)
            }
        }
    }

    private func hero(_ symbol: String, done: Bool) -> some View {
        Image(systemName: symbol).font(.system(size: 46, weight: .semibold))
            .foregroundStyle(done ? Color.green : Color.accentColor)
            .frame(width: 120, height: 120).glass(60)
            .contentTransition(.symbolEffect(.replace))
    }
    private func big(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title).font(.headline).frame(width: 240, height: 34) }
            .glassButton(prominent: true).controlSize(.extraLarge).keyboardShortcut(.defaultAction).noFocusRing()
    }
    private func next() { model.step = min(model.step + 1, pages - 1) }
    private func finish() { model.setLogin(true); model.onboarded = true }
}

// MARK: - Menu bar popover

/// A leading-aligned column as wide as its widest control. Rows marked `.wraps()` (prose, status text) never set
/// the width: they get the column's width and wrap or truncate inside it. So the panel fits its content in every
/// state, with no hard-coded width to overflow and get clipped.
struct PanelStack: Layout {
    var spacing: CGFloat
    private struct Wraps: LayoutValueKey { static let defaultValue = false }
    private func width(_ views: Subviews) -> CGFloat {
        views.filter { !$0[Wraps.self] }.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
    }
    private func heights(_ views: Subviews, _ w: CGFloat) -> [CGFloat] {
        views.map { v in
            let h = v.sizeThatFits(ProposedViewSize(width: w, height: nil)).height
            return v[Wraps.self] ? h : min(h, v.sizeThatFits(.unspecified).height)
        }
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = width(subviews), hs = heights(subviews, w)
        return CGSize(width: w, height: hs.reduce(0, +) + spacing * CGFloat(max(hs.count - 1, 0)))
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for (v, h) in zip(subviews, heights(subviews, bounds.width)) {
            v.place(at: CGPoint(x: bounds.minX, y: y), proposal: ProposedViewSize(width: bounds.width, height: h))
            y += h + spacing
        }
    }
    static func wraps<V: View>(_ v: V) -> some View { v.layoutValue(key: Wraps.self, value: true) }
}
extension View {
    /// Inside a PanelStack: take the column's width (wrap prose) instead of widening it.
    func wraps() -> some View { PanelStack.wraps(fixedSize(horizontal: false, vertical: true)) }
}

struct MenuBarView: View {
    @ObservedObject var model: AppModel
    var resized: (CGSize) -> Void = { _ in }
    var body: some View {
        PanelStack(spacing: 14) {
            header.wraps()   // status text changes with state; it must not change the width
            if !model.permission { fix("Keyboard access", "Needed to press keys in your terminal", model.requestAccessibility).wraps() }
            if !model.micAllowed { fix("Microphone", "Needed to hear you", model.requestMic).wraps() }
            devices.wraps()
            if let text = updateText { update(text).wraps() }

            section("Default agent") {
                VStack(alignment: .leading, spacing: 7) {
                    Picker("Default agent", selection: $model.agentID) {
                        ForEach(Agent.all) { Text($0.name).tag($0.id) }
                    }.pickerStyle(.segmented).labelsHidden().controlSize(.small)
                    Text("Used when the terminal doesn't say which agent it runs")
                        .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                }.padding(.vertical, 10)
            }.frame(width: 330)   // the one row that sets the panel's width, as wide as VoicePad's

            section("Controls") {
                Button { model.showControls.toggle() } label: {
                    HStack {
                        Text(model.agent.name).font(.system(size: 13))
                        Spacer()
                        Text(model.showControls ? "Hide" : "Show").font(.system(size: 11.5)).foregroundStyle(.secondary)
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)).foregroundStyle(.tertiary)
                            .rotationEffect(.degrees(model.showControls ? 90 : 0))
                    }.frame(minHeight: 36).contentShape(Rectangle())
                }.buttonStyle(.plain).noFocusRing()
                if model.showControls {
                    divider
                    ScrollView { Mapping(model: model, agent: model.agent).padding(.vertical, 12) }.frame(height: 240)
                    divider
                    HStack {
                        Spacer()
                        Button("Customize controls…") { model.editAgentID = model.agent.id; model.openEditor?() }
                            .glassButton().controlSize(.small)
                    }.padding(.vertical, 10)
                }
            }.wraps()

            if !model.showControls { section("General") {
                row("CodePad on", model.paused ? "Paused: the controller does nothing" : nil) {
                    Toggle("", isOn: Binding(get: { !model.paused }, set: { model.setPaused(!$0) })).labelsHidden()
                }
                divider
                row("Keep controller awake", "A faint buzz when idle, so it never switches off") { Toggle("", isOn: $model.keepAwake).labelsHidden() }
                divider
                row("Open at login") { Toggle("", isOn: Binding(get: { model.loginEnabled }, set: { model.setLogin($0) })).labelsHidden() }
                divider
                row("Auto-update", "Checks GitHub for new releases. Nothing else goes online") { Toggle("", isOn: $model.autoUpdate).labelsHidden() }
            }.wraps() }   // hidden while the controls list is open, so the panel fits a 13" screen

            HStack(alignment: .firstTextBaseline) {
                Text("On device · Phonon-2 by Fermion Research (CC BY 4.0), from NVIDIA Parakeet TDT 0.6B v3")
                    .font(.system(size: 10)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Button("Quit") { NSApp.terminate(nil) }.glassButton().controlSize(.small).keyboardShortcut("q")
            }.wraps()
        }
        .toggleStyle(.switch).controlSize(.small)
        .padding(18)
        .fixedSize()
        .onGeometryChange(for: CGSize.self) { $0.size } action: { resized($0) }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "gamecontroller.fill").font(.system(size: 12, weight: .semibold))
                .frame(width: 26, height: 26)
                .background(Circle().fill(.primary.opacity(0.07)))
            VStack(alignment: .leading, spacing: 0) {
                Text("CodePad").font(.system(size: 14, weight: .semibold))
                Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                    .font(.system(size: 10.5)).foregroundStyle(.tertiary)
            }
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                Circle().fill(dot).frame(width: 6, height: 6)
                Text(headline).font(.system(size: 11.5, weight: .medium)).foregroundStyle(.secondary).lineLimit(1)
            }
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(Capsule().fill(.primary.opacity(0.05)))
        }
    }

    /// Controller and voice, each with its glyph set like a keycap, as VoicePad shows its keys.
    private var devices: some View {
        VStack(spacing: 0) {
            device("gamecontroller", "Controller", model.controller ?? "Connect an Xbox or PlayStation controller", ok: model.controller != nil)
            divider.padding(.leading, 48)
            device("waveform", "Voice", voiceText, ok: model.voiceState == .ready && model.micAllowed)
        }
        .padding(.horizontal, 12)
        .background(card)
    }

    private func device(_ symbol: String, _ title: String, _ detail: String, ok: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 15))
                .frame(width: 36, height: 36)
                .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(.background.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(.primary.opacity(0.12)))
                .shadow(color: .black.opacity(0.12), radius: 0.5, y: 1)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1).help(detail)
            }
            Spacer(minLength: 4)
            Circle().fill(ok ? Color.green : Color.secondary.opacity(0.4)).frame(width: 6, height: 6)
        }.padding(.vertical, 10)
    }

    private func update(_ text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.down.circle.fill").foregroundStyle(Color.accentColor)
            Text(text).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1).help(text)
            Spacer(minLength: 4)
            if case .ready = model.update {
                Button("Restart") { model.updater.installAndRestart() }.glassButton(prominent: true).controlSize(.small)
                    .help("Installs the update and reopens CodePad")
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.accentColor.opacity(0.08)))
    }

    private var card: some View { RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.primary.opacity(0.045)) }

    private func section<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased()).font(.system(size: 10, weight: .semibold)).tracking(0.6).foregroundStyle(.tertiary)
                .padding(.leading, 2)
            VStack(alignment: .leading, spacing: 0) { content() }
                .padding(.horizontal, 12)
                .background(card)
        }
    }
    private func row<C: View>(_ title: String, _ detail: String? = nil, @ViewBuilder _ control: () -> C) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 13))
                if let detail { Text(detail).font(.system(size: 11)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 12); control()
        }.frame(minHeight: 36).padding(.vertical, detail == nil ? 0 : 6)
    }
    private var divider: some View { Rectangle().fill(.primary.opacity(0.07)).frame(height: 1) }

    private func fix(_ title: String, _ detail: String, _ action: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            Circle().fill(.orange).frame(width: 6, height: 6)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 13, weight: .medium))
                Text(detail).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Allow", action: action).glassButton(prominent: true).controlSize(.small)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.orange.opacity(0.08)))
    }

    private var headline: String {
        if model.paused { return "Paused" }
        if !model.permission || !model.micAllowed { return "Needs access" }
        if let a = model.frontAgent { return "\(a.name) · ready" }
        return model.status == "Ready" ? "Ready" : model.status
    }
    private var dot: Color {
        if model.paused { return .secondary }
        if !model.permission || !model.micAllowed { return .orange }
        return model.controller != nil ? .green : .orange
    }
    private var updateText: String? {
        switch model.update {
        case .idle: return nil
        case .downloading(let v): return "Downloading CodePad \(v)…"
        case .ready(let v): return "CodePad \(v) is ready"
        case .failed(let why): return "Update: \(why)"
        }
    }
    private var voiceText: String {
        switch model.voiceState {
        case .loading: return "Preparing, once, about a minute"
        case .ready: return model.micAllowed ? "Hold \(model.style.name("L2")) to talk · on device" : "Needs the microphone"
        case .failed(let why): return why
        }
    }
}

struct Mapping: View {
    @ObservedObject var model: AppModel
    let agent: Agent
    var body: some View {
        let n = model.style.name
        var rows: [(String, String, String?)] = [
            (n("A"), "Submit (waits for the transcript)", "↩"),
            (n("B"), "Delete word · hold to keep deleting", "⌃W"),
            (n("View"), "Stop the agent", "esc"),
            (n("L2"), "Hold to talk · ×2 hands-free", "🎙")]
        for slot in Slot.all {
            let send = model.binding(slot, for: agent)?.send
            rows.append((slot.button.hasPrefix("D-pad") ? String(slot.button.suffix(1)) : n(slot.button),
                         model.isCustom(slot, for: agent) ? "Custom" : slot.action.title, send?.label))
        }
        rows += [("Right stick", "Scroll · ← diff · → details", nil), ("Left stick", "Arrow keys", nil),
                 ("\(n("L2")) + ←/→", "Switch tab", "⌃⇥ / ⌃⇧⇥"), ("\(n("L2")) + \(n("B"))", "Close tab", "⌘W"),
                 (n("Menu"), "Tap: more · hold: new \(agent.name)", nil)]
        return VStack(alignment: .leading, spacing: 9) {
            Text(agent.name.uppercased()).font(.system(size: 10, weight: .semibold)).tracking(0.6).foregroundStyle(.tertiary)
            ForEach(rows.indices, id: \.self) { i in
                let r = rows[i], unavailable = r.2 == nil && i >= 4 && i < 4 + Slot.all.count
                HStack(spacing: 12) {
                    Keycap(text: r.0).frame(width: 84, alignment: .leading)
                    Text(r.1).font(.system(size: 12))
                    Spacer(minLength: 4)
                    Text(unavailable ? "—" : r.2 ?? "").font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1)
                }.opacity(unavailable ? 0.4 : 1)
            }
            let fatalities = model.fatalities(agent).sorted { $0.key < $1.key }
            if !fatalities.isEmpty {
                Text("FATALITIES · HOLD \(n("L2")), THEN").font(.system(size: 10, weight: .semibold)).tracking(0.6).foregroundStyle(.tertiary).padding(.top, 6)
                ForEach(fatalities, id: \.key) { combo, entry in
                    HStack(spacing: 12) {
                        Text(model.padCombo(combo)).font(.system(size: 12, weight: .semibold, design: .rounded)).lineLimit(1)
                        Text(entry.title).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
                        Spacer(minLength: 4)
                    }
                }
            }
        }
    }
}

// MARK: - Mapping editor

enum BindKind: String, CaseIterable { case command = "Command", text = "Text", keys = "Keys" }

struct MappingEditor: View {
    @ObservedObject var model: AppModel
    var body: some View {
        let agent = Agent.named(model.editAgentID)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 34, height: 34)
                Text("Customize controls").font(.system(size: 22, weight: .semibold))
            }.padding(.top, 22)
            Text("**Command** is typed then sent (/review, /my-skill). **Text** is typed and left for your voice (/goal ). **Keys** is a shortcut (ctrl+o, shift+tab, esc).")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Picker("Agent", selection: $model.editAgentID) { ForEach(Agent.all) { Text($0.name).tag($0.id) } }
                .pickerStyle(.segmented).labelsHidden()

            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Slot.all) { row($0, agent) }
                    Text("Fatalities").font(.system(size: 15, weight: .semibold)).padding(.top, 12)
                    Text("Hold \(model.style.name("L2")), then press the combo. Use ↑ ↓ ← → \(["A", "X", "Y", "L1", "R1"].map(model.style.name).joined(separator: " ")); the first button can't be ← or →, which switch tabs.")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    ForEach(model.fatalityCombos(agent), id: \.self) { fatalityRow($0, agent) }
                    HStack(spacing: 10) {
                        TextField("New combo, e.g. down down X", text: $model.newCombo).textFieldStyle(.roundedBorder).onSubmit { addFatality(agent) }
                        Button("Add fatality") { addFatality(agent) }.glassButton()
                    }
                }.padding(12)
            }.background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.primary.opacity(0.045)))

            if let m = model.editorMessage { Text(m).font(.callout).foregroundStyle(.secondary).lineLimit(2) }
            HStack {
                Button("Import…") { model.importProfile() }.glassButton().noFocusRing()
                Button("Export…") { model.exportProfile() }.glassButton()
                Spacer()
                Button("Reset \(agent.name)") {
                    model.custom[agent.id] = nil; model.fatalityBinds[agent.id] = nil; model.editorMessage = "\(agent.name) is back to the defaults"
                }.glassButton().disabled(model.custom[agent.id] == nil && model.fatalityBinds[agent.id] == nil)
            }
        }
        .padding(.horizontal, 24).padding(.bottom, 22)
        .frame(width: 640, height: 680)
        .background(Backdrop().ignoresSafeArea())
    }

    private func row(_ slot: Slot, _ agent: Agent) -> some View {
        let custom = model.isCustom(slot, for: agent)
        let name = slot.button.hasPrefix("D-pad") ? String(slot.button.suffix(1)) : model.style.name(slot.button)
        return HStack(spacing: 10) {
            Keycap(text: name).frame(width: 46)
            VStack(alignment: .leading, spacing: 1) {
                Text(custom ? "Custom" : slot.action.title).font(.system(size: 13, weight: .medium))
                Text("Default: \(agent.map[slot.action]?.label ?? "nothing")").font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }.frame(width: 190, alignment: .leading)
            fields(model.binding(slot, for: agent) ?? Bind(command: "")) { model.setBinding($0, slot, for: agent) }
            Button { model.setBinding(nil, slot, for: agent) } label: { Image(systemName: "arrow.uturn.backward") }
                .buttonStyle(.borderless).help("Back to default").opacity(custom ? 1 : 0).disabled(!custom)
        }
    }

    private func fatalityRow(_ combo: String, _ agent: Agent) -> some View {
        let builtIn = Fatality.defaults(agent)[combo], changed = model.fatalityBinds[agent.id]?[combo] != nil
        let bind = model.fatalityBind(combo, for: agent)
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(model.padCombo(combo)).font(.system(size: 13, weight: .semibold, design: .rounded))
                Text(builtIn.map { bind.isEmpty ? "Off · was \($0.title)" : "Built in: \($0.title)" } ?? "Yours")
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }.frame(width: 246, alignment: .leading)
            fields(bind) { model.setFatality($0, combo, for: agent) }
            Button { model.setFatality(nil, combo, for: agent) } label: { Image(systemName: builtIn == nil ? "trash" : "arrow.uturn.backward") }
                .buttonStyle(.borderless).help(builtIn == nil ? "Delete" : "Back to built-in")
                .opacity(builtIn == nil || changed ? 1 : 0).disabled(builtIn != nil && !changed)
        }
    }

    /// Kind picker and value field for one binding. An empty value turns it off.
    private func fields(_ bind: Bind, set: @escaping (Bind) -> Void) -> some View {
        let kind: BindKind = bind.keys != nil ? .keys : bind.text != nil ? .text : .command
        let value = bind.keys ?? bind.text ?? bind.command ?? ""
        let make = { (k: BindKind, v: String) -> Bind in k == .keys ? Bind(keys: v) : k == .text ? Bind(text: v) : Bind(command: v) }
        let invalid = !value.isEmpty && bind.send == nil
        return HStack(spacing: 10) {
            Picker("", selection: Binding(get: { kind }, set: { set(make($0, value)) })) {
                ForEach(BindKind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.labelsHidden().frame(width: 104)
            TextField(kind == .keys ? "ctrl+o" : "/command", text: Binding(get: { value }, set: { set(make(kind, $0)) }))
                .textFieldStyle(.roundedBorder).font(.system(size: 12, design: .monospaced))
                .overlay(alignment: .trailing) { if invalid { Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange).padding(.trailing, 6).help("Unknown key name") } }
        }
    }

    private func addFatality(_ agent: Agent) {
        guard let combo = Fatality.parse(model.newCombo) else {
            model.editorMessage = "A combo is 2–6 of ↑ ↓ ← → A X Y L1 R1 (or up, down…), not starting with ← or →."; return
        }
        guard model.fatalities(agent)[combo] == nil else { model.editorMessage = "\(model.padCombo(combo)) is already a fatality"; return }
        model.setFatality(Bind(command: ""), combo, for: agent); model.newCombo = ""
        model.editorMessage = "Added \(model.padCombo(combo)): now choose what it does"
    }
}

// MARK: - Controller command panel

struct CommandPanel: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch model.panel {
            case .confirm(let title, let send):
                Spacer()
                Text(title).font(.system(size: 22, weight: .semibold))
                Text("Sends \(send.label) to \(model.agent.name).").foregroundStyle(.secondary)
                Spacer()
            default:
                Text(model.agent.name).font(.system(size: 20, weight: .semibold))
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 4) {
                            ForEach(model.agent.menu.indices, id: \.self) { i in
                                let e = model.agent.menu[i], on = i == model.menuIndex
                                Button { model.choose(i) } label: {
                                    HStack { Text(e.title).font(.system(size: 14, weight: .medium)); Spacer()
                                        Text(e.send.label).font(.system(size: 11, design: .monospaced)).opacity(0.7) }
                                        .padding(.horizontal, 12).frame(height: 36).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain).foregroundStyle(on ? Color.white : Color.primary)
                                .background(on ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .id(i)
                            }
                        }
                    }
                    .onChange(of: model.menuIndex) { _, i in withAnimation(.easeOut(duration: 0.12)) { proxy.scrollTo(i, anchor: .center) } }
                }
            }
            HStack(spacing: 14) {
                Label { Text("Select") } icon: { Keycap(text: model.style.name("A")) }
                Label { Text("Back") } icon: { Keycap(text: model.style.name("B")) }
                Spacer()
            }.font(.caption).foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(width: 380, height: 460)
        .background(Backdrop())
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .glass(26)
    }
}
