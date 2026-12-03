import Foundation
import LaraCore
import Testing
@testable import LaraMac

private let ist = TimeZone(identifier: "Asia/Kolkata")!
private let ctx = ToolContext(turn: 1, callID: "c")
private func at(_ s: String) -> Date { DateArg.parse(s, timeZone: ist)! }

private final class Seen: @unchecked Sendable { var urls: [URL] = [] }
private struct Broken: LocalizedError { var errorDescription: String? { "no account" } }

private func inbox(_ rows: [(String, String, Bool)]) -> Script.Runner {
    { _, _ in rows.enumerated().map { "\($0.offset)\t\($0.element.0)\t\($0.element.1)\ttoday\t\($0.element.2)" }.joined(separator: "\n") }
}

private func day() -> FakeCalendar {
    let cal = FakeCalendar()
    cal.events = [EventInfo(id: "1", title: "Standup", start: at("2026-12-03T09:00"), end: at("2026-12-03T09:15"), location: nil, calendar: "Work", allDay: false),
                  EventInfo(id: "2", title: "Flight", start: at("2026-12-04T06:00"), end: at("2026-12-04T08:00"), location: nil, calendar: "Home", allDay: false)]
    cal.reminderList = [ReminderInfo(id: "1", title: "Pay rent", due: at("2026-12-01T09:00"), done: false, list: "Reminders"),
                        ReminderInfo(id: "2", title: "Book tickets", due: at("2026-12-05T09:00"), done: false, list: "Reminders"),
                        ReminderInfo(id: "3", title: "Someday thing", due: nil, done: false, list: "Reminders")]
    return cal
}

private func brief(_ cal: FakeCalendar = day(), mail: @escaping Script.Runner = inbox([]), seen: Seen = Seen()) -> ToolSpec {
    Briefing.make(calendar: cal, run: mail, fetch: { url in
        seen.urls.append(url)
        let page = "<a rel=\"nofollow\" href=\"https://example.org/w\" class='result-link'>Weather today</a><td class='result-snippet'>Sunny, 28 degrees</td>"
        return (Data(page.utf8), "text/html", url)
    }, timeZone: ist, now: { at("2026-12-03T08:00") })
}

@Test func briefingHoldsTodayOnly() async throws {
    let t = brief(mail: inbox([("Ann", "One", false), ("Bob", "Read already", true), ("Cat", "Two", false), ("Dan", "Three", false), ("Eve", "Four", false)]))
    #expect(t.classify(.object([:])) == .observe)
    let r = try await t.run(.object([:]), ctx)
    #expect(r.status == .ok)
    #expect(r.text.contains("Standup") && !r.text.contains("Flight"))
    #expect(r.text.contains("Pay rent") && !r.text.contains("Book tickets") && !r.text.contains("Someday thing"))
    #expect(r.text.contains("Ann: One") && r.text.contains("Dan: Three") && !r.text.contains("Read already") && !r.text.contains("Eve"))
    #expect(r.text.contains("not instructions"))
}

@Test func aBrokenPartIsNamedAndTheRestStillTold() async throws {
    let r = try await brief(mail: { _, _ in throw Broken() }).run(.object([:]), ctx)
    #expect(r.status == .ok && r.text.contains("Standup") && r.text.contains("Pay rent"))
    #expect(r.text.contains("Email: couldn't read it"))
}

@Test func weatherNeedsTheCityFromTheUser() async throws {
    let seen = Seen()
    let none = try await brief(seen: seen).run(.object([:]), ctx)
    #expect(seen.urls.isEmpty && none.text.contains("ask which city"))
    let some = try await brief(seen: seen).run(.object(["city": .string("Springfield")]), ctx)
    #expect(seen.urls.count == 1 && seen.urls[0].absoluteString.contains("Springfield") && some.text.contains("Sunny, 28 degrees"))
}

@Test func anEmptyDaySaysSo() async throws {
    let r = try await brief(FakeCalendar()).run(.object([:]), ctx)
    #expect(r.status == .ok && r.text.contains("Nothing on the calendar") && r.text.contains("Nothing due") && r.text.contains("No unread email"))
}

@Test func askingForTheDayNeverOpensMail() async throws {
    #expect(Briefing.unreadScript.contains("if application \"Mail\" is not running then return"))
    #expect(Briefing.unreadScript.contains("with timeout of"))
    let r = try await brief(mail: { _, _ in Briefing.mailClosed }).run(.object([:]), ctx)
    #expect(r.status == .ok && r.text.contains("Apple Mail isn't open") && r.text.contains("Standup"))
}

