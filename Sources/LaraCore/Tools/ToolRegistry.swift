import Foundation

/// The one list of tools. Every model and every voice mode is given the same declarations from here.
public struct ToolRegistry: Sendable {
    private let specs: [ToolSpec]

    public init(_ specs: [ToolSpec]) {
        var seen = Set<String>()
        for s in specs { precondition(seen.insert(s.name).inserted, "duplicate tool name \(s.name)") }
        self.specs = specs
    }

    public func spec(named name: String) -> ToolSpec? {
        specs.first { $0.name == name && $0.unavailableReason() == nil }
    }

    /// The tools that can run right now, in registry order.
    public var declarations: [ToolDeclaration] {
        specs.filter { $0.unavailableReason() == nil }.map(\.declaration)
    }

    public func unknownToolMessage(_ name: String) -> String {
        "There is no tool named \(name). Available tools: \(declarations.map(\.name).joined(separator: ", "))."
    }
}
