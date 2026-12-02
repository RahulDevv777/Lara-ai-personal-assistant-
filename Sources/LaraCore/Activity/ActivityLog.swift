import Foundation

public struct ActivityEvent: Sendable, Equatable {
    public enum Kind: String, Sendable { case heard, reply, toolStart, toolEnd, notice, error }

    public var id: Int64?
    public var at: Date
    public var turn: Int
    public var kind: Kind
    public var data: JSONValue

    public init(id: Int64? = nil, at: Date, turn: Int, kind: Kind, data: JSONValue) {
        self.id = id; self.at = at; self.turn = turn; self.kind = kind; self.data = data
    }
}

/// What Lara heard, said and did, in a local SQLite file. The app's Activity window reads it, and it is
/// the documented read-only feed for any dashboard (schema: events(id, at, turn, kind, data)).
public actor ActivityLog {
    private let db: SQLiteDB

    public init(url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        db = try SQLiteDB(path: url.path)
        try db.exec("PRAGMA journal_mode=WAL; PRAGMA user_version=1; CREATE TABLE IF NOT EXISTS events(id INTEGER PRIMARY KEY, at REAL NOT NULL, turn INTEGER NOT NULL, kind TEXT NOT NULL, data TEXT NOT NULL);")
    }

    public func record(_ e: ActivityEvent) throws {
        try db.run("INSERT INTO events(at, turn, kind, data) VALUES (?, ?, ?, ?)",
                   [.double(e.at.timeIntervalSince1970), .int(Int64(e.turn)), .text(e.kind.rawValue), .text(Redactor.args(e.data).encoded())])
    }

    /// Newest first.
    public func recent(limit: Int) throws -> [ActivityEvent] {
        try db.run("SELECT id, at, turn, kind, data FROM events ORDER BY id DESC LIMIT ?", [.int(Int64(limit))]).compactMap { r in
            guard r.count == 5, let kind = ActivityEvent.Kind(rawValue: r[3]) else { return nil }
            return ActivityEvent(id: Int64(r[0]), at: Date(timeIntervalSince1970: Double(r[1]) ?? 0), turn: Int(r[2]) ?? 0,
                                 kind: kind, data: (try? JSONValue(parsing: r[4])) ?? .null)
        }
    }
}
