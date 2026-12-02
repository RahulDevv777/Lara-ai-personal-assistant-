import Foundation
@testable import LaraMac

/// Returns the text itself as the "audio".
struct FakeSynth: Synthesizer {
    func prepare() async throws {}
    func audio(for text: String) async throws -> Data { Data(text.utf8) }
}

/// Records what was played; each clip takes `clip` to play.
final class FakeOut: AudioOut, @unchecked Sendable {
    private let lock = NSLock()
    private var log: [String] = []
    let clip: Duration
    init(clip: Duration = .milliseconds(50)) { self.clip = clip }

    var played: [String] { lock.withLock { log } }

    func play(_ wav: Data) async throws {
        lock.withLock { log.append(String(decoding: wav, as: UTF8.self)) }
        try await Task.sleep(for: clip)
    }

    func stop() async {}
}
