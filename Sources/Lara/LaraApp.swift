import SwiftUI
import LaraMac

@main
struct LaraApp: App {
    var body: some Scene {
        MenuBarExtra("Lara", systemImage: "circle.hexagongrid") {
            Button("Quit Lara") { NSApplication.shared.terminate(nil) }
        }
    }
}
