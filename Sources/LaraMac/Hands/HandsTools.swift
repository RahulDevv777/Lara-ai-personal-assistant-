import Foundation
import LaraCore

/// Lara's `windows`, `inspect` and `operate` tools.
public enum HandsTools {
    /// Apps Lara never reads or works: password managers and herself.
    static let handsOff = ["keychain access", "passwords", "1password", "bitwarden", "lastpass", "dashlane", "lara"]

    static func isHandsOff(_ target: String?) -> Bool {
        guard let t = target?.lowercased().trimmingCharacters(in: .whitespaces), !t.isEmpty else { return false }
        return handsOff.contains { t == $0 || t.hasPrefix($0 + " ") }
    }

    static let offReason = "That app holds passwords or is me, so I don't read or work it."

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
                description: "Work an app for the owner: a list of steps run in order in one app. Prefer click_text and fill by visible words (no inspect needed when you know the words); choose picks from a menu; key presses keys (cmd shortcuts on a Mac); type types into the focused field. Put a whole task in one call. The result shows the window afterwards; check it. After sending or posting, look at the screen to confirm.",
                parameters: .object(["target": .string("front (default) or an app name"), "steps": .array(of: stepSchema)], required: ["steps"])),
            timeout: .seconds(90),
            classify: { a in
                let target = a["target"]?.stringValue
                if isHandsOff(target) { return .blocked(offReason) }
                let steps = (a["steps"]?.arrayValue ?? []).compactMap(Step.parse)
                if steps.count > 30 { return .blocked("That's too many steps for one go; split it up.") }
                let app = (target?.isEmpty == false && target?.lowercased() != "front") ? target! : "the front app"
                for s in steps where s.kind == .clickText || s.kind == .choose {
                    let words = (s.kind == .choose ? s.option : s.text) ?? ""
                    if RiskyLabels.kind(of: words) != nil { return .outward(.riskyClick, summary: "Click \"\(words)\" in \(app)?") }
                }
                return .act
            },
            run: { a, _ in
                let steps = (a["steps"]?.arrayValue ?? []).compactMap(Step.parse)
                guard !steps.isEmpty else { return .failed("No steps I understand.") }
                return await StepRunner(driver: driver).run(steps, target: a["target"]?.stringValue ?? "front")
            })

        return [windows, inspect, operate]
    }
}
