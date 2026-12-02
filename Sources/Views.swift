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

// MARK: - Root

struct RootView: View {
    @ObservedObject var model: AppModel
    var body: some View {
        ZStack {
            Backdrop().ignoresSafeArea()
            if model.onboarded { Home(model: model) } else { Onboarding(model: model) }
        }
        .frame(width: 440, height: 640)
        .animation(.smooth(duration: 0.3), value: model.onboarded)
    }
}

// MARK: - Onboarding: one screen, three steps

struct Onboarding: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 3) {
                    Text("CodePad").font(.system(size: 28, weight: .bold, design: .rounded))
                    Text("Drive your coding agent from a controller.").foregroundStyle(.secondary)
                }
            }.padding(.top, 14)

            step(1, "Choose your agent", done: true) {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(Agent.all) { a in
                        Button { model.agentID = a.id } label: {
                            Text(a.name).font(.system(size: 13, weight: .semibold)).frame(maxWidth: .infinity, minHeight: 34)
                        }
                        .buttonStyle(.plain).noFocusRing()
                        .glass(12, tint: model.agentID == a.id ? .accentColor : nil)
                        .foregroundStyle(model.agentID == a.id ? Color.white : Color.primary)
                    }
                }
            }
            step(2, "Allow access", done: model.permission && model.micAllowed) {
                VStack(spacing: 8) {
                    access("Keyboard", "Type into the terminal", on: model.permission, action: model.requestAccessibility)
                    access("Microphone", "Talk instead of typing · stays on this Mac", on: model.micAllowed, action: model.requestMic)
                }
            }
            step(3, "Connect a controller", done: model.controller != nil) {
                if let name = model.controller {
                    Text(model.lastInput.isEmpty ? "\(name) · press any button" : "\(name) · \(model.lastInput)").foregroundStyle(.secondary)
                } else {
                    HStack {
                        Text("Pair an Xbox or PlayStation controller.").font(.callout).foregroundStyle(.secondary)
                        Spacer()
                        Button("Bluetooth") { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.BluetoothSettings")!) }.glassButton()
                    }
                }
            }
            Spacer(minLength: 0)
            Toggle("Open at login", isOn: $model.loginChoice).toggleStyle(.switch)
            Button { model.setLogin(model.loginChoice); model.onboarded = true } label: {
                Text("Start").font(.headline).frame(maxWidth: .infinity, minHeight: 30)
            }
            .glassButton(prominent: true).controlSize(.large).disabled(!model.permission)
            .keyboardShortcut(.defaultAction)
        }
        .padding(28)
    }
    private func access(_ title: String, _ detail: String, on: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if on { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green) }
            else { Button("Allow", action: action).glassButton() }
        }
    }
    private func step<C: View>(_ n: Int, _ title: String, done: Bool, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                if done && n > 1 { Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, .green) }
                else { Image(systemName: "\(n).circle.fill").foregroundStyle(.white, Color.accentColor) }
                Text(title).font(.headline)
            }
            content()
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).glass()
    }
}

// MARK: - Home

struct Home: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 34, height: 34)
                Text("CodePad").font(.system(size: 22, weight: .bold, design: .rounded))
                Spacer()
                Button(model.paused ? "Resume" : "Pause") { model.setPaused(!model.paused) }.glassButton().noFocusRing()
            }.padding(.top, 22)

            VStack(alignment: .leading, spacing: 12) {
                row(on: model.controller != nil, model.controller ?? "No controller · pair an Xbox or PS controller")
                row(on: model.frontAgent != nil && !model.paused, model.paused ? "Paused" : model.frontAgent.map { "\($0.name) · ready" } ?? "Open a terminal to start")
                row(on: model.voiceState == .ready && model.micAllowed, voiceText)
                if !model.permission {
                    HStack { Text("Keyboard access is off").foregroundStyle(.orange); Spacer(); Button("Allow", action: model.requestAccessibility).glassButton() }
                }
                if !model.micAllowed {
                    HStack { Text("Microphone is off").foregroundStyle(.orange); Spacer(); Button("Allow", action: model.requestMic).glassButton() }
                }
                Text(model.status).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading).glass()

            Picker("Default agent", selection: $model.agentID) {
                ForEach(Agent.all) { Text($0.name).tag($0.id) }
            }.pickerStyle(.segmented).labelsHidden()

            ScrollView { Mapping(agent: model.agent, style: model.style).padding(16) }
                .frame(maxWidth: .infinity).glass()

            Toggle("Open at login", isOn: Binding(get: { model.loginEnabled }, set: { model.setLogin($0) }))
                .toggleStyle(.switch).font(.callout).frame(maxWidth: .infinity, alignment: .leading)
            Text("Speech recognition: Phonon-2 by Fermion Research (CC BY 4.0), derived from NVIDIA Parakeet TDT 0.6B v3.")
                .font(.system(size: 9)).foregroundStyle(.tertiary).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 22).padding(.bottom, 18)
    }
    private var voiceText: String {
        switch model.voiceState {
        case .loading: return "Voice · preparing Phonon-2 (first launch ~1 min)"
        case .ready: return "Voice · Phonon-2 on-device"
        case .failed(let why): return "Voice unavailable · \(why)"
        }
    }
    private func row(on: Bool, _ text: String) -> some View {
        HStack(spacing: 10) { Dot(on: on); Text(text).font(.system(size: 13, weight: .medium)).lineLimit(1) }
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
