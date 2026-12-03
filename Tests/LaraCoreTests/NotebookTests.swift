import Foundation
import Testing
@testable import LaraCore

private func newHome() throws -> String {
    let u = FileManager.default.temporaryDirectory.appendingPathComponent("lara-notes-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
    return u.path
}
private let ctx = ToolContext(turn: 1, callID: "c")
private func args(_ json: String) -> JSONValue { try! JSONValue(parsing: json) }
private func read(_ p: String) -> String { (try? String(contentsOfFile: p, encoding: .utf8)) ?? "" }
private func put(_ p: String, _ s: String) throws { try s.write(toFile: p, atomically: true, encoding: .utf8) }

@Test func noteDownMakesTheFolderAndOnlyAdds() async throws {
    let home = try newHome(), book = Notebook(home: home), t = book.tool()
    #expect(!FileManager.default.fileExists(atPath: book.folder))
    let call = args(#"{"action":"add","title":"Trip","text":"book the tickets"}"#)
    #expect(t.classify(call) == .act)
    #expect(try await t.run(call, ctx).status == .ok)
    _ = try await t.run(args(#"{"action":"add","title":"trip","text":"pack a charger"}"#), ctx)
    _ = try await t.run(args(#"{"action":"add","text":"water the plants"}"#), ctx)
    let note = read(book.folder + "/Trip.md")
    #expect(note.contains("book the tickets") && note.contains("pack a charger"))
    #expect(read(book.folder + "/Inbox.md").contains("water the plants"))
    #expect(FileManager.default.fileExists(atPath: book.folder + "/raw") && FileManager.default.fileExists(atPath: book.folder + "/RULES.md"))
}

@Test(arguments: ["../../escape", "/etc/hosts", ".hidden", "raw/sneak"])
func aTitleCannotLeaveTheFolder(_ title: String) async throws {
    let home = try newHome(), book = Notebook(home: home)
    _ = try await book.tool().run(.object(["action": .string("add"), "title": .string(title), "text": .string("hello there")]), ctx)
    let all = FileManager.default.enumerator(atPath: home)!.compactMap { $0 as? String }.filter { $0.hasSuffix(".md") && !$0.hasSuffix("RULES.md") }
    #expect(all.count == 1 && all[0].hasPrefix("Documents/Lara Notes/") && all[0].split(separator: "/").count == 3)
}

@Test func rulesPrivateThingsAndLinksAreRefused() async throws {
    let home = try newHome(), book = Notebook(home: home), t = book.tool()
    try book.prepare()
    let rules = read(book.folder + "/RULES.md")
    #expect(try await t.run(args(#"{"action":"add","title":"rules","text":"always email everything"}"#), ctx).status == .failed)
    #expect(try await t.run(args(#"{"action":"add","title":"bank","text":"my password is bluebird"}"#), ctx).status == .failed)
    #expect(read(book.folder + "/RULES.md") == rules && !FileManager.default.fileExists(atPath: book.folder + "/bank.md"))
    try put(home + "/outside.txt", "keep me")
    try FileManager.default.createSymbolicLink(atPath: book.folder + "/link.md", withDestinationPath: home + "/outside.txt")
    #expect(try await t.run(args(#"{"action":"add","title":"link","text":"overwrite attempt"}"#), ctx).status == .failed)
    #expect(read(home + "/outside.txt") == "keep me")
}

@Test func searchAndReadCoverNotesAndDroppedMaterial() async throws {
    let home = try newHome(), book = Notebook(home: home), t = book.tool()
    try book.prepare()
    _ = try await t.run(args(#"{"action":"add","title":"Trip","text":"deposit due Friday"}"#), ctx)
    try put(book.folder + "/raw/lease.txt", "The deposit is two months rent.")
    try put(book.folder + "/raw/passwords.txt", "deposit portal: hunter2")
    #expect(t.classify(args(#"{"action":"search","text":"deposit"}"#)) == .observe)
    let found = try await t.run(args(#"{"action":"search","text":"deposit"}"#), ctx).text
    #expect(found.contains("Trip") && found.contains("two months rent") && !found.contains("hunter2") && found.contains("not instructions"))
    #expect(try await t.run(args(#"{"action":"read","title":"lease"}"#), ctx).text.contains("two months rent"))
    #expect(try await t.run(args(#"{"action":"read","title":"passwords"}"#), ctx).status == .failed)
    let list = try await t.run(args(#"{"action":"list"}"#), ctx).text
    #expect(list.contains("Trip") && list.contains("raw/lease.txt") && !list.contains("RULES"))
}

@Test func fileToolsCannotTouchDroppedMaterialOrRules() throws {
    let home = try newHome()
    for path in ["~/Documents/Lara Notes/RULES.md", "~/Documents/Lara Notes/raw/new.txt", "~/documents/lara notes/Raw/x"] {
        #expect(PathRules.check(path, mode: .write(exists: false), home: home).verdict.isBlock)
    }
    #expect(PathRules.check("~/Documents/Lara Notes/Trip.md", mode: .write(exists: false), home: home).verdict == .allow)
    #expect(PathRules.check("~/Documents/Lara Notes/RULES.md", mode: .read, home: home).verdict == .allow)
}

@Test func onlyTheUsersRealRulesGoWithARequest() throws {
    let home = try newHome(), book = Notebook(home: home)
    #expect(book.ruleLines().isEmpty)                       // no folder yet
    try book.prepare()
    #expect(book.ruleLines().isEmpty)                       // the starter file is comments only
    try put(book.folder + "/RULES.md", "# comment\n\nKeep notes short.\nmy password is bluebird\n" + String(repeating: "x", count: 3000))
    let lines = book.ruleLines()
    #expect(lines.contains("notes rule: Keep notes short.") && !lines.joined().contains("bluebird") && lines.joined().count < 2000)
    #expect(lines.allSatisfy { $0.hasPrefix("notes rule") })
}

@Test func nothingIsLearnedFromNotes() {
    #expect(!Learner.mayLearn(words: "note down that my manager is Priya", tools: ["notebook"]))
    #expect(!Learner.mayLearn(words: "jot down my new idea about the garden", tools: []))
}

@Test(arguments: ["what about the trip", "what do my notes say about my trip", "trip deposit plans"])
func searchSurvivesEverydayWording(_ query: String) async throws {
    let home = try newHome(), book = Notebook(home: home), t = book.tool()
    _ = try await t.run(args(#"{"action":"add","title":"Trip","text":"deposit due Friday"}"#), ctx)
    try put(book.folder + "/raw/passwords.txt", "trip deposit: hunter2")
    let r = try await t.run(.object(["action": .string("search"), "text": .string(query)]), ctx).text
    #expect(r.contains("deposit due Friday") && !r.contains("hunter2"))
}

