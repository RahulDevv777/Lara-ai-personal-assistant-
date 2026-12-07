import AppKit
import SwiftUI

/// The dashboard window and the menu-bar logo. A click on the logo shows a menu (Open Dashboard, Talk, Settings, Quit);
/// "Open Dashboard" opens the window. While the window is open Lara also shows in the Dock, like any app.
@MainActor
final class DashboardController: NSObject, NSWindowDelegate {
    private final class Window: NSWindow {
        override func cancelOperation(_ sender: Any?) { performClose(sender) }   // Esc
    }

    private let model: AppModel
    private var window: NSWindow?
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu: NSMenu

    init(model: AppModel) {
        self.model = model
        menu = NSMenu()
        super.init()
        let open = NSMenuItem(title: "Open Dashboard", action: #selector(openDashboard), keyEquivalent: ""); open.target = self
        let talk = NSMenuItem(title: "Talk to Lara  (tap Right Shift)", action: #selector(talk), keyEquivalent: ""); talk.target = self
        let settings = NSMenuItem(title: "Settings…", action: #selector(settings), keyEquivalent: ","); settings.target = self
        let quit = NSMenuItem(title: "Quit Lara", action: #selector(quit), keyEquivalent: "q"); quit.target = self
        [open, talk, .separator(), settings, .separator(), quit].forEach(menu.addItem)
        item.button?.image = NSImage(systemSymbolName: "circle.hexagongrid", accessibilityDescription: "Lara")
        item.button?.toolTip = "Lara"
        item.menu = menu
    }

    var isOpen: Bool { window?.isVisible == true }

    @objc private func openDashboard() { show() }

    /// Brings the dashboard to the front, on a page if one is named.
    func show(page: DashPage? = nil) {
        if let page { UserDefaults.standard.set(page.rawValue, forKey: "dashboard.page") }
        if window == nil { window = make() }
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        if window?.isMiniaturized == true { window?.deminiaturize(nil) }
        window?.makeKeyAndOrderFront(nil)
    }

    private func make() -> NSWindow {
        let w = Window(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 660),
                       styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                       backing: .buffered, defer: false)
        w.title = "Lara"
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isReleasedWhenClosed = false
        w.minSize = NSSize(width: 860, height: 560)
        w.contentView = NSHostingView(rootView: DashboardView(model: model))
        w.delegate = self
        if !w.setFrameUsingName("LaraDashboard") { w.center() }
        w.setFrameAutosaveName("LaraDashboard")
        return w
    }

    func windowWillClose(_ notification: Notification) {
        // Back to a menu-bar-only app, so she is not in the Dock when nothing of hers is open.
        DispatchQueue.main.async {
            if NSApp.windows.contains(where: { $0.isVisible && $0.canBecomeMain && $0 !== self.window }) { return }
            NSApp.setActivationPolicy(.accessory)
        }
    }

    @objc private func talk() { model.wakeUp { $0.summon() } }
    @objc private func settings() { show(page: .brains) }
    @objc private func quit() { NSApplication.shared.terminate(nil) }
}
