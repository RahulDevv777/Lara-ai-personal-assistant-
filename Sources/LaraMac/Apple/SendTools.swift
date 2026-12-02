import Foundation
import LaraCore

/// `send_message`: the one way Lara sends a message or an email. Owner's rule (2026-12-02): email asks
/// first with the exact recipient, subject and text; iMessage and SMS just send.
public enum SendTools {
    static let messagesSend = """
    on run argv
        set handle to item 1 of argv
        set msg to item 2 of argv
        set kind to item 3 of argv
        tell application "Messages"
            if kind is "SMS" then
                set svc to 1st account whose service type = SMS
            else
                set svc to 1st account whose service type = iMessage
            end if
            try
                set p to participant handle of svc
            on error
                set p to buddy handle of svc
            end try
            send msg to p
        end tell
        return "sent"
    end run
    """

    /// argv: to, subject, body.
    static let mailSend = """
    on run argv
        tell application "Mail"
            set m to make new outgoing message with properties {subject:(item 2 of argv), content:(item 3 of argv), visible:false}
            tell m to make new to recipient at end of to recipients with properties {address:(item 1 of argv)}
            send m
        end tell
        return "sent"
    end run
    """

    enum Channel: String { case imessage, sms, mail }

    public static func make(contacts: ContactBook, run: @escaping Script.Runner = Script.live) -> [ToolSpec] {
        let send = ToolSpec(
            declaration: ToolDeclaration(
                name: "send_message",
                description: "Send a message for the owner. channel imessage (default) or sms through Messages, or mail through Mail (with subject). to: a name from Contacts, a phone number or an email address. iMessage and SMS send straight away; an email is shown to the owner to approve first.",
                parameters: .object([
                    "to": .string("Name, phone number or email address"), "text": .string("The exact message"),
                    "channel": .string("imessage, sms or mail", oneOf: ["imessage", "sms", "mail"]), "subject": .string("mail: the subject"),
                ], required: ["to", "text"])),
            timeout: .seconds(60),
            classify: { a in
                let channel = Channel(rawValue: a["channel"]?.stringValue ?? "imessage") ?? .imessage
                // An email is approved with its exact address, so a name is looked up first (and sends nothing).
                guard channel == .mail, a["to"]?.stringValue?.contains("@") == true else { return .act }
                let subject = a["subject"]?.stringValue ?? ""
                return .outward(.sendMail, summary: "Email \(a["to"]?.stringValue ?? "?")" + (subject.isEmpty ? "" : ", subject \"\(subject)\"")
                                 + ":\n\"\(a["text"]?.stringValue ?? "")\"\nSend it?")
            },
            run: { a, _ in
                let channel = Channel(rawValue: a["channel"]?.stringValue ?? "imessage") ?? .imessage
                let to = a["to"]?.stringValue?.trimmingCharacters(in: .whitespaces) ?? ""
                let text = a["text"]?.stringValue ?? ""
                guard !to.isEmpty, !text.isEmpty else { return .failed("I need who to send it to and what to say.") }
                if channel == .mail, !to.contains("@") {
                    let hint: String
                    if case .success(let r) = await recipient(to, channel: .mail, contacts: contacts) { hint = " \(r.name)'s is \(r.handle)." } else { hint = "" }
                    return .failed("Nothing sent: an email needs the exact address so the owner can approve it.\(hint) Call send_message again with that address.")
                }
                let who: (name: String, handle: String)
                switch await recipient(to, channel: channel, contacts: contacts) {
                case .failure(let e): return .failed(e.errorDescription ?? "I couldn't work out who that is.")
                case .success(let r): who = r
                }
                if channel == .mail {
                    _ = try await run(mailSend, [who.handle, a["subject"]?.stringValue ?? "", text])
                    return .ok("Emailed \(who.name) (\(who.handle)).")
                }
                _ = try await run(messagesSend, [who.handle, text, channel == .sms ? "SMS" : "iMessage"])
                return .ok("Sent to \(who.name) by \(channel == .sms ? "SMS" : "iMessage") (\(who.handle)).")
            })
        return [send]
    }

    /// A phone number or address as given, or the one person in Contacts with that name.
    static func recipient(_ to: String, channel: Channel, contacts: ContactBook) async -> Result<(name: String, handle: String), HandsError> {
        if to.contains("@") { return .success((to, to)) }
        let digits = to.filter { $0.isNumber }
        if digits.count >= 6, to.allSatisfy({ $0.isNumber || " +-().".contains($0) }) {
            if channel == .mail { return .failure(HandsError("An email needs an email address, not a phone number.")) }
            return .success((to, to))
        }
        let found: [ContactInfo]
        do { found = try await contacts.find(to) } catch { return .failure(HandsError(error.localizedDescription)) }
        let usable = found.filter { channel == .mail ? !$0.emails.isEmpty : !$0.phones.isEmpty || !$0.emails.isEmpty }
        let exact = usable.filter { $0.name.compare(to, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
        let pick = exact.count == 1 ? exact : usable
        switch pick.count {
        case 0:
            if !found.isEmpty, channel == .mail { return .failure(HandsError("\(found[0].name) has no email address in Contacts.")) }
            return .failure(HandsError("I can't find \(to) in Contacts. Give me their number or address."))
        case 1:
            let c = pick[0]
            let handle = channel == .mail ? c.emails[0] : (c.phones.first ?? c.emails[0])
            return .success((c.name, handle))
        default:
            return .failure(HandsError("Nothing sent: \(pick.prefix(5).map(\.name).joined(separator: " or ")) — which one?"))
        }
    }
}
