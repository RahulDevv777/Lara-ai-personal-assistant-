import CoreGraphics
import Foundation

/// Picks the control a person means by some visible words.
public enum TextMatch {
    static let clickable: Set<String> = ["AXButton", "AXLink", "AXMenuItem", "AXTab", "AXMenuButton", "AXPopUpButton", "AXCheckBox", "AXRadioButton"]

    static func normal(_ s: String) -> String {
        s.lowercased().trimmingCharacters(in: .punctuationCharacters.union(.whitespacesAndNewlines))
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    public static func best(_ words: String, in controls: [UIControl], near: String? = nil, nearFrames: [CGRect] = []) -> (control: UIControl, note: String?)? {
        let w = normal(words)
        guard !w.isEmpty else { return nil }
        let scored: [(UIControl, Int)] = controls.compactMap { c in
            let t = normal(c.text)
            guard !t.isEmpty else { return nil }
            var s: Int
            if t == w { s = 3 } else if t.hasPrefix(w) { s = 2 } else if t.contains(w) { s = 1 } else { return nil }
            if clickable.contains(c.role) { s += 1 }
            if !c.enabled { s -= 2 }
            return (c, s)
        }
        guard !scored.isEmpty else { return nil }
        let top = scored.map(\.1).max()!
        var tied = scored.filter { $0.1 == top }.map(\.0)
        func centre(_ r: CGRect) -> CGPoint { CGPoint(x: r.midX, y: r.midY) }
        if !nearFrames.isEmpty {
            func dist(_ c: UIControl) -> CGFloat {
                guard let f = c.frame else { return .greatestFiniteMagnitude }
                return nearFrames.map { hypot(centre($0).x - centre(f).x, centre($0).y - centre(f).y) }.min() ?? .greatestFiniteMagnitude
            }
            tied.sort { dist($0) < dist($1) }
        } else {
            tied.sort { ($0.frame?.minY ?? 0, $0.frame?.minX ?? 0) < ($1.frame?.minY ?? 0, $1.frame?.minX ?? 0) }
        }
        let chosen = tied[0]
        let note = scored.count > 1 ? "There were \(scored.count) matches for \"\(words)\"; I used the \(chosen.role.dropFirst(2).lowercased()) \"\(chosen.text)\"." : nil
        return (chosen, note)
    }
}
