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
    private var item: NSStatusItem?, window: NSWindow?, editor: NSWindow?
    private let panel = MenuPanel()
    private var outsideClick: Any?

    func applicationDidFinishLaunching(_ n: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength); self.item = item
        item.button?.target = self; item.button?.action = #selector(togglePopover)
        // A panel we place ourselves, not an NSPopover: the popover resized around its old frame, so the
        // content slid sideways or under the menu bar whenever it changed size.
        let host = NSHostingView(rootView: MenuBarView(model: model) { [weak self] size in self?.place(size) }.glass(22))
        host.sizingOptions = [.intrinsicContentSize]   // gives fittingSize without letting AppKit resize the panel
        panel.contentView = host
        model.onChange = { [weak self] in self?.refresh() }
        model.openEditor = { [weak self] in self?.showEditor() }
        refresh()
        model.updater.installWhenReady = CommandLine.arguments.contains("--update-now")
        if model.autoUpdate { model.updater.start() }
        if model.onboarded && !model.loginEnabled { model.setLogin(true) }   // always opens at login; no switch
        if CommandLine.arguments.contains("--customize") { showEditor() }   // open CodePad.app --args --customize
        else if !model.onboarded { showOnboarding() } else if !model.permission { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.openPopover() } }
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
    private func showEditor() {
        closePanel()
        if editor == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 640, height: 680),
                             styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
            w.titlebarAppearsTransparent = true; w.titleVisibility = .hidden; w.isMovableByWindowBackground = true
            w.isOpaque = false; w.backgroundColor = .clear; w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: MappingEditor(model: model)); w.center(); editor = w
        }
        model.editorMessage = nil
        NSApp.activate(ignoringOtherApps: true); editor?.makeKeyAndOrderFront(nil)
    }
    private func openPopover() {
        NSApp.activate(ignoringOtherApps: true)
        if let v = panel.contentView { place(v.fittingSize) }
        panel.makeKeyAndOrderFront(nil)
        if outsideClick == nil {
            outsideClick = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in self?.closePanel() }
        }
    }
    private func closePanel() {
        panel.orderOut(nil)
        if let m = outsideClick { NSEvent.removeMonitor(m); outsideClick = nil }
    }
    /// Pins the panel's top just under the menu-bar icon, so it only ever grows downward.
    private func place(_ size: CGSize) {
        guard let bar = item?.button?.window, let screen = bar.screen ?? NSScreen.main else { return }
        let area = screen.visibleFrame
        let x = min(max(bar.frame.midX - size.width / 2, area.minX + 8), area.maxX - size.width - 8)
        let top = bar.frame.minY - 6
        panel.setFrame(NSRect(x: x, y: top - size.height, width: size.width, height: size.height), display: true)
    }
    @objc private func togglePopover() { panel.isVisible ? closePanel() : openPopover() }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool {
        model.onboarded ? openPopover() : showOnboarding(); return true
    }
    func applicationWillTerminate(_ n: Notification) { model.shutdown() }
}

final class MenuPanel: NSPanel {
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        level = .statusBar; isOpaque = false; backgroundColor = .clear; hasShadow = true
        isReleasedWhenClosed = false; collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }
    override var canBecomeKey: Bool { true }
}
