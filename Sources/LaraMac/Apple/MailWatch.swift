import Foundation
import LaraCore

/// What a mail watch reads from Apple Mail: the newest inbox messages, and one message's text. Reads only.
public enum MailWatch {
    public struct Message: Sendable, Equatable {
        public let id: String
        public let sender: String
        public let subject: String
        public let received: Date
    }

    /// The 50 newest inbox messages, each with how many seconds ago it came (no date text, so no locale trouble).
    static let newest = """
    on run argv
        set out to ""
        tell application "Mail"
            set msgs to messages of inbox
            set k to 50
            if (count of msgs) < k then set k to count of msgs
            repeat with i from 1 to k
                set m to item i of msgs
                set ago to ((current date) - (date received of m)) as integer
                set out to out & (id of m) & tab & (sender of m) & tab & (subject of m) & tab & ago & linefeed
            end repeat
        end tell
        return out
    end run
    """

    /// Messages received after `since`, newest first.
    public static func newMessages(since: Date, now: Date = Date()) async throws -> [Message] {
        fresh(parse(try await Script.run(newest, args: []), now: now), since: since)
    }

    /// A message's time is worked out from whole seconds ago, so it can drift a little between looks:
    /// one already seen must not come back as new.
    static func fresh(_ messages: [Message], since: Date) -> [Message] {
        messages.filter { $0.received > since.addingTimeInterval(5) }
    }

    static func parse(_ out: String, now: Date) -> [Message] {
        out.split(separator: "\n").compactMap { line in
            let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard f.count >= 4, let ago = Double(f[3].trimmingCharacters(in: .whitespaces)) else { return nil }
            return Message(id: f[0], sender: f[1], subject: f[2], received: now.addingTimeInterval(-ago))
        }
    }

    /// The start of one message's text, for the call.
    public static func text(id: String) async throws -> String {
        guard Int(id) != nil else { return "" }
        let all = try await Script.run(NotesMail.mailRead, args: [id])
        let body = all.components(separatedBy: "\n\n").dropFirst().joined(separator: "\n\n")
        return String(body.split(whereSeparator: \.isWhitespace).joined(separator: " ").prefix(600))
    }

    /// The first two sentences, for saying on the phone.
    public static func gist(_ text: String) -> String {
        var out = "", n = 0
        for s in text.split(separator: ".", omittingEmptySubsequences: true) where n < 2 {
            out += s.trimmingCharacters(in: .whitespaces) + ". "; n += 1
        }
        return String(out.trimmingCharacters(in: .whitespaces).prefix(300))
    }
}
