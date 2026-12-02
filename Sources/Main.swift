import AppKit
import SwiftUI

@main
struct CodePadApp {
    static func main() {
        let app = NSApplication.shared, delegate = AppDelegate()
        app.setActivationPolicy(.accessory); app.delegate = delegate; app.run()
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = AppModel()
    private var item: NSStatusItem?, window: NSWindow?, pauseItem: NSMenuItem?

    func applicationDidFinishLaunching(_ n: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength); self.item = item
        let menu = NSMenu()
        func add(_ title: String, _ action: Selector, _ key: String = "") -> NSMenuItem {
            let m = NSMenuItem(title: title, action: action, keyEquivalent: key); m.target = self; menu.addItem(m); return m
        }
        _ = add("Open CodePad", #selector(show))
        pauseItem = add("Pause", #selector(togglePause))
        menu.addItem(.separator())
        _ = add("Quit CodePad", #selector(quit), "q")
        item.menu = menu
        model.onChange = { [weak self] in self?.refresh() }
        refresh()
        if !model.onboarded || !model.permission { show() }
    }

    private func refresh() {
        let on = model.controller != nil && model.frontAgent != nil && !model.paused && model.permission
        item?.button?.image = NSImage(systemSymbolName: on ? "gamecontroller.fill" : "gamecontroller", accessibilityDescription: "CodePad")
        item?.button?.appearsDisabled = model.paused
        pauseItem?.title = model.paused ? "Resume" : "Pause"
    }

    @objc private func show() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 640),
                             styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
            w.titlebarAppearsTransparent = true; w.titleVisibility = .hidden; w.isMovableByWindowBackground = true
            w.isOpaque = false; w.backgroundColor = .clear; w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: RootView(model: model)); w.center(); window = w
        }
        NSApp.activate(ignoringOtherApps: true); window?.makeKeyAndOrderFront(nil)
    }
    @objc private func togglePause() { model.setPaused(!model.paused) }
    @objc private func quit() { NSApp.terminate(nil) }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { show(); return true }
    func applicationWillTerminate(_ n: Notification) { model.shutdown() }
}
