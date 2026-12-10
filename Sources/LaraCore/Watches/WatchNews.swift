import Foundation

/// Watch reports that couldn't be said yet (she was talking or busy). A report is only worth hearing while it is
/// current: only the newest per watch waits, and one whose watch was stopped is never said.
public struct WatchNews: Sendable {
    private var waiting: [(id: Int64, line: String)] = []
    public init() {}

    public var isEmpty: Bool { waiting.isEmpty }

    public mutating func add(_ id: Int64, _ line: String) {
        waiting.removeAll { $0.id == id }
        waiting.append((id, line))
    }

    public mutating func drop(_ id: Int64) { waiting.removeAll { $0.id == id } }

    /// The next report to say, oldest first; reports of watches that no longer exist are thrown away.
    public mutating func next(existing: Set<Int64>) -> (id: Int64, line: String)? {
        waiting.removeAll { !existing.contains($0.id) }
        return waiting.isEmpty ? nil : waiting.removeFirst()
    }
}

public enum WatchReport {
    /// What she says on the Mac: the first sentence of the finding, at most about 160 characters.
    public static func short(_ says: String) -> String {
        var t = says.split(whereSeparator: \.isNewline).first.map(String.init)?.trimmingCharacters(in: .whitespaces) ?? ""
        if let r = t.range(of: #"(?<=[a-z0-9%)\]])[.!?](\s|$)"#, options: [.regularExpression, .caseInsensitive]) { t = String(t[..<r.lowerBound]) }
        if t.count > 160 {
            t = String(t.prefix(160))
            if let space = t.lastIndex(of: " ") { t = String(t[..<space]) }
        }
        t = t.trimmingCharacters(in: CharacterSet(charactersIn: " .,;:"))
        return t.isEmpty ? t : t + "."
    }
}
