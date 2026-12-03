import Foundation

/// Keeps what people typed and anything key-shaped out of the activity log.
public enum Redactor {
    private static let wordyKeys: Set<String> = ["text", "content", "body", "message", "password", "recipient", "recipient_name", "subject"]
    private static let secretPatterns = [
        #"sk-[A-Za-z0-9_-]{16,}"#, #"AIza[0-9A-Za-z_-]{20,}"#, #"nvapi-[A-Za-z0-9_-]{16,}"#, #"Bearer [A-Za-z0-9._-]{16,}"#,
    ]

    public static func args(_ value: JSONValue) -> JSONValue {
        switch value {
        case .object(let o):
            var out: [String: JSONValue] = [:]
            for (k, v) in o {
                if wordyKeys.contains(k.lowercased()), case .string(let s) = v { out[k] = .string("[\(s.count) chars]") }
                else { out[k] = args(v) }
            }
            return .object(out)
        case .array(let a): return .array(a.map(args))
        case .string(let s): return .string(text(s))
        default: return value
        }
    }

    public static func text(_ s: String) -> String {
        secretPatterns.reduce(s) { $0.replacingOccurrences(of: $1, with: "[redacted]", options: .regularExpression) }
    }
}
