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
    private var item: NSStatusItem?, window: NSWindow?
    private let popover = NSPopover()

    func applicationDidFinishLaunching(_ n: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength); self.item = item
        item.button?.target = self; item.button?.action = #selector(togglePopover)
        popover.behavior = .transient; popover.animates = true
        popover.contentViewController = NSHostingController(rootView: MenuBarView(model: model))
        model.onChange = { [weak self] in self?.refresh() }
        refresh()
        if !model.onboarded { showOnboarding() } else if !model.permission { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.openPopover() } }
    }

    private func refresh() {
        let on = model.controller != nil && model.frontAgent != nil && !model.paused && model.permission
        item?.button?.image = NSImage(systemSymbolName: on ? "gamecontroller.fill" : "gamecontroller", accessibilityDescription: "CodePad")
        item?.button?.appearsDisabled = model.paused
        // Onboarding finished: hand over to the menu bar.
        if model.onboarded, let w = window, w.isVisible { w.orderOut(nil); window = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.openPopover() } }
    }

    private func showOnboarding() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 480, height: 560),
                         styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true; w.titleVisibility = .hidden; w.isMovableByWindowBackground = true
        w.isOpaque = false; w.backgroundColor = .clear; w.isReleasedWhenClosed = false
        w.contentView = NSHostingView(rootView: Onboarding(model: model)); w.center(); window = w
        NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil)
    }
    private func openPopover() {
        guard let b = item?.button else { return }
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
    }
    @objc private func togglePopover() { popover.isShown ? popover.performClose(nil) : openPopover() }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool {
        model.onboarded ? openPopover() : showOnboarding(); return true
    }
    func applicationWillTerminate(_ n: Notification) { model.shutdown() }
}
