import Foundation
@testable import LaraCore

extension ToolSpec {
    /// A harmless observe tool for tests: empty schema, returns "ok".
    static func test(_ name: String, unavailable: String? = nil) -> ToolSpec {
        ToolSpec(
            declaration: ToolDeclaration(name: name, description: "test tool", parameters: .object([:])),
            classify: { _ in .observe },
            run: { _, _ in .ok("ok") },
            unavailableReason: { unavailable }
        )
    }
}
