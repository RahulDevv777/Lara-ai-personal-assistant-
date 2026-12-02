import Foundation
import Testing
@testable import LaraCore

@Test func recordsNewestFirstAndRedacts() async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("act-\(UUID()).sqlite")
    defer { try? FileManager.default.removeItem(at: url) }
    let log = try ActivityLog(url: url)
    try await log.record(.init(at: Date(timeIntervalSince1970: 1), turn: 1, kind: .toolStart,
                               data: .object(["tool": .string("operate"), "text": .string("my secret reply")])))
    try await log.record(.init(at: Date(timeIntervalSince1970: 2), turn: 1, kind: .notice,
                               data: .object(["note": .string("key AIzaSyA1234567890abcdefghijk used")])))
    let r = try await log.recent(limit: 10)
    #expect(r.map(\.kind) == [.notice, .toolStart])
    #expect(r[1].data["text"] == .string("[15 chars]"))
    #expect(r[1].data["tool"] == .string("operate"))
    #expect(r[0].data["note"] == .string("key [redacted] used"))
}

@Test func reopensExistingLog() async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("act-\(UUID()).sqlite")
    defer { try? FileManager.default.removeItem(at: url) }
    try await ActivityLog(url: url).record(.init(at: Date(), turn: 3, kind: .heard, data: .object([:])))
    #expect(try await ActivityLog(url: url).recent(limit: 5).first?.turn == 3)
}
