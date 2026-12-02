import Foundation
import LaraCore

/// Makes speech audio (WAV) from text.
public protocol Synthesizer: Sendable {
    func prepare() async throws
    func audio(for text: String) async throws -> Data
}

/// Plays a WAV clip and returns when it has finished (or was stopped).
public protocol AudioOut: Sendable {
    func play(_ wav: Data) async throws
    func stop() async
}

/// Speaks sentences in order as they arrive. The next sentence is made while the current one plays,
/// and `stop()` silences Lara at once.
public actor SpeechQueue {
    private let synth: Synthesizer
    private let out: AudioOut
    private var pending: [String] = []
    private var worker: Task<Void, Never>?
    private var generation = 0
    public private(set) var isSpeaking = false

    public init(synth: Synthesizer, out: AudioOut) { self.synth = synth; self.out = out }

    public func say(_ sentence: String) {
        let text = SpeechText.clean(sentence)
        guard !text.isEmpty else { return }
        pending.append(text)
        if worker == nil {
            isSpeaking = true
            let g = generation
            worker = Task { await self.drain(g) }
        }
    }

    /// Waits until everything queued so far has been spoken.
    public func finish() async {
        while let w = worker { await w.value }
    }

    public func stop() async {
        generation += 1
        pending.removeAll()
        worker?.cancel()
        worker = nil
        isSpeaking = false
        await out.stop()
    }

    /// The waiting sentences, joined into one clip of up to ~300 characters: fewer joins sound smoother.
    private func takeChunk() -> String {
        var chunk = pending.removeFirst()
        while let next = pending.first, chunk.count + next.count < 300 { chunk += " " + pending.removeFirst() }
        return chunk
    }

    private func drain(_ g: Int) async {
        var next: Task<Data?, Never>?
        while g == generation, !Task.isCancelled {
            let audio: Data?
            if let n = next {
                audio = await n.value; next = nil
            } else if !pending.isEmpty {
                let s = takeChunk()
                do { audio = try await synth.audio(for: s) } catch { NSLog("[lara] voice failed for %d chars: %@", s.count, "\(error)"); audio = nil }
            } else {
                break
            }
            if g == generation, !pending.isEmpty {
                let s = takeChunk(), synth = self.synth
                next = Task {
                    do { return try await synth.audio(for: s) } catch { NSLog("[lara] voice failed for %d chars: %@", s.count, "\(error)"); return nil }
                }
            }
            if let audio, g == generation, !Task.isCancelled { try? await out.play(audio) }
            if next == nil, pending.isEmpty { break }
        }
        next?.cancel()
        if g == generation { worker = nil; isSpeaking = false }
    }
}
