import Foundation
import LaraCore

/// Calls to place later, kept in memory only: a call set for in 2 minutes is lost if Lara quits first.
public actor CallScheduler {
    public static let maxPending = 5, maxMinutes = 1440
    private var tasks: [Int: Task<Void, Never>] = [:]
    private var next = 0
    private let place: @Sendable (String) async -> Bool
    private let sleep: @Sendable (Duration) async -> Void

    public init(place: @escaping @Sendable (String) async -> Bool, sleep: @escaping @Sendable (Duration) async -> Void = { try? await Task.sleep(for: $0) }) {
        self.place = place; self.sleep = sleep
    }

    public var count: Int { tasks.count }

    /// False when `minutes` is out of range or 5 calls are already waiting.
    public func schedule(_ opening: String, minutes: Int) -> Bool {
        guard (1...Self.maxMinutes).contains(minutes), tasks.count < Self.maxPending else { return false }
        next += 1
        let id = next, place = place, sleep = sleep
        tasks[id] = Task { [weak self] in
            await sleep(.seconds(minutes * 60))
            // A busy line gets a few more tries; then it is given up on.
            for attempt in 0..<6 where !Task.isCancelled {
                if await place(opening) { break }
                if attempt < 5 { await sleep(.seconds(20)) }
            }
            await self?.done(id)
        }
        return true
    }

    func done(_ id: Int) { tasks[id] = nil }

    public func cancelAll() { tasks.values.forEach { $0.cancel() }; tasks = [:] }
}

/// "Lara calls you": the one tool that rings the owner's own phone, now or in a few minutes.
public enum PhoneTool {
    /// `place` asks for a call that opens with the given line; false when it can't be placed now.
    /// `later` keeps a call for some minutes from now; false when it can't be kept.
    public static func make(place: @escaping @Sendable (String) async -> Bool,
                            later: (@Sendable (String, Int) async -> Bool)? = nil) -> ToolSpec {
        ToolSpec(
            declaration: ToolDeclaration(
                name: "call_me",
                description: """
                    Ring the owner's own phone and talk to them there. Use it only when the owner asks you to call them: now, \
                    or later ("call me back in 2 minutes", "call me and remind me to ..."). For a later call give minutes. \
                    It never calls anyone else. Give a short opening line to say when they answer, \
                    and if they asked to be reminded of something, put the reminder in that line.
                    """,
                parameters: .object(["opening": .string("what to say first when they pick up, one or two short sentences"),
                                     "minutes": .integer("ring this many minutes from now (1 to 1440); leave out to ring now")], required: ["opening"])),
            classify: { _ in .act },
            run: { a, _ in
                let line = a["opening"]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !line.isEmpty else { return .failed("Say what to open the call with.") }
                if let minutes = a["minutes"]?.intValue {
                    guard let later, await later(line, minutes) else {
                        return .failed("I couldn't set that call: it must be 1 to 1440 minutes from now, with at most 5 waiting. Tell the owner in words.")
                    }
                    return .ok("The call is set for \(minutes) minute\(minutes == 1 ? "" : "s") from now, and is lost if Lara is closed before then. Tell the owner in one short line, and stop.")
                }
                guard await place(line) else {
                    return .failed("I can't ring right now: the phone line is off, not ready, busy, or I've called a lot this hour. Tell the owner in words instead.")
                }
                return .ok("The call is being placed to the owner's phone. Tell them in one short line that you're ringing them, and stop.")
            })
    }
}
