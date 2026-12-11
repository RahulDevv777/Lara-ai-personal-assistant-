import AVFoundation
import Combine
import SwiftUI
import LaraMac

@main
struct LaraApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        // Settings live in the dashboard. This scene only exists so the app has one; it is never shown.
        Settings { EmptyView() }
            .commands {
                CommandGroup(replacing: .appSettings) {
                    Button("Settings…") { delegate.dashboard?.show(page: .brains) }.keyboardShortcut(",")
                }
            }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    lazy var model = AppModel()
    private var panel: OverlayPanel?
    private var watch: AnyCancellable?
    private var corner: OverlayPanel?
    private(set) var dashboard: DashboardController?
    private var cornerWatch: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Never bring back windows from the last run: only the dashboard opens, once, at launch.
        UserDefaults.standard.set(false, forKey: "NSQuitAlwaysKeepsWindows")
        let m = model
        dashboard = DashboardController(model: m)
        let panel = OverlayPanel(content: OverlayView(model: m, lara: m.coordinator, confirmer: m.confirmer, typeBox: m.typeBox, open: { [weak self] in self?.dashboard?.show(page: $0) }), growsUp: true)
        self.panel = panel
        m.cards.bubble = panel
        m.cards.look = { [weak m] in m?.config.voice.look ?? .calm }
        m.board.look = { [weak m] in m?.config.voice.look ?? .calm }
        m.board.clip = { [speech = m.speechQueue] in await speech.clip }
        m.board.note = { [weak m] in m?.boardNote($0) }
        // Swiggy's payment page (the QR code the owner scans) opens in their default browser.
        m.connections.onOpen { url in Task { @MainActor in NSWorkspace.shared.open(url) } }
        watch = m.coordinator.$state.combineLatest(m.confirmer.$question, m.typeBox.$question).sink { [weak panel] state, question, box in
            guard let panel else { return }
            // The type box takes the keyboard, so what they type goes straight into it.
            if box != nil { DispatchQueue.main.async { NSApp.activate(ignoringOtherApps: true); panel.makeKeyAndOrderFront(nil) } }
            if state == .hidden && question == nil && box == nil {
                panel.orderOut(nil)
            } else if !panel.isVisible {
                panel.place()
                panel.orderFrontRegardless()
            }
        }
        let corner = OverlayPanel(content: AgentCornerView(model: m))
        self.corner = corner
        // After the change has been drawn, so the panel is sized to what is in it now.
        cornerWatch = m.$agentItems.receive(on: DispatchQueue.main).sink { [weak corner] items in
            guard let corner else { return }
            if items.isEmpty { return corner.orderOut(nil) }
            DispatchQueue.main.async {
                corner.placeTop()
                corner.orderFrontRegardless()
            }
        }
        // First run: ask for the microphone and point to Settings if there is no key yet.
        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
            AVCaptureDevice.requestAccess(for: .audio) { _ in }
        }
        // Opening Lara from Applications or Spotlight shows the dashboard first, at once (not after the Keychain is read).
        dashboard?.show()
        // The empty Settings window macOS brings back from the last run is closed: only the dashboard opens.
        for delay in [0.1, 0.5, 1.5] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                NSApp.windows.filter { $0.title == "Lara Settings" }.forEach { $0.close() }
            }
        }
        // With no key yet, the dashboard moves to Brains so the key can be added.
        Task { @MainActor in
            if await m.keys.noneSaved(["nvidia", "gemini"]) { self.dashboard?.show(page: .brains) }
        }
    }
}
