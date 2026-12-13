// Lays out the menu-bar panel in every state combination and checks it fits its content:
// - the width never changes between states (nothing jumps sideways),
// - nothing is wider than the panel (the old bug: a 408 pt picker in a 340 pt frame, clipped on both sides),
// - it fits on a 13" screen.
// Usage: panel-layout [png-dir]   (writes a picture of a few states when a directory is given)
import AppKit
import SwiftUI

@main struct PanelLayout {
    static func main() {
        _ = NSApplication.shared
        let model = AppModel()
        let out = CommandLine.arguments.dropFirst().first
        var widths = Set<CGFloat>(), failures = 0, n = 0, maxH: CGFloat = 0
        let controllers: [String?] = [nil, "Xbox Wireless Controller", "DualSense Wireless Controller"]
        let voices: [Voice.State] = [.loading, .ready, .failed("The model could not be loaded because the Neural Engine compiler stopped responding")]
        for paused in [false, true] { for permission in [false, true] { for mic in [false, true] {
        let updates: [Updater.State] = [.idle, .ready("10.10.10"), .failed("Move CodePad to Applications to update automatically")]
        for update in updates {
        for controller in controllers { for voice in voices { for controls in [false, true] { for agent in Agent.all {
            autoreleasepool {   // each state's window is measured, then released (1,728 live windows exhaust SwiftUI's graph)
            model.paused = paused; model.permission = permission; model.micAllowed = mic; model.controller = controller
            model.voiceState = voice; model.showControls = controls; model.agentID = agent.id; model.update = update
            model.frontAgent = permission ? agent : nil
            var reported = CGSize.zero
            let host = NSHostingView(rootView: MenuBarView(model: model) { reported = $0 }.background(Color(white: 0.16)))
            host.appearance = NSAppearance(named: .darkAqua)
            host.sizingOptions = [.intrinsicContentSize]
            let size = host.fittingSize
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = host; host.layoutSubtreeIfNeeded()
            n += 1; widths.insert(size.width); maxH = max(maxH, size.height)
            let state = "update=\(update) paused=\(paused) keys=\(permission) mic=\(mic) pad=\(controller ?? "none") voice=\(voice) controls=\(controls) agent=\(agent.id)"
            if reported != .zero && reported != size { failures += 1; print("✗ reported \(reported) ≠ laid out \(size): \(state)") }
            if size.height > 820 { failures += 1; print("✗ taller than a 13\" screen (\(size.height)): \(state)") }
            for v in allViews(host) where v.frame.width > 0 {
                let f = v.convert(v.bounds, to: host)
                if f.minX < -0.5 || f.maxX > size.width + 0.5 { failures += 1; print("✗ \(type(of: v)) spills outside x 0…\(size.width): \(f) · \(state)"); break }
            }
            if let out, agent.id == "claude", !paused, controller != nil, case .ready = voice, update != .failed("Move CodePad to Applications to update automatically") {
                let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!; host.cacheDisplay(in: host.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(out)/keys-\(permission)-mic-\(mic)-controls-\(controls)-\(update == .idle ? "noupdate" : "update").png"))
            }
            window.contentView = nil; window.close()
            }
        }}}}}}}}
        if widths.count != 1 { failures += 1; print("✗ width changes between states: \(widths.sorted())") }
        print("panel layout: \(n) states, width \(widths.sorted()), max height \(maxH), \(failures) failed")
        exit(failures == 0 ? 0 : 1)
    }
    static func allViews(_ v: NSView) -> [NSView] { v.subviews + v.subviews.flatMap(allViews) }
}
