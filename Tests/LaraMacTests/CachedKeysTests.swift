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

// BUG-31: one failed read said "key missing" until she was quit and reopened.
@Test func aFailedReadIsTriedAgain() {
    let store = FlakyStore([nil, "test-key"])
    let keys = CachedKeys(store)
    #expect(keys.key(for: "nvidia") == nil)
    #expect(keys.key(for: "nvidia") == "test-key")
    #expect(keys.key(for: "nvidia") == "test-key" && store.reads == 2)
}

@Test func savingAndRemovingStillTakeEffectAtOnce() throws {
    let store = FlakyStore([])
    let keys = CachedKeys(store)
    try keys.save("new-key", for: "nvidia")
    #expect(keys.key(for: "nvidia") == "new-key" && store.reads == 0)
    try keys.delete(for: "nvidia")
    #expect(keys.key(for: "nvidia") == nil && store.reads == 1)
}
