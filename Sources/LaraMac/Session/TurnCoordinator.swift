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
/// owner says so. The mic is never on while Lara is speaking, so she never hears herself.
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

    /// Whole transcripts that are noise, not a request (fillers, and what Whisper "hears" in silence).
    private static let fillers: Set<String> = ["", "uh", "um", "hmm", "mm", "ah", "blank_audio", "silence", "you", "bye",
                                               "thank you", "thanks", "thanks for watching", "thank you for watching", "music"]
    /// Bumped whenever Lara is stopped: anything from the stopped turn may no longer speak.
    private var turnID = 0

    public init(mic: MicSource, transcriber: Transcriber, speech: SpeechQueue, brain: Brain,
                idleTimeout: TimeInterval = 8, detector: (() -> SilenceDetector)? = nil) {
        self.mic = mic; self.transcriber = transcriber; self.speech = speech; self.brain = brain
        self.makeDetector = detector ?? { SilenceDetector(endSilence: 1.6, maxNoSpeech: idleTimeout) }
    }

    // MARK: controls

    public func summon() {
        guard state == .hidden || state == .idle || isError else { return }
        session += 1
        heard = ""; reply = ""; chips = []
        startListening()
    }

    public func dismiss() {
        busyWatch?.cancel(); busyWatch = nil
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
        busyWatch?.cancel(); busyWatch = nil
        turnID += 1
        current?.cancel(); current = nil
        await speech.stop()
        guard state != .hidden else { return }
        startListening()
    }

    /// A message typed in the overlay, handled like a spoken one.
    public func submitTyped(_ text: String) async {
        if state == .hidden { session += 1 }
        stopMic()
        current?.cancel(); current = nil
        await speech.stop()
        handle(text: text)
    }

    /// The owner said something new while Lara was busy: drop the old job and do this instead.
    public func takeOver(_ text: String) {
        guard state != .hidden else { return }
        turnID += 1
        current?.cancel(); current = nil
        stopMic()
        let speech = self.speech
        Task { await speech.stop() }
        handle(text: text)
    }

    private var isError: Bool { if case .error = state { return true }; return false }

    /// Asks a yes/no question out loud and listens once for the answer: yes, no, something else (a new
    /// command, kept), or nothing (silence, or the mic was needed elsewhere).
    public func ask(_ question: String) async -> Heard {
        asking += 1
        defer { asking -= 1 }
        stopMic()
        await speech.say(question)
        await speech.finish()
        if Task.isCancelled { return .nothing }
        var detector = makeDetector()
        var samples: [Float] = []
        let (stream, cont) = AsyncStream.makeStream(of: [Float].self)
        do { try mic.start { cont.yield($0) } } catch { return .nothing }
        // The mic is shared: anything else that needs it (listening again, a click on the card) ends this.
        micOn = true
        askStream = cont
        var ended = false
        await withTaskCancellationHandler {
            for await chunk in stream {
                samples += chunk
                let e = detector.feed(chunk)
                if e == .utteranceEnded { ended = true; break }
                if e == .gaveUp { break }
            }
        } onCancel: { cont.finish() }
        if askStream != nil { askStream = nil; stopMic() }
        if Task.isCancelled { return .nothing }
        guard ended, let text = try? await transcriber.transcribe(samples) else { return .nothing }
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

    private func startListening() {
        stopMic()
        state = .listening
        let s = session
        var detector = makeDetector()
        var samples: [Float] = []
        let (stream, cont) = AsyncStream.makeStream(of: [Float].self)
        do {
            try mic.start { cont.yield($0) }
            micOn = true
        } catch {
            cont.finish()
            state = .error(error.localizedDescription)
            return
        }
        micTask = Task { [weak self] in
            for await chunk in stream {
                guard let self, s == self.session, self.micOn else { return }
                self.level = SilenceDetector.rms(chunk)
                samples += chunk
                switch detector.feed(chunk) {
                case .utteranceEnded?:
                    self.stopMic()
                    self.transcribe(samples, session: s)
                    return
                case .gaveUp?:
                    // Nothing said for a while: keep listening until Right Shift turns her off.
                    self.startListening()
                    return
                default: break
                }
            }
        }
    }

    private var askStream: AsyncStream<[Float]>.Continuation?

    private func stopMic() {
        if let a = askStream { askStream = nil; a.finish() }
        if micOn { mic.stop(); micOn = false }
        busyMic = false
        micTask?.cancel(); micTask = nil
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
            self?.busyWatch?.cancel()
            guard let self, s == self.session, t == self.turnID, !Task.isCancelled else { return }
            if outcome.status != .completed {
                self.reply = self.reply.isEmpty ? outcome.finalText : self.reply + " " + outcome.finalText
                await self.speak(outcome.finalText, turn: t)
            }
            await self.speech.finish()
            guard s == self.session, !Task.isCancelled else { return }
            self.startListening()
        }
        watchWhileBusy(turn: t)
    }

    // MARK: hearing the owner while busy

    private var busyWatch: Task<Void, Never>?
    private var busyMic = false
    /// A yes/no question has the mic; the busy watcher leaves it alone.
    private var asking = 0

    /// While a turn runs, Lara keeps an ear open whenever she isn't talking (and for a moment after, so she
    /// doesn't hear her own voice). Something meaningful takes over the turn; "stop" stops it; noise is ignored.
    private func watchWhileBusy(turn t: Int) {
        busyWatch?.cancel()
        let s = session, speech = self.speech
        busyWatch = Task { [weak self] in
            var quietSince: Date?
            while !Task.isCancelled {
                guard let self, s == self.session, t == self.turnID, self.current != nil else { return }
                let talking = await speech.isSpeaking
                if talking {
                    quietSince = nil
                    if self.busyMic { self.stopMic() }
                } else {
                    if quietSince == nil { quietSince = Date() }
                    if !self.micOn, self.asking == 0, Date().timeIntervalSince(quietSince!) > 0.5 { self.listenOnce(turn: t) }
                }
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    private func listenOnce(turn t: Int) {
        let s = session
        var detector = makeDetector()
        var samples: [Float] = []
        let (stream, cont) = AsyncStream.makeStream(of: [Float].self)
        do { try mic.start { cont.yield($0) }; micOn = true; busyMic = true } catch { cont.finish(); return }
        let transcriber = self.transcriber
        micTask = Task { [weak self] in
            for await chunk in stream {
                guard let self, s == self.session, t == self.turnID, self.micOn else { return }
                samples += chunk
                switch detector.feed(chunk) {
                case .utteranceEnded?:
                    self.micTask = nil  // this task carries on to transcribe; stopMic must not cancel it
                    self.stopMic()
                    let text = ((try? await transcriber.transcribe(samples)) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    guard s == self.session, t == self.turnID, !Task.isCancelled else { return }
                    let bare = text.lowercased().filter { $0.isLetter || $0 == " " }.split(separator: " ").joined(separator: " ")
                    if bare.isEmpty || Self.fillers.contains(bare) { return }  // the watcher listens again
                    if ControlWord.detect(text, awaitingAnswer: false) == .stop { await self.stopTalking() } else { self.takeOver(text) }
                    return
                case .gaveUp?:
                    self.stopMic()  // the watcher listens again
                    return
                default: break
                }
            }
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
        if state == .thinking { state = .speaking }
    }

    private func say(failure: String) async {
        reply = failure
        await speak(failure)
        await speech.finish()
        startListening()
    }
}
