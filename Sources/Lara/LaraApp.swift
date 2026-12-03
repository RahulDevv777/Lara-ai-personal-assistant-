import AVFoundation
import Combine
import SwiftUI
import LaraMac

@main
struct LaraApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra("Lara", systemImage: "circle.hexagongrid") {
            Button("Talk to Lara  (tap Right Shift)") { delegate.model.wakeUp { $0.summon() } }
            Divider()
            SettingsLink { Text("Settings…") }
            Divider()
            Button("Quit Lara") { NSApplication.shared.terminate(nil) }
        }
        Settings {
            SettingsView(model: delegate.model)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    lazy var model = AppModel()
    private var panel: OverlayPanel?
    private var watch: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let m = model
        let panel = OverlayPanel(content: OverlayView(model: m, lara: m.coordinator, confirmer: m.confirmer))
        self.panel = panel
        watch = m.coordinator.$state.combineLatest(m.confirmer.$question).sink { [weak panel] state, question in
            guard let panel else { return }
            if state == .hidden && question == nil {
                panel.orderOut(nil)
            } else if !panel.isVisible {
                panel.place()
                panel.orderFrontRegardless()
            }
        }
        // First run: ask for the microphone and point to Settings if there is no key yet.
        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
            AVCaptureDevice.requestAccess(for: .audio) { _ in }
        }
        if m.keys.key(for: "nvidia") == nil && m.keys.key(for: "gemini") == nil {
            NSApp.activate(ignoringOtherApps: true)
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        }
    }
}
