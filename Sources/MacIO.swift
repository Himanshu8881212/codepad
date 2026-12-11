import AppKit
import ApplicationServices
import GameController
import CoreHaptics

final class Keyboard {
    private let source = CGEventSource(stateID: .hidSystemState)

    private func flags(_ m: Mods) -> CGEventFlags {
        var f: CGEventFlags = []
        if m.contains(.ctrl) { f.insert(.maskControl) }; if m.contains(.shift) { f.insert(.maskShift) }
        if m.contains(.cmd) { f.insert(.maskCommand) }; if m.contains(.alt) { f.insert(.maskAlternate) }
        return f
    }
    func press(_ s: Stroke) {
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: s.code, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: s.code, keyDown: false) else { return }
        down.flags = flags(s.mods); up.flags = flags(s.mods)
        down.post(tap: .cghidEventTap); up.post(tap: .cghidEventTap)
    }
    func press(_ code: UInt16, _ mods: Mods = []) { press(Stroke(code: code, mods: mods)) }

    /// Types literal text, independent of keyboard layout, without touching the clipboard.
    func type(_ text: String) {
        let units = Array(text.utf16)
        for start in stride(from: 0, to: units.count, by: 16) {
            var chunk = Array(units[start..<min(start + 16, units.count)])
            for keyDown in [true, false] {
                guard let e = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: keyDown) else { return }
                e.flags = []
                e.keyboardSetUnicodeString(stringLength: chunk.count, unicodeString: &chunk)
                e.post(tap: .cghidEventTap)
            }
        }
    }
}

struct PadSample {
    var buttons: [String: Bool]; var lx, ly, rx, ry, lt, rt: Float
    var neutral: Bool { !buttons.values.contains(true) && lt < 0.20 && rt < 0.25 && max(abs(lx), abs(ly), abs(rx), abs(ry)) < 0.33 }
}

/// Xbox, DualSense, DualShock and MFi pads all expose GCExtendedGamepad with the same element layout.
func readPad(_ c: GCController) -> PadSample? {
    guard let g = c.extendedGamepad else { return nil }
    let pairs: [(String, GCControllerButtonInput?)] = [("A", g.buttonA), ("B", g.buttonB), ("X", g.buttonX), ("Y", g.buttonY),
        ("L1", g.leftShoulder), ("R1", g.rightShoulder), ("L3", g.leftThumbstickButton), ("R3", g.rightThumbstickButton),
        ("Menu", g.buttonMenu), ("View", g.buttonOptions), ("D-pad ↑", g.dpad.up), ("D-pad ↓", g.dpad.down), ("D-pad ←", g.dpad.left), ("D-pad →", g.dpad.right)]
    var b: [String: Bool] = [:]; for (k, v) in pairs { b[k] = v?.isPressed ?? false }
    return PadSample(buttons: b, lx: g.leftThumbstick.xAxis.value, ly: g.leftThumbstick.yAxis.value,
                     rx: g.rightThumbstick.xAxis.value, ry: g.rightThumbstick.yAxis.value, lt: g.leftTrigger.value, rt: g.rightTrigger.value)
}

func padStyle(_ c: GCController?) -> PadStyle {
    guard let c else { return .xbox }
    if c.extendedGamepad is GCDualSenseGamepad || c.extendedGamepad is GCDualShockGamepad { return .playstation }
    let category = c.productCategory.lowercased()
    return category.contains("dualsense") || category.contains("dualshock") ? .playstation : .xbox
}

/// A barely-felt 40 ms rumble. Xbox and DualSense pads count host rumble as activity and stay awake.
final class Nudge {
    private var engine: CHHapticEngine?
    private weak var owner: GCController?
    /// Defaults to a barely-felt tick; a fatality asks for a full-strength rumble.
    func send(_ c: GCController, intensity: Float = 0.2, duration: TimeInterval = 0.04) {
        if owner !== c { engine?.stop(); engine = c.haptics?.createEngine(withLocality: .default); owner = c }
        guard let engine else { return }
        let tick = CHHapticEvent(eventType: .hapticContinuous, parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity)],
                                 relativeTime: 0, duration: duration)
        do { try engine.start(); try engine.makePlayer(with: CHHapticPattern(events: [tick], parameters: [])).start(atTime: CHHapticTimeImmediate) }
        catch { engine.stop(); self.engine = nil; owner = nil }    // recreate on the next nudge
    }
}

enum Front {
    /// Frontmost terminal-like app and its focused window title, or nil.
    static func terminal() -> (app: NSRunningApplication, title: String)? {
        guard let app = NSWorkspace.shared.frontmostApplication, Terminals.all.contains(app.bundleIdentifier ?? "") else { return nil }
        // Any AX call from an app without Accessibility makes macOS show its permission dialog,
        // and this runs four times a second: ask only once trusted, or the dialog doubles up.
        guard AXIsProcessTrusted() else { return (app, "") }
        var window: CFTypeRef?, title: CFTypeRef?
        let ax = AXUIElementCreateApplication(app.processIdentifier)
        if AXUIElementCopyAttributeValue(ax, kAXFocusedWindowAttribute as CFString, &window) == .success, let w = window,
           CFGetTypeID(w) == AXUIElementGetTypeID() {
            _ = AXUIElementCopyAttributeValue(w as! AXUIElement, kAXTitleAttribute as CFString, &title)
        }
        return (app, title as? String ?? "")
    }
}

enum Launcher {
    /// Opens the agent in a new Terminal window via a .command file (no Automation permission needed).
    static func openInTerminal(_ agent: Agent) throws {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("CodePad")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = dir.appendingPathComponent("\(agent.id).command")
        // Login shell so PATH from the user's profile finds the agent; drop to a shell when it exits.
        try "#!/bin/zsh -l\ncd ~\n\(agent.launch)\nexec \"${SHELL:-/bin/zsh}\" -l\n".write(to: file, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        guard let terminal = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") else {
            throw NSError(domain: "CodePad", code: 1, userInfo: [NSLocalizedDescriptionKey: "Terminal not found"])
        }
        NSWorkspace.shared.open([file], withApplicationAt: terminal, configuration: NSWorkspace.OpenConfiguration())
    }
}
