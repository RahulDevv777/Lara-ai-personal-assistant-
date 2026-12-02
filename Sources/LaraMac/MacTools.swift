import Foundation
import LaraCore

/// Every tool Lara has on a Mac, and how she describes the Mac to the model. Used by the app and by `lara-cli run`.
public enum MacTools {
    public static func all(screen: MacScreen) -> [ToolSpec] {
        FileTools.make(home: NSHomeDirectory()) + ScreenTools.make(screen: screen, opener: MacOpener())
            + HandsTools.make(driver: MacDriver(), listWindows: { MacDriver.listWindows() })
    }

    public static var platform: String {
        "This is a Mac (macOS \(ProcessInfo.processInfo.operatingSystemVersionString)). You can look at the screen, open apps, links, files and folders, read and list files, and work any app: read its window, click by visible words, fill fields, pick from menus, scroll, press keys and type."
    }
}
