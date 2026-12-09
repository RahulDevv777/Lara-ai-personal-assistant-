import Foundation
import LaraCore

/// "Lara calls you": the one tool that rings the owner's own phone.
public enum PhoneTool {
    /// `place` asks for a call that opens with the given line; false when it can't be placed now.
    public static func make(place: @escaping @Sendable (String) async -> Bool) -> ToolSpec {
        ToolSpec(
            declaration: ToolDeclaration(
                name: "call_me",
                description: """
                    Ring the owner's own phone and talk to them there. Use it only when the owner asks you to call them, \
                    or a job of theirs says to. It never calls anyone else. Give a short opening line to say when they answer.
                    """,
                parameters: .object(["opening": .string("what to say first when they pick up, one or two short sentences")], required: ["opening"])),
            classify: { _ in .act },
            run: { a, _ in
                let line = a["opening"]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !line.isEmpty else { return .failed("Say what to open the call with.") }
                guard await place(line) else {
                    return .failed("I can't ring right now: the phone line is off, not ready, busy, or I've called a lot this hour. Tell the owner in words instead.")
                }
                return .ok("The call is being placed to the owner's phone. Tell them in one short line that you're ringing them, and stop.")
            })
    }
}
