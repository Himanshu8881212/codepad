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
            .padding(.horizontal, 8).frame(minWidth: 30, minHeight: 22).glass(7).fixedSize()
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
        .onChange(of: model.lastInput) { _, key in if model.step == 3 && key == model.style.name("A") { finish() } }
    }

    private var welcome: some View {
        VStack(spacing: 18) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 150, height: 150)
                .shadow(color: .cyan.opacity(0.35), radius: 30, y: 10)
            Text("CodePad").font(.system(size: 40, weight: .bold, design: .rounded))
            Text("Code with a controller.\nClaude Code, Codex, OpenCode and Pi.").font(.title3).multilineTextAlignment(.center).foregroundStyle(.secondary)
            big("Get Started") { next() }.padding(.top, 14)
        }
    }

    private func page(_ symbol: String, _ title: String, _ text: String, done: Bool, button: String,
                      action: @escaping () -> Void, skippable: Bool = false) -> some View {
        VStack(spacing: 18) {
            hero(done ? "checkmark" : symbol, done: done)
            Text(title).font(.system(size: 28, weight: .bold, design: .rounded)).multilineTextAlignment(.center)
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
                .font(.system(size: 28, weight: .bold, design: .rounded))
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

struct MenuBarView: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 1) {
                    Text("CodePad").font(.system(size: 17, weight: .bold, design: .rounded))
                    Text(headline).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                Toggle("", isOn: Binding(get: { !model.paused }, set: { model.setPaused(!$0) })).toggleStyle(.switch).labelsHidden().noFocusRing()
                    .help(model.paused ? "Paused" : "On")
            }

            VStack(spacing: 8) {
                tile("gamecontroller.fill", model.controller ?? "No controller", ok: model.controller != nil)
                tile("mic.fill", voiceText, ok: model.voiceState == .ready && model.micAllowed)
                if !model.permission { fix("Keyboard access is off", "Allow", model.requestAccessibility) }
                if !model.micAllowed { fix("Microphone is off", "Allow", model.requestMic) }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("When the terminal doesn't say").font(.caption).foregroundStyle(.secondary)
                Picker("Default agent", selection: $model.agentID) {
                    ForEach(Agent.all) { Text($0.name).tag($0.id) }
                }.pickerStyle(.segmented).labelsHidden()
            }

            Button { withAnimation(.smooth) { model.showControls.toggle() } } label: {
                HStack { Text("Controls").font(.system(size: 13, weight: .semibold)); Spacer()
                    Image(systemName: "chevron.right").rotationEffect(.degrees(model.showControls ? 90 : 0)) }
                    .contentShape(Rectangle())
            }.buttonStyle(.plain).noFocusRing()
            if model.showControls {
                ScrollView { Mapping(agent: model.agent, style: model.style).padding(14) }
                    .frame(height: 300).glass(16)
            }

            Toggle(isOn: $model.keepAwake) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Keep controller awake").font(.system(size: 13, weight: .medium))
                    Text("A faint buzz when idle, so it never switches off.").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }.toggleStyle(.switch).controlSize(.small)

            Divider().opacity(0.5)
            HStack {
                Toggle("Open at login", isOn: Binding(get: { model.loginEnabled }, set: { model.setLogin($0) }))
                    .toggleStyle(.checkbox).font(.callout)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }.glassButton().controlSize(.small)
            }
            Text("Voice: Phonon-2 by Fermion Research (CC BY 4.0), from NVIDIA Parakeet TDT 0.6B v3.")
                .font(.system(size: 9)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(width: 340)
    }

    private var headline: String {
        if model.paused { return "Paused" }
        if !model.permission { return "Needs keyboard access" }
        if let a = model.frontAgent { return "\(a.name) · ready" }
        return model.status == "Ready" ? "Open a terminal to start" : model.status
    }
    private var voiceText: String {
        switch model.voiceState {
        case .loading: return "Preparing voice… (once, ~1 min)"
        case .ready: return model.micAllowed ? "Voice on-device" : "Voice needs the microphone"
        case .failed(let why): return "Voice unavailable · \(why)"
        }
    }
    private func tile(_ symbol: String, _ text: String, ok: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).frame(width: 20).foregroundStyle(ok ? Color.accentColor : Color.secondary)
            Text(text).font(.system(size: 13, weight: .medium)).lineLimit(1)
            Spacer()
            Circle().fill(ok ? Color.green : Color.secondary.opacity(0.4)).frame(width: 8, height: 8)
        }
        .padding(.horizontal, 12).frame(height: 38).glass(12)
    }
    private func fix(_ text: String, _ button: String, _ action: @escaping () -> Void) -> some View {
        HStack { Text(text).foregroundStyle(.orange).font(.callout); Spacer(); Button(button, action: action).glassButton().controlSize(.small) }
    }
}

struct Mapping: View {
    let agent: Agent; let style: PadStyle
    var body: some View {
        let n = style.name
        let rows: [(String, String, String?)] = [
            (n("A"), "Submit (waits for the transcript)", "↩"),
            (n("B"), "Delete word · hold to keep deleting", "⌃W"),
            (n("View"), "Stop the agent", "esc"),
            (n("L2"), "Hold to talk · ×2 hands-free", "🎙"),
            (n("X"), Action.model.title, agent.map[.model]?.label),
            (n("Y"), Action.thinking.title, agent.map[.thinking]?.label),
            ("↑", Action.plan.title, agent.map[.plan]?.label),
            ("↓", Action.mode.title, agent.map[.mode]?.label),
            ("←", Action.resume.title, agent.map[.resume]?.label),
            ("→", Action.newChat.title, agent.map[.newChat]?.label),
            (n("R2"), Action.steer.title, agent.map[.steer]?.label),
            (n("L1"), Action.goal.title, agent.map[.goal]?.label),
            (n("R1"), Action.loop.title, agent.map[.loop]?.label),
            (n("R3"), Action.side.title, agent.map[.side]?.label),
            (n("L3"), Action.usage.title, agent.map[.usage]?.label),
            ("Right stick", "Scroll · ← diff · → details", nil),
            ("Left stick", "Arrow keys", nil),
            ("\(n("L2")) + ←/→", "Switch tab", "⌃⇥ / ⌃⇧⇥"),
            ("\(n("L2")) + \(n("B"))", "Close tab", "⌘W"),
            (n("Menu"), "Tap: more · hold: new \(agent.name)", nil)]
        VStack(alignment: .leading, spacing: 9) {
            Text(agent.name.uppercased()).font(.system(size: 10, weight: .semibold)).tracking(1.2).foregroundStyle(.secondary)
            ForEach(rows.indices, id: \.self) { i in
                let r = rows[i], unavailable = r.2 == nil && i >= 3 && i <= 13
                HStack(spacing: 12) {
                    Keycap(text: r.0).frame(width: 84, alignment: .leading)
                    Text(r.1).font(.system(size: 12))
                    Spacer(minLength: 4)
                    Text(unavailable ? "—" : r.2 ?? "").font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary)
                }.opacity(unavailable ? 0.4 : 1)
            }
        }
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
                Text(title).font(.system(size: 22, weight: .bold, design: .rounded))
                Text("Sends \(send.label) to \(model.agent.name).").foregroundStyle(.secondary)
                Spacer()
            default:
                Text(model.agent.name).font(.system(size: 20, weight: .bold, design: .rounded))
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
