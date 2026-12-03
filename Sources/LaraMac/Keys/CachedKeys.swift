import Foundation
import LaraCore

/// A place keys are kept and can be changed.
public protocol SavedKeys: KeyStore {
    func save(_ key: String, for providerID: String) throws
    func delete(for providerID: String) throws
}

extension KeychainKeyStore: SavedKeys {}

/// Keys read from the Keychain once, then kept in memory (fewer Keychain prompts on test builds).
/// A read that failed is tried again after a while, not kept until quit (BUG-31), and not at once either.
public final class CachedKeys: SavedKeys, @unchecked Sendable {
    private let store: SavedKeys
    private let lock = NSLock()
    private var cache: [String: String] = [:]
    private var failed: [String: Date] = [:]
    private let now: @Sendable () -> Date
    static let retryAfter: TimeInterval = 30
    public init(_ store: SavedKeys, now: @escaping @Sendable () -> Date = { Date() }) { self.store = store; self.now = now }

    public func key(for providerID: String) -> String? {
        let t = now()
        let (hit, last) = lock.withLock { (cache[providerID], failed[providerID]) }
        if let hit { return hit }
        if let last, t.timeIntervalSince(last) < Self.retryAfter { return nil }
        let k = store.key(for: providerID)
        lock.withLock {
            if let k { cache[providerID] = k; failed[providerID] = nil } else { failed[providerID] = t }
        }
        return k
    }
    public func save(_ key: String, for providerID: String) throws {
        try store.save(key, for: providerID)
        lock.withLock { cache[providerID] = key; failed[providerID] = nil }
    }
    public func delete(for providerID: String) throws {
        try store.delete(for: providerID)
        lock.withLock { cache[providerID] = nil; failed[providerID] = nil }
    }
}
