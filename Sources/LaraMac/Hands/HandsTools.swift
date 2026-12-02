import Foundation
import LaraCore

/// Lara's `windows`, `inspect` and `operate` tools.
public enum HandsTools {
    /// Apps Lara never reads or works: password managers and herself.
    static let handsOff = ["keychain access", "passwords", "1password", "bitwarden", "lastpass", "dashlane", "lara"]
    static let blockedBundles = ["com.apple.keychainaccess", "com.apple.passwords", "com.agilebits", "com.1password",
                                 "com.bitwarden", "com.lastpass", "com.dashlane", "ai.lara.app"]
    static let offReason = "That app holds passwords or is me, so I don't read or work it."

    static func isHandsOff(_ name: String?) -> Bool {
        guard let t = name?.lowercased().trimmingCharacters(in: .whitespaces), !t.isEmpty else { return false }
        return handsOff.contains { t == $0 || t.hasPrefix($0 + " ") || $0.hasPrefix(t) && t.count >= 4 }
    }

    /// Whether an app is off limits, by bundle id, or by name.
    public static func blocksApp(bundleID: String?, name: String?) -> Bool {
        if let b = bundleID?.lowercased(), blockedBundles.contains(where: { b == $0 || b.hasPrefix($0 + ".") }) { return true }
        return isHandsOff(name)
    }

    /// Steps that can send or submit without a risky word: Return/Enter, a click at a point, typing a line break.
    static func submits(_ s: Step) -> Bool {
        switch s.kind {
        case .clickAt: return true
        case .key: return KeyCombo.parse(s.key ?? "").map { ["return", "enter"].contains($0.key) } ?? false
        case .type: return (s.text ?? "").contains("\n") || (s.text ?? "").contains("\r")
        default: return false
        }
    }

    static func classifyOperate(_ a: JSONValue) -> RiskClass {
        let target = a["target"]?.stringValue
        if isHandsOff(target) { return .blocked(offReason) }
        let steps = (a["steps"]?.arrayValue ?? []).compactMap(Step.parse)
        if steps.count > 30 { return .blocked("That's too many steps for one go; split it up.") }
        let app = (target?.isEmpty == false && target?.lowercased() != "front") ? target! : "the front app"
        for s in steps where s.kind == .clickText || s.kind == .choose {
            let words = (s.kind == .choose ? s.option : s.text) ?? ""
            if RiskyLabels.kind(of: words) != nil { return .outward(.riskyClick, summary: "Click \"\(words)\" in \(app)?") }
        }
        // Return right after filling a search box just runs a search; anywhere else it may send something.
        let submitting = steps.enumerated().filter { i, s in
            guard submits(s) else { return false }
            if s.kind == .key, i > 0, steps[i - 1].kind == .fill, (steps[i - 1].field ?? "").lowercased().contains("search") { return false }
            return true
        }.map(\.element)
        if let s = submitting.first {
            let what = s.kind == .clickAt ? "Click a spot" : s.kind == .key ? "Press \(s.key ?? "Return")" : "Type a line break"
            return .outward(.riskyClick, summary: "\(what) in \(app)? It may send or submit something.")
        }
        return .act
    }

    public static func make(driver: AppDriver, listWindows: @escaping @Sendable () async -> [String]) -> [ToolSpec] {
        let windows = ToolSpec(
            declaration: ToolDeclaration(name: "windows", description: "List the open app windows, front first.", parameters: .object([:])),
            classify: { _ in .observe },
            run: { _, _ in
                let list = await listWindows()
                return .ok(list.isEmpty ? "No windows are open." : list.joined(separator: "\n"))
            })

        let inspect = ToolSpec(
            declaration: ToolDeclaration(
                name: "inspect",
                description: "Read an app's window: its buttons, links, fields and menus (numbered) and the text on screen, including text scrolled out of view. Use it when you don't already know the words of what to click or fill. target: 'front' (default) or an app name.",
                parameters: .object(["target": .string("front or an app name")])),
            timeout: .seconds(20),
            classify: { a in isHandsOff(a["target"]?.stringValue) ? .blocked(offReason) : .observe },
            run: { a, _ in
                let w = try await driver.window(a["target"]?.stringValue ?? "front")
                let r = UITree.controls(from: w.root)
                return .ok("\(w.app):\n" + UITree.describe(r.controls, text: r.text, truncated: r.truncated))
            })

        let stepSchema = JSONSchema.object([
            "do": .string("What to do", oneOf: Step.Kind.allCases.map(\.rawValue)),
            "text": .string("click_text: the visible words to click. fill/type: the text to enter."),
            "field": .string("fill/choose: the field or menu's label or placeholder as shown"),
            "option": .string("choose: the option to pick"),
            "near": .string("click_text: other words close to the right one, when the words appear more than once"),
            "key": .string("key: a key or combination like return, tab, escape, cmd+a, cmd+shift+t"),
            "direction": .string("scroll: up, down, left or right", oneOf: ["up", "down", "left", "right"]),
            "amount": .integer("scroll: how far, 1–50"),
            "x": .number("click_at: screen x in points"), "y": .number("click_at: screen y in points"),
            "seconds": .number("wait: up to 5"),
        ], required: ["do"])

        let operate = ToolSpec(
            declaration: ToolDeclaration(
                name: "operate",
                description: "Work an app for the owner: a list of steps run in order in one app. Prefer click_text and fill by visible words (no inspect needed when you know the words); choose picks from a menu; key presses keys (cmd shortcuts on a Mac); type types into the focused field. Put a whole task in one call. For a web search, open the search page's address instead of typing into a box. The result shows the window afterwards; check it. After sending or posting, look at the screen to confirm.",
                parameters: .object(["target": .string("front (default) or an app name"), "steps": .array(of: stepSchema)], required: ["steps"])),
            timeout: .seconds(90),
            classify: { a in classifyOperate(a) },
            run: { a, _ in
                let steps = (a["steps"]?.arrayValue ?? []).compactMap(Step.parse)
                guard !steps.isEmpty else { return .failed("No steps I understand.") }
                // This only runs after the safety gate: an outward batch means the owner already said yes.
                let approved: Bool = { if case .outward = classifyOperate(a) { return true }; return false }()
                return await StepRunner(driver: driver).run(steps, target: a["target"]?.stringValue ?? "front", approvedRisky: approved)
            })

        return [windows, inspect, operate]
    }
}
