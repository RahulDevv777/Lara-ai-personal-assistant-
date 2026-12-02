import Foundation
import LaraCore

/// `send_message`: the one way Lara sends a message or an email. Owner's rule (2026-12-02): email asks
/// first with the exact recipient, subject and text; iMessage and SMS just send.
public enum SendTools {
    static let messagesSend = """
    on run argv
        set theHandle to item 1 of argv
        set msg to item 2 of argv
        set kind to item 3 of argv
        tell application "Messages"
            if kind is "SMS" then
                set svc to 1st account whose service type = SMS
            else
                set svc to 1st account whose service type = iMessage
            end if
            send msg to participant theHandle of svc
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

    enum Channel: String { case imessage, sms, mail, whatsapp, slack }

    static let callingCodes = ["IN": "91", "US": "1", "CA": "1", "GB": "44", "AE": "971", "AU": "61", "SG": "65", "DE": "49",
                               "FR": "33", "SA": "966", "QA": "974", "MY": "60", "NZ": "64", "IE": "353", "ZA": "27", "NG": "234", "PK": "92"]

    /// A phone number in full international form: a local number gets the owner's country code.
    static func e164(_ number: String, region: String) -> String {
        let plus = number.trimmingCharacters(in: .whitespaces).hasPrefix("+")
        var digits = number.filter(\.isNumber)
        if plus { return "+" + digits }
        if digits.hasPrefix("00") { return "+" + digits.dropFirst(2) }
        guard let code = callingCodes[region.uppercased()] else { return digits }
        if digits.hasPrefix("0") { digits.removeFirst() }
        if digits.hasPrefix(code), digits.count > 10 { return "+" + digits }
        return "+" + code + digits
    }

    /// The channel asked for. An address with no channel, or any spelling of email, is mail (the kind that
    /// asks first); an unknown channel is nil and sends nothing.
    static func channel(_ a: JSONValue) -> Channel? {
        let raw = (a["channel"]?.stringValue ?? "").lowercased().trimmingCharacters(in: .whitespaces)
        if ["mail", "email", "e-mail", "gmail"].contains(raw) { return .mail }
        if raw.isEmpty { return a["to"]?.stringValue?.contains("@") == true ? .mail : .imessage }
        if ["imessage", "message", "messages", "text"].contains(raw) { return .imessage }
        if raw == "sms" { return .sms }
        if raw == "whatsapp" || raw == "whats app" { return .whatsapp }
        if raw == "slack" { return .slack }
        return a["to"]?.stringValue?.contains("@") == true ? .mail : nil
    }

    /// One line, quotes and line breaks made visible, so the approval can't be dressed up.
    static func shown(_ s: String) -> String {
        s.replacingOccurrences(of: "\r", with: " ").replacingOccurrences(of: "\n", with: " ⏎ ").replacingOccurrences(of: "\"", with: "”")
    }

    public static func make(contacts: ContactBook, run: @escaping Script.Runner = Script.live, driver: AppDriver = MacDriver(),
                            openURL: @escaping NotesMail.Opener = NotesMail.openInBrowser,
                            region: String = Locale.current.region?.identifier ?? "", settle: Duration = .milliseconds(1500)) -> [ToolSpec] {
        let send = ToolSpec(
            declaration: ToolDeclaration(
                name: "send_message",
                description: "Send a message for the owner, straight away. channel: imessage (default) or sms through Messages; whatsapp (to a name from Contacts or a phone number); slack (to a person's or channel's name, through the Slack app); mail through Apple Mail (with subject; shown to the owner to approve first). to: a name from Contacts, a phone number (local numbers are fine) or an email address. Always use this for messages instead of clicking through the apps.",
                parameters: .object([
                    "to": .string("Name, phone number or email address"), "text": .string("The exact message"),
                    "channel": .string("imessage, sms, whatsapp, slack or mail", oneOf: ["imessage", "sms", "whatsapp", "slack", "mail"]), "subject": .string("mail: the subject"),
                ], required: ["to", "text"])),
            timeout: .seconds(60),
            classify: { a in
                guard let channel = channel(a) else { return .act }  // sends nothing; run says why
                // An email is approved with its exact address, so a name is looked up first (and sends nothing).
                guard channel == .mail, a["to"]?.stringValue?.contains("@") == true else { return .act }
                let subject = a["subject"]?.stringValue ?? ""
                return .outward(.sendMail, summary: "Email \(shown(a["to"]?.stringValue ?? "?"))" + (subject.isEmpty ? "" : ", subject \"\(shown(subject))\"")
                                 + ":\n\"\(shown(a["text"]?.stringValue ?? ""))\"\nSend it?")
            },
            run: { a, _ in
                guard let channel = channel(a) else {
                    return .failed("Nothing sent: I can send by imessage, sms, whatsapp, slack or mail. For other apps, use operate.")
                }
                let to = a["to"]?.stringValue?.trimmingCharacters(in: .whitespaces) ?? ""
                let text = a["text"]?.stringValue ?? ""
                guard !to.isEmpty, !text.isEmpty else { return .failed("I need who to send it to and what to say.") }
                if channel == .mail, !to.contains("@") {
                    let hint: String
                    if case .success(let r) = await recipient(to, channel: .mail, contacts: contacts) { hint = " \(r.name)'s is \(r.handle)." } else { hint = "" }
                    return .failed("Nothing sent: an email needs the exact address so the owner can approve it.\(hint) Call send_message again with that address.")
                }
                if channel == .slack { return await slack(to: to, text: text, driver: driver, openURL: openURL, settle: settle) }
                let who: (name: String, handle: String)
                switch await recipient(to, channel: channel, contacts: contacts) {
                case .failure(let e): return .failed(e.errorDescription ?? "I couldn't work out who that is.")
                case .success(let r): who = r
                }
                if channel == .mail {
                    _ = try await run(mailSend, [who.handle, a["subject"]?.stringValue ?? "", text])
                    return .ok("Emailed \(who.name) (\(who.handle)).")
                }
                let handle = who.handle.contains("@") ? who.handle : e164(who.handle, region: region)
                if channel == .whatsapp {
                    return await whatsapp(name: who.name, phone: handle, text: text, driver: driver, openURL: openURL, settle: settle)
                }
                _ = try await run(messagesSend, [handle, text, channel == .sms ? "SMS" : "iMessage"])
                return .ok("Sent to \(who.name) by \(channel == .sms ? "SMS" : "iMessage") (\(handle)).")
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
        let usable = found.filter { switch channel { case .mail: !$0.emails.isEmpty; case .sms, .whatsapp, .slack: !$0.phones.isEmpty; case .imessage: !$0.phones.isEmpty || !$0.emails.isEmpty } }
        let exact = usable.filter { $0.name.compare(to, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
        let pick = exact.count == 1 ? exact : usable
        switch pick.count {
        case 0:
            if !found.isEmpty, channel == .mail { return .failure(HandsError("\(found[0].name) has no email address in Contacts.")) }
            if !found.isEmpty, channel == .sms || channel == .whatsapp { return .failure(HandsError("\(found[0].name) has no phone number in Contacts.")) }
            return .failure(HandsError("I can't find \(to) in Contacts. Give me their number or address."))
        case 1:
            let c = pick[0]
            let handle = channel == .mail ? c.emails[0] : (c.phones.first ?? c.emails[0])
            return .success((c.name, handle))
        default:
            return .failure(HandsError("Nothing sent: \(pick.prefix(5).map(\.name).joined(separator: " or ")) — which one?"))
        }
    }

    /// WhatsApp's own chat link opens the chat with the message typed in; Return sends it.
    static func whatsapp(name: String, phone: String, text: String, driver: AppDriver, openURL: NotesMail.Opener, settle: Duration) async -> ToolResult {
        var c = URLComponents()
        c.scheme = "whatsapp"; c.host = "send"
        c.queryItems = [.init(name: "phone", value: phone.filter(\.isNumber)), .init(name: "text", value: text)]
        c.percentEncodedQuery = c.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let url = c.url, await openURL(url) else { return .failed("I couldn't open WhatsApp. Is it installed?") }
        try? await Task.sleep(for: settle)
        var front = false
        for _ in 0..<6 where !front { front = await driver.bringToFront("WhatsApp"); if !front { try? await Task.sleep(for: .milliseconds(500)) } }
        guard front else { return .failed("WhatsApp opened the chat with \(name) but didn't come to the front, so I didn't press send.") }
        do { try await driver.key("return") } catch { return .failed("The message is typed in WhatsApp but I couldn't press Enter: \(error.localizedDescription)") }
        return .unverified("Sent to \(name) on WhatsApp (\(phone)): I pressed Enter in the chat. Look at the screen to confirm.")
    }

    /// Slack's quick switcher (cmd+K) finds the person or channel; then the message is typed and sent.
    static func slack(to: String, text: String, driver: AppDriver, openURL: NotesMail.Opener, settle: Duration) async -> ToolResult {
        if !(await driver.bringToFront("Slack")) {
            guard await openURL(URL(string: "slack://open")!) else { return .failed("Slack isn't installed, so nothing was sent.") }
            try? await Task.sleep(for: settle * 2)
            guard await driver.bringToFront("Slack") else { return .failed("Slack isn't open (or isn't installed), so nothing was sent.") }
        }
        do {
            try await driver.key("cmd+k"); try await Task.sleep(for: settle / 3)
            try await driver.type(to); try await Task.sleep(for: settle)
            try await driver.key("return"); try await Task.sleep(for: settle)
            guard await driver.bringToFront("Slack") else { return .failed("Slack lost focus, so I didn't type the message.") }
            try await driver.type(text)
            try await driver.key("return")
        } catch { return .failed("Slack didn't take it: \(error.localizedDescription)") }
        return .unverified("Sent to \(to) on Slack: I opened the chat and pressed Enter. Look at the screen to confirm.")
    }
}
