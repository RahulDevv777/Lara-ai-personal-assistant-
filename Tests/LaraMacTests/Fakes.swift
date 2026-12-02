import Foundation
import LaraCore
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
    private var busy = false
    let clip: Duration
    init(clip: Duration = .milliseconds(50)) { self.clip = clip }

    var played: [String] { lock.withLock { log } }
    var isPlaying: Bool { lock.withLock { busy } }

    func play(_ wav: Data) async throws {
        lock.withLock { log.append(String(decoding: wav, as: UTF8.self)); busy = true }
        defer { lock.withLock { busy = false } }
        try await Task.sleep(for: clip)
    }

    func stop() async { lock.withLock { busy = false } }
}

/// Each start plays one scripted utterance (speech then quiet) if any are left, else quiet.
/// Records whether it was ever started while audio was playing.
/// A mic like the real one: once started it streams until stopped. It "says" its utterances one at a
/// time, each only when `canSpeak` is true (the owner waits for Lara to listen), with silence between.
final class FakeMic: MicSource, @unchecked Sendable {
    private let lock = NSLock()
    private var utterances: Int
    private var task: Task<Void, Never>?
    private(set) var starts = 0
    private(set) var stops = 0
    private(set) var startedWhilePlaying = false
    var playing: () -> Bool = { false }
    /// Silent chunks (0.1 s of audio each) before each utterance.
    var leadingQuiet = 0
    var canSpeak: @MainActor () -> Bool = { true }
    /// The first start goes dead (no more audio, like a headset switching) after this many chunks.
    var dieAfter: Int?

    init(utterances: Int) { self.utterances = utterances }

    private func takeUtterance() -> Bool { lock.withLock { if utterances > 0 { utterances -= 1; return true }; return false } }

    func start(_ onChunk: @escaping @Sendable ([Float]) -> Void) throws {
        lock.withLock { starts += 1; if playing() { startedWhilePlaying = true } }
        let loud: [Float] = (0..<1600).map { Float(sin(Double($0) * 0.2) * 0.1) }
        let quiet = [Float](repeating: 0, count: 1600)
        let firstStart = lock.withLock { starts == 1 }
        task = Task { [weak self] in
            var sent = 0
            while !Task.isCancelled, let self {
                if firstStart, let d = self.dieAfter, sent >= d { try? await Task.sleep(for: .milliseconds(20)); continue }
                sent += 1
                let ready = await self.canSpeak()
                if ready, self.takeUtterance() {
                    for c in Array(repeating: quiet, count: self.leadingQuiet) + Array(repeating: loud, count: 3) + Array(repeating: quiet, count: 4) {
                        if Task.isCancelled { return }
                        onChunk(c)
                        try? await Task.sleep(for: .milliseconds(1))
                    }
                } else {
                    onChunk(quiet)
                }
                try? await Task.sleep(for: .milliseconds(2))
            }
        }
    }

    func stop() { lock.withLock { stops += 1 }; task?.cancel(); task = nil }
}

struct FailingTranscriber: Transcriber {
    func prepare() async throws {}
    func transcribe(_ samples: [Float]) async throws -> String { try await Task.sleep(for: .milliseconds(50)); throw MicError(errorDescription: "model not ready") }
}

actor FakeTranscriber: Transcriber {
    private var script: [String]
    private(set) var calls = 0
    init(_ script: [String]) { self.script = script }
    func prepare() async throws {}
    func transcribe(_ samples: [Float]) async throws -> String {
        calls += 1
        return script.isEmpty ? "" : script.removeFirst()
    }
}

/// Plays scripted events, waits `delay` (cancellable), then returns `outcome`.
final class FakeBrain: Brain, @unchecked Sendable {
    private let lock = NSLock()
    let events: [TurnEvent]
    let outcome: TurnOutcome
    let delay: Duration
    var gap: Duration = .zero
    private var inputs: [String] = []
    private(set) var cancelled = false

    init(events: [TurnEvent], outcome: TurnOutcome? = nil, delay: Duration = .zero) {
        self.events = events
        self.delay = delay
        let text = events.compactMap { if case .text(let t) = $0 { return t }; return nil }.joined()
        self.outcome = outcome ?? TurnOutcome(messages: [], finalText: text, status: .completed)
    }

    var asked: [String] { lock.withLock { inputs } }

    func reply(to text: String, image: ImageData?, onEvent: @escaping @Sendable (TurnEvent) -> Void) async -> TurnOutcome {
        lock.withLock { inputs.append(text) }
        if delay > .zero {
            do { try await Task.sleep(for: delay) } catch {
                lock.withLock { cancelled = true }
                return TurnOutcome(messages: [], finalText: "Stopped.", status: .stopped("Stopped."))
            }
        }
        for e in events {
            onEvent(e)
            if gap > .zero { try? await Task.sleep(for: gap) }
        }
        return outcome
    }
}

/// A fake Accessibility node for hands tests.
final class FakeNode: UINode, @unchecked Sendable {
    let role: String
    var subrole: String?
    var title: String?
    var label: String?
    var value: String?
    var placeholder: String?
    var enabled = true
    var frame: CGRect? = CGRect(x: 0, y: 0, width: 80, height: 20)
    var children: [UINode] = []
    var pressed = 0, focused = 0
    var acceptsValue = true
    var onPress: (() -> Void)?

    init(_ role: String, title: String? = nil, value: String? = nil, children: [UINode] = []) {
        self.role = role; self.title = title; self.value = value; self.children = children
    }
    func press() throws { pressed += 1; onPress?() }
    func setValue(_ s: String) throws { if acceptsValue { value = s } }
    func focus() throws { focused += 1 }
}

/// A fake app: serves window trees in order (the last one repeats) and records input.
final class FakeDriver: AppDriver, @unchecked Sendable {
    var trees: [FakeNode]
    var front = true
    var visionPoint: CGPoint?
    var visionText = "Subscribe"
    private(set) var keys: [String] = [], typed: [String] = [], clicks: [CGPoint] = []
    private var served = 0
    init(_ trees: [FakeNode]) { self.trees = trees }
    func window(_ target: String) async throws -> (app: String, root: UINode) {
        let t = trees[min(served, trees.count - 1)]; served += 1
        return ("Mail", t)
    }
    func bringToFront(_ app: String) async -> Bool { front }
    func key(_ combo: String) async throws { keys.append(combo) }
    func type(_ text: String) async throws { typed.append(text) }
    func scroll(_ direction: String, amount: Int, in frame: CGRect?) async throws {}
    func click(at point: CGPoint) async throws { clicks.append(point) }
    func findTextOnScreen(_ words: String, app: String) async throws -> (point: CGPoint, text: String)? { visionPoint.map { ($0, visionText) } }
}

final class Box<T>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: T
    init(_ v: T) { value = v }
    func get() -> T { lock.withLock { value } }
    func update(_ f: (inout T) -> Void) { lock.withLock { f(&value) } }
}
