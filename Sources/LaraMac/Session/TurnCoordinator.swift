import Foundation
import LaraCore

public enum LaraState: Equatable, Sendable {
    /// idle: on screen, resting, waiting for "Hey Lara" (or a click) to listen again.
    case hidden, idle, listening, thinking, speaking
    case error(String)
}

/// Lara's thinking, as the coordinator sees it: one owner message in, events while it works, an outcome.
public protocol Brain: Sendable {
    func reply(to text: String, image: ImageData?, onEvent: @escaping @Sendable (TurnEvent) -> Void) async -> TurnOutcome
}

/// Ties ears, brain and voice together: listen, think, speak, listen again, and stop the moment the
/// owner says so. One mic runs from Right Shift to Right Shift (BUGS #21–22): while Lara thinks or
/// speaks she ignores what it hears, so she never hears herself and the mic never blinks off and on.
@MainActor
public final class TurnCoordinator: ObservableObject {
    @Published public private(set) var state: LaraState = .hidden
    @Published public private(set) var heard = ""
    @Published public private(set) var reply = ""
    @Published public private(set) var chips: [String] = []
    /// Mic loudness 0…1 while listening, for the orb.
    @Published public private(set) var level: Float = 0

    private let mic: MicSource
    private let transcriber: Transcriber
    private let speech: SpeechQueue
    private let brain: Brain
    private let makeDetector: () -> SilenceDetector

    private var session = 0
    private var micOn = false
    private var micTask: Task<Void, Never>?
    private var current: Task<Void, Never>?

    /// What the running mic is used for right now.
    private enum Ear { case deaf, command, answer }
    private var ear: Ear = .deaf
    private var detector: SilenceDetector
    private var samples: [Float] = []
    private var answerWaiter: CheckedContinuation<[Float]?, Never>?
    /// Off since the last Right Shift (or never turned on): nothing may speak or listen.
    private var off = false
    /// Lara spoke since she last listened: the first moments of sound are her own voice's tail.
    private var spokeSinceHearing = false
    private var skipSamples = 0
    private static let echoSamples = 6_400  // 0.4 s at 16 kHz
    /// When the mic last delivered audio, stamped on the audio thread itself, so a busy app never looks
    /// like a dead mic (BUGS #29).
    private let lastAudio = AudioStamp()
    private var watchdog: Task<Void, Never>?
    private let micWatchdog: Duration
    private let answerDeadline: Duration
    /// Whether Lara is taking in sound right now (tests use it to know when to "speak").
    var isHearing: Bool { micOn && ear != .deaf }
    /// The same, readable from any thread (a test mic checks it without waiting for the main thread).
    nonisolated let hearingNow = HearingFlag()

    /// Whole transcripts that are noise, not a request (fillers, and what Whisper "hears" in silence).
    private static let fillers: Set<String> = ["", "uh", "um", "hmm", "mm", "ah", "blank_audio", "silence", "you", "bye",
                                               "thank you", "thanks", "thanks for watching", "thank you for watching", "music"]
    /// Bumped whenever Lara is stopped: anything from the stopped turn may no longer speak.
    private var turnID = 0

    public init(mic: MicSource, transcriber: Transcriber, speech: SpeechQueue, brain: Brain,
                idleTimeout: TimeInterval = 8, detector: (() -> SilenceDetector)? = nil,
                micWatchdog: Duration = .seconds(3), answerDeadline: Duration = .seconds(12)) {
        self.mic = mic; self.transcriber = transcriber; self.speech = speech; self.brain = brain
        self.micWatchdog = micWatchdog; self.answerDeadline = answerDeadline
        let make = detector ?? { SilenceDetector(endSilence: 1.6, maxNoSpeech: idleTimeout) }
        self.makeDetector = make
        self.detector = make()
    }

    // MARK: controls

    public func summon() {
        guard state == .hidden || state == .idle || isError else { return }
        off = false
        session += 1
        heard = ""; reply = ""; chips = []
        startListening()
    }

    public func dismiss() {
        off = true
        session += 1; turnID += 1
        current?.cancel(); current = nil
        stopMic()
        let speech = self.speech
        Task { await speech.stop() }
        state = .hidden
        level = 0
    }

    /// Stays on screen but stops listening until "Hey Lara" or a click.
    public func rest() {
        stopMic()
        state = .idle
    }

    public func toggle() {
        if state == .hidden { summon() } else { dismiss() }
    }

    /// Stops whatever Lara is saying or doing, keeps the bubble, and listens again.
    public func stopTalking() async {
        turnID += 1
        current?.cancel(); current = nil
        await speech.stop()
        guard state != .hidden else { return }
        startListening()
    }

    /// A message typed in the overlay, handled like a spoken one.
    public func submitTyped(_ text: String) async {
        if state == .hidden { session += 1 }
        current?.cancel(); current = nil
        await speech.stop()
        handle(text: text)
    }

    /// The owner said something new while Lara was busy: drop the old job and do this instead.
    public func takeOver(_ text: String) {
        guard state != .hidden else { return }
        turnID += 1
        current?.cancel(); current = nil
        let speech = self.speech
        Task { await speech.stop() }
        handle(text: text)
    }

    private var isError: Bool { if case .error = state { return true }; return false }

    /// Asks a yes/no question out loud and listens once for the answer: yes, no, something else (a new
    /// command, kept), or nothing (silence, or the mic was needed elsewhere).
    public func ask(_ question: String) async -> Heard {
        // Right Shift off means off: no question is spoken and no mic opened (review I3).
        guard !off, !Task.isCancelled else { return .nothing }
        setEar(.deaf)
        await speech.say(question)
        spokeSinceHearing = true
        await speech.finish()
        if Task.isCancelled || off { return .nothing }
        let wasOn = micOn
        guard openMic() else { return .nothing }
        let heardSamples: [Float]? = await withTaskCancellationHandler {
            await withCheckedContinuation { c in
                endAnswer(nil)  // never two waiters (review M1)
                answerWaiter = c
                setEar(.answer)
                // A question can't hang: no answer in time counts as nothing heard (review C1).
                let deadline = answerDeadline
                Task { @MainActor [weak self] in
                    try? await Task.sleep(for: deadline)
                    self?.endAnswer(nil)
                }
            }
        } onCancel: {
            Task { @MainActor in self.endAnswer(nil) }
        }
        // Back to how it was: a mic opened only for this question is closed again.
        if !wasOn, state == .hidden || state == .idle { stopMic() } else if ear == .answer { setEar(.deaf) }
        if Task.isCancelled { return .nothing }
        guard let heardSamples, let text = try? await transcriber.transcribe(heardSamples) else { return .nothing }
        switch ControlWord.detect(text, awaitingAnswer: true) {
        case .yes?: return .yes
        case .no?, .stop?: return .no
        case nil:
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            let bare = trimmed.lowercased().filter { $0.isLetter || $0 == " " }.split(separator: " ").joined(separator: " ")
            return bare.isEmpty || Self.fillers.contains(bare) ? .nothing : .other(trimmed)
        }
    }

    // MARK: listening

    /// Listens for the owner's next request on the running mic (opening it once if needed).
    private func startListening() {
        guard openMic() else { return }
        state = .listening
        setEar(.command)
    }

    /// Starts the mic if it isn't running. One stream feeds `hear` until `stopMic`.
    @discardableResult
    private func openMic() -> Bool {
        if micOn { return true }
        let (stream, cont) = AsyncStream.makeStream(of: [Float].self)
        let stamp = lastAudio
        stamp.touch()
        do { try mic.start { stamp.touch(); cont.yield($0) } } catch {
            cont.finish()
            state = .error(error.localizedDescription)
            return false
        }
        micOn = true
        micTask = Task { [weak self] in
            for await chunk in stream {
                guard let self, self.micOn else { return }
                self.hear(chunk)
            }
        }
        startWatchdog()
        return true
    }

    /// A running mic always delivers audio, silence included. If it stops (a headset switching, the Mac
    /// waking), restart it rather than sit "listening" to nothing (review C1, BUGS #25).
    private func startWatchdog() {
        watchdog?.cancel()
        let limit = micWatchdog
        watchdog = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: limit / 3)
                guard let self, self.micOn, !Task.isCancelled else { return }
                if self.lastAudio.age > Double(limit.components.seconds) + Double(limit.components.attoseconds) / 1e18 {
                    NSLog("[lara] mic went quiet; restarting it")
                    self.mic.stop(); self.micOn = false
                    self.micTask?.cancel(); self.micTask = nil
                    guard self.openMic() else {
                        if self.ear == .answer { self.endAnswer(nil) }
                        return
                    }
                    return  // openMic started a fresh watchdog
                }
            }
        }
    }

    private func setEar(_ e: Ear) {
        if ear == .answer, e != .answer { endAnswer(nil) }
        ear = e
        hearingNow.set(micOn && e != .deaf)
        detector = makeDetector()
        samples = []
        if e == .deaf { level = 0 } else if spokeSinceHearing {
            // The first moments after she speaks are her own voice's tail (review I1).
            skipSamples = Self.echoSamples
            spokeSinceHearing = false
        }
    }

    private func endAnswer(_ got: [Float]?) {
        guard let w = answerWaiter else { return }
        answerWaiter = nil
        if ear == .answer { ear = .deaf }
        w.resume(returning: got)
    }

    private func hear(_ chunk: [Float]) {
        guard ear != .deaf else { return }
        if skipSamples > 0 { skipSamples -= chunk.count; return }
        level = SilenceDetector.rms(chunk)
        samples += chunk
        switch detector.feed(chunk) {
        case .utteranceEnded?:
            let got = samples
            if ear == .answer { endAnswer(got); return }
            setEar(.deaf)
            transcribe(got, session: session)
        case .gaveUp?:
            if ear == .answer { endAnswer(nil); return }
            // Nothing said for a while: keep the same mic running and start counting again (BUGS #21),
            // keeping the last half second so a word starting right now isn't clipped (review M2).
            detector = makeDetector()
            samples = Array(samples.suffix(8_000))
        default: break
        }
    }

    private func stopMic() {
        setEar(.deaf)
        if micOn { mic.stop(); micOn = false }
        hearingNow.set(false)
        micTask?.cancel(); micTask = nil
        watchdog?.cancel(); watchdog = nil
        level = 0
    }

    private func transcribe(_ samples: [Float], session s: Int) {
        state = .thinking
        let transcriber = self.transcriber
        current = Task { [weak self] in
            do {
                let text = try await transcriber.transcribe(samples)
                guard let self, s == self.session, !Task.isCancelled else { return }
                self.handle(text: text)
            } catch {
                guard let self, s == self.session else { return }
                await self.say(failure: "I couldn't make that out: \(error.localizedDescription)")
            }
        }
    }

    // MARK: thinking and speaking

    private func handle(text raw: String) {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let bare = text.lowercased().filter { $0.isLetter || $0 == "_" || $0 == " " }
            .split(separator: " ").joined(separator: " ")
        if Self.fillers.contains(bare) { startListening(); return }
        if ControlWord.detect(text, awaitingAnswer: false) == .stop {
            Task { await self.stopTalking() }
            return
        }
        heard = text; reply = ""; chips = []
        setEar(.deaf)
        state = .thinking
        turnID += 1
        let s = session, brain = self.brain, t = turnID
        current = Task { [weak self] in
            let (events, cont) = AsyncStream.makeStream(of: TurnEvent.self)
            let work = Task { () -> TurnOutcome in
                let o = await brain.reply(to: text, image: nil) { cont.yield($0) }
                cont.finish()
                return o
            }
            let outcome = await withTaskCancellationHandler {
                var chunker = SentenceChunker()
                for await e in events {
                    guard let self, s == self.session, t == self.turnID, !Task.isCancelled else { break }
                    await self.apply(e, chunker: &chunker, turn: t)
                }
                if let self, s == self.session, !Task.isCancelled, let rest = chunker.flush() { await self.speak(rest, turn: t) }
                return await work.value
            } onCancel: {
                work.cancel()
            }
            guard let self, s == self.session, t == self.turnID, !Task.isCancelled else { return }
            if outcome.status != .completed {
                self.reply = self.reply.isEmpty ? outcome.finalText : self.reply + " " + outcome.finalText
                await self.speak(outcome.finalText, turn: t)
            }
            await self.speech.finish()
            guard s == self.session, !Task.isCancelled else { return }
            self.startListening()
        }
    }

    private func apply(_ e: TurnEvent, chunker: inout SentenceChunker, turn: Int) async {
        switch e {
        case .text(let t):
            reply += t
            for sentence in chunker.push(t) { await speak(sentence, turn: turn) }
        case .toolStarted(_, let name):
            chips.append("\(name)…")
        case .toolFinished(_, let name, let status):
            let mark = status == .ok ? "✓" : "✗"
            if let i = chips.lastIndex(of: "\(name)…") { chips[i] = "\(name) \(mark)" } else { chips.append("\(name) \(mark)") }
        case .notice(let n):
            chips.append(n)
        }
    }

    private func speak(_ sentence: String, turn: Int? = nil) async {
        if let turn, turn != turnID || Task.isCancelled { return }
        await speech.say(sentence)
        spokeSinceHearing = true
        if state == .thinking { state = .speaking }
    }

    private func say(failure: String) async {
        let s = session
        reply = failure
        await speak(failure)
        await speech.finish()
        // Right Shift may have turned her off meanwhile (review I2).
        guard s == session, !off, !Task.isCancelled else { return }
        startListening()
    }
}

/// A time stamp safe to set from the audio thread and read from the main one.
final class AudioStamp: @unchecked Sendable {
    private let lock = NSLock()
    private var at = Date()
    func touch() { lock.withLock { at = Date() } }
    var age: TimeInterval { lock.withLock { Date().timeIntervalSince(at) } }
}

final class HearingFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var on = false
    func set(_ v: Bool) { lock.withLock { on = v } }
    var value: Bool { lock.withLock { on } }
}
