import AppKit
import ApplicationServices
import ScreenCaptureKit
import Vision

/// Works real apps: Accessibility to read and press, CGEvents for keys, typing, scrolling and clicks,
/// and Vision to find words Accessibility can't see.
public struct MacDriver: AppDriver {
    public init() {}

    private func app(_ target: String) async throws -> NSRunningApplication {
        guard AXIsProcessTrusted() else {
            throw HandsError("Accessibility permission is off for Lara. Turn it on in System Settings, Privacy & Security, Accessibility.")
        }
        let t = target.trimmingCharacters(in: .whitespaces).lowercased()
        let me = ProcessInfo.processInfo.processIdentifier
        let found: NSRunningApplication? = await MainActor.run {
            if t.isEmpty || t == "front" { return NSWorkspace.shared.frontmostApplication }
            let apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
            return apps.first { $0.localizedName?.lowercased() == t } ?? apps.first { $0.localizedName?.lowercased().hasPrefix(t) == true }
        }
        guard let found, found.processIdentifier != me else { throw HandsError("\(target) isn't open. Open it first.") }
        return found
    }

    public func window(_ target: String) async throws -> (app: String, root: UINode) {
        let a = try await app(target)
        let el = AXUIElementCreateApplication(a.processIdentifier)
        AXUIElementSetMessagingTimeout(el, 0.5)
        var w: CFTypeRef?
        if AXUIElementCopyAttributeValue(el, kAXFocusedWindowAttribute as CFString, &w) != .success || w == nil {
            var list: CFTypeRef?
            if AXUIElementCopyAttributeValue(el, kAXWindowsAttribute as CFString, &list) == .success, let first = (list as? [AXUIElement])?.first {
                w = first
            }
        }
        guard let w else { throw HandsError("\(a.localizedName ?? target) has no window open.") }
        return (a.localizedName ?? target, AXNode(w as! AXUIElement))
    }

    public func bringToFront(_ name: String) async -> Bool {
        guard let a = try? await app(name) else { return false }
        await MainActor.run { _ = a.activate() }
        for _ in 0..<20 {
            let front = await MainActor.run { NSWorkspace.shared.frontmostApplication?.processIdentifier }
            if front == a.processIdentifier { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    static let keyCodes: [String: CGKeyCode] = [
        "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12, "w": 13, "e": 14,
        "r": 15, "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23, "9": 25, "7": 26, "8": 28, "0": 29,
        "o": 31, "u": 32, "i": 34, "p": 35, "l": 37, "j": 38, "k": 40, "n": 45, "m": 46,
        "return": 36, "enter": 36, "tab": 48, "space": 49, "delete": 51, "backspace": 51, "escape": 53, "esc": 53,
        "left": 123, "right": 124, "down": 125, "up": 126, "pageup": 116, "pagedown": 121, "home": 115, "end": 119,
        "f1": 122, "f2": 120, "f3": 99, "f4": 118, "f5": 96, "f6": 97, "f7": 98, "f8": 100, "f9": 101, "f10": 109, "f11": 103, "f12": 111,
    ]

    public func key(_ combo: String) async throws {
        guard let k = KeyCombo.parse(combo), let code = Self.keyCodes[k.key] else { throw HandsError("I don't know the key \(combo).") }
        var flags = CGEventFlags()
        if k.cmd { flags.insert(.maskCommand) }
        if k.shift { flags.insert(.maskShift) }
        if k.option { flags.insert(.maskAlternate) }
        if k.ctrl { flags.insert(.maskControl) }
        for down in [true, false] {
            guard let e = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down) else { continue }
            e.flags = flags
            e.post(tap: .cghidEventTap)
        }
        try await Task.sleep(for: .milliseconds(60))
    }

    public func type(_ text: String) async throws {
        var rest = Substring(text)
        while !rest.isEmpty {
            let piece = Array(rest.prefix(20).utf16)
            rest = rest.dropFirst(20)
            for down in [true, false] {
                guard let e = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: down) else { continue }
                e.keyboardSetUnicodeString(stringLength: piece.count, unicodeString: piece)
                e.post(tap: .cghidEventTap)
            }
            try await Task.sleep(for: .milliseconds(15))
        }
    }

    public func scroll(_ direction: String, amount: Int, in frame: CGRect?) async throws {
        if let f = frame { CGWarpMouseCursorPosition(CGPoint(x: f.midX, y: f.midY)) }
        let n = Int32(amount)
        let (dy, dx): (Int32, Int32) = switch direction.lowercased() {
        case "up": (n, 0)
        case "left": (0, n)
        case "right": (0, -n)
        default: (-n, 0)
        }
        CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 2, wheel1: dy, wheel2: dx, wheel3: 0)?.post(tap: .cghidEventTap)
        try await Task.sleep(for: .milliseconds(150))
    }

    public func click(at point: CGPoint) async throws {
        for type in [CGEventType.leftMouseDown, .leftMouseUp] {
            CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
        }
        try await Task.sleep(for: .milliseconds(100))
    }

    public func findTextOnScreen(_ words: String, app name: String) async throws -> CGPoint? {
        let a = try await app(name)
        let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
        let windows = content.windows.filter { $0.owningApplication?.processID == a.processIdentifier && $0.windowLayer == 0 }
        guard let window = windows.max(by: { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }) else { return nil }
        let config = SCStreamConfiguration()
        config.width = Int(window.frame.width * 2); config.height = Int(window.frame.height * 2)
        let image = try await SCScreenshotManager.captureImage(contentFilter: SCContentFilter(desktopIndependentWindow: window), configuration: config)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        try VNImageRequestHandler(cgImage: image).perform([request])
        let want = TextMatch.normal(words)
        let hits = (request.results ?? []).compactMap { obs -> CGRect? in
            guard let s = obs.topCandidates(1).first?.string, TextMatch.normal(s).contains(want) else { return nil }
            return obs.boundingBox
        }
        guard let box = hits.first else { return nil }
        let f = window.frame
        return CGPoint(x: f.minX + box.midX * f.width, y: f.minY + (1 - box.midY) * f.height)
    }

    /// Open windows, front first, as "App — Title".
    public static func listWindows() -> [String] {
        let me = ProcessInfo.processInfo.processIdentifier
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        var out: [String] = []
        for w in info {
            guard (w[kCGWindowLayer as String] as? Int) == 0, (w[kCGWindowOwnerPID as String] as? Int32) != me,
                  let app = w[kCGWindowOwnerName as String] as? String else { continue }
            let title = (w[kCGWindowName as String] as? String) ?? ""
            let line = title.isEmpty ? app : "\(app) — \(title)"
            if !out.contains(line) { out.append(line) }
        }
        if let first = out.first { out[0] = first + " (front)" }
        return out
    }
}
