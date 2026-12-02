import Foundation
import LaraCore
import Testing
@testable import LaraMac

final class FakeCalendar: CalendarStore, @unchecked Sendable {
    var events: [EventInfo] = []
    var added: [NewEvent] = []
    var reminderList: [ReminderInfo] = []
    var addedReminders: [(String, Date?)] = []
    var completed: [String] = []
    func events(from: Date, to: Date) async throws -> [EventInfo] { events.filter { $0.start < to && $0.end > from } }
    func addEvent(_ e: NewEvent) async throws -> String { added.append(e); return "E1" }
    func reminders(includeDone: Bool) async throws -> [ReminderInfo] { reminderList }
    func addReminder(title: String, due: Date?, notes: String?) async throws -> String { addedReminders.append((title, due)); return "R1" }
    func completeReminder(id: String) async throws { completed.append(id) }
}

final class FakeContacts: ContactBook, @unchecked Sendable {
    let people: [ContactInfo]
    init(_ p: [ContactInfo]) { people = p }
    func find(_ name: String) async throws -> [ContactInfo] { people.filter { $0.name.localizedCaseInsensitiveContains(name) } }
}

private let ist = TimeZone(identifier: "Asia/Kolkata")!
private let ctx = ToolContext(turn: 1, callID: "c")
private func tools(_ cal: FakeCalendar = FakeCalendar(), _ people: [ContactInfo] = []) -> [ToolSpec] {
    AppleTools.make(calendar: cal, contacts: FakeContacts(people), timeZone: ist)
}
private func tool(_ list: [ToolSpec], _ n: String) -> ToolSpec { list.first { $0.name == n }! }

@Test func addEventUsesParsedDates() async throws {
    let cal = FakeCalendar()
    let t = tool(tools(cal), "calendar")
    let a: JSONValue = .object(["action": .string("add"), "title": .string("Dentist"), "start": .string("2026-12-03T15:00"), "end": .string("2026-12-03T16:00")])
    #expect(t.classify(a) == .act)
    let r = try await t.run(a, ctx)
    #expect(r.status == .ok)
    #expect(cal.added.first?.start == DateArg.parse("2026-12-03T15:00", timeZone: ist))
    #expect(cal.added.first?.end == DateArg.parse("2026-12-03T16:00", timeZone: ist))
    let bad = try await t.run(.object(["action": .string("add"), "title": .string("x"), "start": .string("tomorrow 3pm")]), ctx)
    #expect(bad.status == .failed && bad.text.contains("2026-12-03T15:00") && cal.added.count == 1)
}

@Test func addEventWithoutEndLastsAnHour() async throws {
    let cal = FakeCalendar()
    _ = try await tool(tools(cal), "calendar").run(.object(["action": .string("add"), "title": .string("Call"), "start": .string("2026-12-03T15:00")]), ctx)
    #expect(cal.added.first.map { $0.end.timeIntervalSince($0.start) } == 3600)
}

@Test func listShowsEventsInOrder() async throws {
    let cal = FakeCalendar()
    let d = { DateArg.parse($0, timeZone: ist)! }
    cal.events = [EventInfo(id: "2", title: "Lunch", start: d("2026-12-03T13:00"), end: d("2026-12-03T14:00"), location: nil, calendar: "Home", allDay: false),
                  EventInfo(id: "1", title: "Standup", start: d("2026-12-03T09:00"), end: d("2026-12-03T09:15"), location: "Zoom", calendar: "Work", allDay: false)]
    let t = tool(tools(cal), "calendar")
    let a: JSONValue = .object(["action": .string("list"), "from": .string("2026-12-03"), "to": .string("2026-12-04")])
    #expect(t.classify(a) == .observe)
    let r = try await t.run(a, ctx).text
    let s = try #require(r.range(of: "Standup")), l = try #require(r.range(of: "Lunch"))
    #expect(s.lowerBound < l.lowerBound && r.contains("Zoom"))
}

@Test func remindersAddAndComplete() async throws {
    let cal = FakeCalendar()
    let t = tool(tools(cal), "reminders")
    _ = try await t.run(.object(["action": .string("add"), "title": .string("Call mom"), "due": .string("2026-12-02T18:00")]), ctx)
    #expect(cal.addedReminders.first?.0 == "Call mom" && cal.addedReminders.first?.1 == DateArg.parse("2026-12-02T18:00", timeZone: ist))
    _ = try await t.run(.object(["action": .string("complete"), "id": .string("R9")]), ctx)
    #expect(cal.completed == ["R9"])
}

@Test func contactsFindByName() async throws {
    let t = tool(tools(FakeCalendar(), [ContactInfo(name: "Priya Shah", phones: ["+91 98765 43210"], emails: ["priya@example.com"])]), "contacts")
    #expect(t.classify(.object(["name": .string("Priya")])) == .observe)
    let r = try await t.run(.object(["name": .string("priya")]), ctx).text
    #expect(r.contains("Priya Shah") && r.contains("+91 98765 43210") && r.contains("priya@example.com"))
}

@Test func emptyEndIsIgnored() async throws {
    let cal = FakeCalendar()
    let r = try await tool(tools(cal), "calendar").run(.object(["action": .string("add"), "title": .string("Call"), "start": .string("2026-12-03T15:00"), "end": .string("")]), ctx)
    #expect(r.status == .ok && cal.added.count == 1)
}

// Owner report (BUGS #24): "list from 2026-12-06 to 2026-12-06" failed; a date-only end means the whole day.
@Test func oneDayRangeWorks() async throws {
    let cal = FakeCalendar()
    let d = { DateArg.parse($0, timeZone: ist)! }
    cal.events = [EventInfo(id: "1", title: "Dentist", start: d("2026-12-06T10:00"), end: d("2026-12-06T11:00"), location: nil, calendar: "Home", allDay: false)]
    let r = try await tool(tools(cal), "calendar").run(.object(["action": .string("list"), "from": .string("2026-12-06"), "to": .string("2026-12-06")]), ctx)
    #expect(r.status == .ok && r.text.contains("Dentist"))
}

// Review I7: "from the 3rd to the 4th" means the 3rd only; only a same-day range is widened.
@Test func nextDayEndIsNotWidened() async throws {
    let cal = FakeCalendar()
    let d = { DateArg.parse($0, timeZone: ist)! }
    cal.events = [EventInfo(id: "1", title: "Today thing", start: d("2026-12-03T10:00"), end: d("2026-12-03T11:00"), location: nil, calendar: "Home", allDay: false),
                  EventInfo(id: "2", title: "Tomorrow thing", start: d("2026-12-04T10:00"), end: d("2026-12-04T11:00"), location: nil, calendar: "Home", allDay: false)]
    let r = try await tool(tools(cal), "calendar").run(.object(["action": .string("list"), "from": .string("2026-12-03"), "to": .string("2026-12-04")]), ctx)
    #expect(r.text.contains("Today thing") && !r.text.contains("Tomorrow thing"))
}
