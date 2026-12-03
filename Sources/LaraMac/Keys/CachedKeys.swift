import Foundation
import LaraCore

/// A place keys are kept and can be changed.
public protocol SavedKeys: KeyStore {
    func save(_ key: String, for providerID: String) throws
    func delete(for providerID: String) throws
}

extension KeychainKeyStore: SavedKeys {}

/// Keys read from the Keychain once, then kept in memory (fewer Keychain prompts on test builds).
/// Only a key actually read is kept: a read that failed is tried again next time (BUG-31).
public final class CachedKeys: SavedKeys, @unchecked Sendable {
    private let store: SavedKeys
    private let lock = NSLock()
    private var cache: [String: String] = [:]
    public init(_ store: SavedKeys) { self.store = store }

    public func key(for providerID: String) -> String? {
        if let hit = lock.withLock({ cache[providerID] }) { return hit }
        let k = store.key(for: providerID)
        if let k { lock.withLock { cache[providerID] = k } }
        return k
    }
    public func save(_ key: String, for providerID: String) throws {
        try store.save(key, for: providerID)
        lock.withLock { cache[providerID] = key }
    }
    public func delete(for providerID: String) throws {
        try store.delete(for: providerID)
        lock.withLock { cache[providerID] = nil }
    }
}
