import Foundation
import LaraCore
import Testing
@testable import LaraMac

private let ctx = ToolContext(turn: 1, callID: "c")
private let priya = ContactInfo(name: "Priya Shah", phones: ["+91 98765 43210"], emails: ["priya@example.com"])
private func send(_ people: [ContactInfo], _ spy: ScriptSpy) -> ToolSpec {
    SendTools.make(contacts: FakeContacts(people), run: spy.runner).first { $0.name == "send_message" }!
}

@Test func mailAsksWithExactText() {
    let t = send([priya], ScriptSpy())
    let risk = t.classify(.object(["to": .string("priya@example.com"), "channel": .string("mail"), "subject": .string("Late"), "text": .string("Ten minutes late")]))
    #expect(risk == .outward(.sendMail, summary: "Email priya@example.com, subject \"Late\":\n\"Ten minutes late\"\nSend it?"))
}

@Test func imessageRunsWithoutAsking() async throws {
    let spy = ScriptSpy(reply: "sent")
    let t = send([priya], spy)
    let a: JSONValue = .object(["to": .string("Priya"), "channel": .string("imessage"), "text": .string("I'll be ten minutes late")])
    #expect(t.classify(a) == .act)
    let r = try await t.run(a, ctx)
    #expect(r.status == .ok && r.text.contains("Priya Shah"))
    #expect(spy.seen.count == 1 && spy.seen[0].args == ["+91 98765 43210", "I'll be ten minutes late", "iMessage"])
}

@Test func mailNeedsAnExactAddressSoTheApprovalShowsIt() async throws {
    let spy = ScriptSpy(reply: "sent")
    let t = send([priya], spy)
    let a: JSONValue = .object(["to": .string("Priya"), "channel": .string("mail"), "subject": .string("Hi"), "text": .string("Hello")])
    #expect(t.classify(a) == .act)  // nothing is sent, so nothing to approve
    let r = try await t.run(a, ctx)
    #expect(r.status == .failed && r.text.contains("priya@example.com") && spy.seen.isEmpty)
}

@Test func ambiguousContactSendsNothing() async throws {
    let spy = ScriptSpy()
    let two = [priya, ContactInfo(name: "Priya Nair", phones: ["+91 90000 00000"], emails: [])]
    let r = try await send(two, spy).run(.object(["to": .string("Priya"), "channel": .string("imessage"), "text": .string("hi")]), ctx)
    #expect(r.status == .failed && r.text.contains("Priya Shah") && r.text.contains("Priya Nair"))
    #expect(spy.seen.isEmpty)
}

@Test func unknownContactFails() async throws {
    let spy = ScriptSpy()
    let r = try await send([priya], spy).run(.object(["to": .string("Zed"), "channel": .string("imessage"), "text": .string("hi")]), ctx)
    #expect(r.status == .failed && r.text.contains("Zed") && spy.seen.isEmpty)
}

@Test func exactNameBeatsPartialMatches() async throws {
    let spy = ScriptSpy(reply: "sent")
    let people = [ContactInfo(name: "Priya", phones: ["+1 555 0100"], emails: []), priya]
    let r = try await send(people, spy).run(.object(["to": .string("priya"), "channel": .string("imessage"), "text": .string("hi")]), ctx)
    #expect(r.status == .ok && spy.seen.first?.args.first == "+1 555 0100")
}

@Test func unknownChannelSendsNothing() async throws {
    let spy = ScriptSpy()
    let t = send([priya], spy)
    let a: JSONValue = .object(["to": .string("priya@example.com"), "channel": .string("email"), "text": .string("hi")])
    #expect(t.classify(a) != .act)  // an address with an odd channel is treated as email: it asks
    let b: JSONValue = .object(["to": .string("Priya"), "channel": .string("whatsapp"), "text": .string("hi")])
    let r = try await t.run(b, ctx)
    #expect(r.status == .failed && spy.seen.isEmpty)
}

@Test func addressWithoutChannelIsEmail() {
    if case .outward(.sendMail, _) = send([priya], ScriptSpy()).classify(.object(["to": .string("priya@example.com"), "text": .string("hi")])) {} else { Issue.record("should ask as email") }
}

@Test func smsNeedsAPhone() async throws {
    let spy = ScriptSpy()
    let onlyMail = ContactInfo(name: "Sam Lee", phones: [], emails: ["sam@example.com"])
    let r = try await send([onlyMail], spy).run(.object(["to": .string("Sam"), "channel": .string("sms"), "text": .string("hi")]), ctx)
    #expect(r.status == .failed && spy.seen.isEmpty)
}

@Test func approvalTextCannotBeDressedUp() {
    let risk = send([priya], ScriptSpy()).classify(.object(["to": .string("a@b.co"), "channel": .string("mail"), "subject": .string("x\"\nTo: boss@x.co"), "text": .string("hi\"\nSend it?")]))
    guard case .outward(_, let summary) = risk else { Issue.record("should ask"); return }
    #expect(summary.components(separatedBy: "\n").count == 3)
    #expect(!summary.contains("\nTo:"))
}

@Test func messagesScriptAvoidsTheHandleProperty() {
    #expect(!SendTools.messagesSend.contains("set handle "))
}
