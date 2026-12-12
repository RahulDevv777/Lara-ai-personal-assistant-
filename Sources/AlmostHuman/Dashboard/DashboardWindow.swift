import AppKit
import SwiftUI

/// The dashboard window and the menu-bar logo. A click on the logo shows a menu (Open Dashboard, Talk, Settings, Quit);
/// "Open Dashboard" opens the window. While the window is open Almost Human also shows in the Dock, like any app.
@MainActor
final class DashboardController: NSObject, NSWindowDelegate, NSMenuDelegate {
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
        let talk = NSMenuItem(title: "Talk to Almost Human  (tap Right Shift)", action: #selector(talk), keyEquivalent: ""); talk.target = self
        let settings = NSMenuItem(title: "Settings…", action: #selector(settings), keyEquivalent: ","); settings.target = self
        let quit = NSMenuItem(title: "Quit Almost Human", action: #selector(quit), keyEquivalent: "q"); quit.target = self
        [open, talk, .separator(), settings, .separator(), quit].forEach(menu.addItem)
        item.button?.image = AssistantMark.menuBarImage()
        item.button?.image?.accessibilityDescription = "Almost Human"
        item.button?.toolTip = "Almost Human"
        item.menu = menu
        menu.delegate = self
        // Only a background (menu-bar) app may show the pill over other apps' full-screen spaces. So she is a Dock app
        // only while the owner is in the dashboard; the moment they go to another app she is a background app again,
        // and the dashboard stays open behind (owner, 2026-12-11: "any tab, anywhere I am, Almost Human should be there").
        let center = NotificationCenter.default
        center.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { if NSApp.activationPolicy() != .accessory { NSApp.setActivationPolicy(.accessory) } }
        }
        center.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard self?.isOpen == true, NSApp.activationPolicy() != .regular else { return }
                NSApp.setActivationPolicy(.regular)
            }
        }
    }

    // Logged so a menu that "didn't open" or a Talk that "did nothing" can be told apart next time (2026-12-11).
    func menuWillOpen(_ menu: NSMenu) { model.notice("menu opened") }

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
        w.title = "Almost Human"
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isReleasedWhenClosed = false
        w.minSize = NSSize(width: 860, height: 560)
        w.contentView = NSHostingView(rootView: DashboardView(model: model))
        w.delegate = self
        if !w.setFrameUsingName("AssistantDashboard") { w.center() }
        w.setFrameAutosaveName("AssistantDashboard")
        return w
    }

    func windowWillClose(_ notification: Notification) {
        // Back to a menu-bar-only app, so she is not in the Dock when nothing of hers is open.
        DispatchQueue.main.async {
            if NSApp.windows.contains(where: { $0.isVisible && $0.canBecomeMain && $0 !== self.window }) { return }
            NSApp.setActivationPolicy(.accessory)
        }
    }

    @objc private func talk() {
        model.notice("menu talk")
        model.wakeUp { $0.summon() }
    }
    @objc private func settings() { show(page: .brains) }
    @objc private func quit() { NSApplication.shared.terminate(nil) }
}
