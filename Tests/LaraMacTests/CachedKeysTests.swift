import Foundation
import Testing
@testable import LaraMac

private final class FlakyStore: SavedKeys, @unchecked Sendable {
    var answers: [String?]
    var reads = 0
    init(_ answers: [String?]) { self.answers = answers }
    func key(for providerID: String) -> String? { reads += 1; return answers.isEmpty ? nil : answers.removeFirst() }
    func save(_ key: String, for providerID: String) throws {}
    func delete(for providerID: String) throws {}
}

private final class Clock: @unchecked Sendable { var at = Date(timeIntervalSince1970: 1000) }

// BUG-31: one failed read said "key missing" until she was quit and reopened.
@Test func aFailedReadIsTriedAgainAfterAWhileNotAtOnce() {
    let store = FlakyStore([nil, "test-key"]), clock = Clock()
    let keys = CachedKeys(store, now: { clock.at })
    #expect(keys.key(for: "nvidia") == nil)
    // At once again would mean a Keychain question on every redraw, if macOS were asking one.
    clock.at += 29
    #expect(keys.key(for: "nvidia") == nil && store.reads == 1)
    clock.at += 2
    #expect(keys.key(for: "nvidia") == "test-key")
    clock.at += 3600
    #expect(keys.key(for: "nvidia") == "test-key" && store.reads == 2)
}

@Test func savingAndRemovingStillTakeEffectAtOnce() throws {
    let store = FlakyStore([])
    let keys = CachedKeys(store)
    #expect(keys.key(for: "nvidia") == nil)
    try keys.save("new-key", for: "nvidia")
    #expect(keys.key(for: "nvidia") == "new-key" && store.reads == 1)
    try keys.delete(for: "nvidia")
    #expect(keys.key(for: "nvidia") == nil && store.reads == 2)
}
