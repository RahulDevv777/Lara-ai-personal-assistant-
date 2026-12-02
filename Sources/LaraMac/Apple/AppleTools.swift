import Foundation
import LaraCore

/// `calendar`, `reminders` and `contacts`. Dates are parsed in code (`DateArg`); existing events are
/// never edited or deleted.
public enum AppleTools {
    public static func make(calendar: CalendarStore, contacts: ContactBook, timeZone: TimeZone = .current) -> [ToolSpec] {
        @Sendable func date(_ v: JSONValue?) -> Date? { v?.stringValue.flatMap { DateArg.parse($0, timeZone: timeZone) } }
        @Sendable func show(_ d: Date, allDay: Bool = false) -> String { DateArg.show(d, timeZone: timeZone, allDay: allDay) }

        let cal = ToolSpec(
            declaration: ToolDeclaration(
                name: "calendar",
                description: "The owner's calendar. list: events between from and to. add: a new event (end defaults to an hour after start). Dates as 2026-12-03T15:00; work out 'tomorrow' etc. from the current time in <state>.",
                parameters: .object([
                    "action": .string("list or add", oneOf: ["list", "add"]),
                    "from": .string("list: start, e.g. 2026-12-03"), "to": .string("list: end, e.g. 2026-12-04"),
                    "title": .string("add: what it is"), "start": .string("add: e.g. 2026-12-03T15:00"), "end": .string("add: optional end"),
                    "all_day": .boolean("add: a whole-day event"), "location": .string("add: optional place"), "notes": .string("add: optional notes"),
                ], required: ["action"])),
            classify: { a in a["action"]?.stringValue == "add" ? .act : .observe },
            run: { a, _ in
                switch a["action"]?.stringValue {
                case "add":
                    guard let title = a["title"]?.stringValue, !title.isEmpty else { return .failed("What's the event called?") }
                    guard let start = date(a["start"]) else { return .failed("I need the start. \(DateArg.hint)") }
                    let allDay = a["all_day"]?.boolValue == true
                    var end = start.addingTimeInterval(allDay ? 86_400 : 3_600)
                    if let e = a["end"], !(e.stringValue ?? "").isEmpty { guard let d = date(e), d > start else { return .failed("The end must be after the start. \(DateArg.hint)") }; end = d }
                    _ = try await calendar.addEvent(NewEvent(title: title, start: start, end: end, location: a["location"]?.stringValue,
                                                            notes: a["notes"]?.stringValue, allDay: allDay))
                    return .ok("Added \"\(title)\": " + (allDay ? show(start, allDay: true) + ", all day." : "\(show(start)) until \(show(end))."))
                default:
                    // A date-only end means the whole of that day ("from 6 Dec to 6 Dec" is all of 6 Dec).
                    // A date-only end on (or before) the start day means the whole of the start day (review I7).
                    let toRaw = a["to"]?.stringValue ?? ""
                    let from0 = date(a["from"] ?? .string(""))
                    var cal = Calendar(identifier: .gregorian); cal.timeZone = timeZone
                    let toDate = date(.string(toRaw)).map { t -> Date in
                        guard !(toRaw.contains("T") || toRaw.contains(" ")), let f = from0, t <= f else { return t }
                        return cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: f)) ?? t
                    }
                    guard let from = from0, let to = toDate, to > from else {
                        return .failed("Give from and to. \(DateArg.hint)")
                    }
                    let list = try await calendar.events(from: from, to: to).sorted { $0.start < $1.start }
                    if list.isEmpty { return .ok("Nothing on the calendar then.") }
                    return .ok(list.prefix(50).map { e in
                        "\(e.allDay ? show(e.start, allDay: true) + " (all day)" : show(e.start) + "–" + DateArg.show(e.end, timeZone: timeZone).suffix(5)): \(e.title)"
                            + (e.location.map { " @ \($0)" } ?? "") + " [\(e.calendar)]"
                    }.joined(separator: "\n"))
                }
            })

        let rem = ToolSpec(
            declaration: ToolDeclaration(
                name: "reminders",
                description: "The owner's Reminders. list: open reminders (with ids). add: a new reminder, optional due time (alerts then). complete: mark one done by id.",
                parameters: .object([
                    "action": .string("list, add or complete", oneOf: ["list", "add", "complete"]),
                    "title": .string("add: what to remember"), "due": .string("add: optional, e.g. 2026-12-02T18:00"),
                    "notes": .string("add: optional"), "id": .string("complete: the reminder's id from list"),
                ], required: ["action"])),
            classify: { a in a["action"]?.stringValue == "list" ? .observe : .act },
            run: { a, _ in
                switch a["action"]?.stringValue {
                case "add":
                    guard let title = a["title"]?.stringValue, !title.isEmpty else { return .failed("What should the reminder say?") }
                    var due: Date?
                    if let d = a["due"], !(d.stringValue ?? "").isEmpty { guard let p = date(d) else { return .failed(DateArg.hint) }; due = p }
                    _ = try await calendar.addReminder(title: title, due: due, notes: a["notes"]?.stringValue)
                    return .ok("Reminder added: \"\(title)\"" + (due.map { ", \(show($0))." } ?? "."))
                case "complete":
                    guard let id = a["id"]?.stringValue, !id.isEmpty else { return .failed("Which reminder? List them first for the id.") }
                    try await calendar.completeReminder(id: id)
                    return .ok("Marked done.")
                default:
                    let list = try await calendar.reminders(includeDone: false)
                    if list.isEmpty { return .ok("No open reminders.") }
                    return .ok(list.prefix(60).map { r in "- \(r.title)" + (r.due.map { " (due \(show($0)))" } ?? "") + " [\(r.list)] id:\(r.id)" }.joined(separator: "\n"))
                }
            })

        let people = ToolSpec(
            declaration: ToolDeclaration(
                name: "contacts",
                description: "Look someone up in the owner's Contacts by name: phone numbers and email addresses.",
                parameters: .object(["name": .string("Their name or part of it")], required: ["name"])),
            classify: { _ in .observe },
            run: { a, _ in
                let name = a["name"]?.stringValue ?? ""
                let found = try await contacts.find(name)
                if found.isEmpty { return .ok("No one called \(name) in Contacts.") }
                return .ok(found.prefix(10).map { c in
                    ([c.name] + c.phones.map { "phone \($0)" } + c.emails.map { "email \($0)" }).joined(separator: ", ")
                }.joined(separator: "\n"))
            })

        return [cal, rem, people]
    }
}
