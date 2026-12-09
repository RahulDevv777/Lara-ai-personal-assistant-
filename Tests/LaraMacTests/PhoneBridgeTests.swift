import XCTest
import LaraCore
@testable import LaraMac

/// A pretend phone engine: answers each command the way the real one would.
final class FakeLine: PhoneLine, @unchecked Sendable {
    let events: AsyncStream<PhoneEvent>
    private let cont: AsyncStream<PhoneEvent>.Continuation
    private let lock = NSLock()
    private var log: [PhoneCommand] = []
    private var listens = 0
    var heards: [String?] = []          // what each listen returns, in order
    var rings = true                    // does the owner pick up
    var sentCommands: [PhoneCommand] { lock.withLock { log } }

    init() { (events, cont) = AsyncStream.makeStream(of: PhoneEvent.self) }
    func emit(_ e: PhoneEvent) { cont.yield(e) }
    func stop() { cont.finish() }

    func send(_ c: PhoneCommand) {
        lock.withLock { log.append(c) }
        switch c {
        case .start: emit(.registered)
        case .call: emit(.state("ringing", why: "")); if rings { emit(.state("connected", why: "")) } else { emit(.state("ended", why: "No answer")) }
        case .answer: emit(.state("connected", why: ""))
        case .say(let w): emit(.spoke(wav: w))
        case .listen:
            let n = lock.withLock { defer { listens += 1 }; return listens }
            emit(.heard(wav: n < heards.count ? heards[n] : nil, ms: 1000))
        case .hangup: emit(.state("ended", why: "Call terminated"))
        case .quit: break
        }
    }
}

final class PhoneBridgeTests: XCTestCase {
    func ready(_ owner: String = "me") -> @Sendable () -> PhoneSettings {
        { var s = PhoneSettings(); s.enabled = true; s.lineName = "lara"; s.ownerLine = owner; return s }
    }
    let audio = PhoneAudio(samples: { path in [Float(path.last?.wholeNumberValue ?? 0)] }, playable: { data in "say:" + String(decoding: data, as: UTF8.self) }, discard: { _ in })

    func make(_ line: FakeLine, brain: Brain = FakeBrain(events: [.text("It is noon.")]), settings: (@Sendable () -> PhoneSettings)? = nil,
              busy: @escaping @Sendable () -> Bool = { false }, transcribe: (@Sendable ([Float]) async throws -> String)? = nil,
              limits: PhoneBridge.Limits = .init()) -> PhoneBridge {
        PhoneBridge(line: line, settings: settings ?? ready(), brain: brain,
                    transcribe: transcribe ?? { s in s == [1] ? "what time is it" : "goodbye" },
                    synth: FakeSynth(), audio: audio, busy: busy, limits: limits)
    }

    func until(_ what: String = "", _ cond: @escaping () -> Bool) async {
        for _ in 0..<150 { if cond() { return }; try? await Task.sleep(for: .milliseconds(40)) }
        XCTFail("timed out \(what)")
    }

    func sayings(_ line: FakeLine) -> [String] { line.sentCommands.compactMap { if case .say(let w) = $0 { return w }; return nil } }
    func hungUp(_ line: FakeLine) -> Bool { line.sentCommands.contains(.hangup) }

    func testCallsTheOwnerTalksAndHangsUp() async {
        let line = FakeLine(); line.heards = ["heard-1", "heard-2"]
        let brain = FakeBrain(events: [.text("It is noon.")])
        let bridge = make(line, brain: brain)
        await bridge.start()
        await until("registered") { line.sentCommands.contains { if case .start = $0 { return true }; return false } }
        try? await Task.sleep(for: .milliseconds(100))
        let placed = await bridge.callOwner(opening: "Hi, it is Lara.")
        XCTAssertTrue(placed)
        await until("hang up") { self.hungUp(line) }
        XCTAssertTrue(line.sentCommands.contains(.call(to: "me")))
        XCTAssertEqual(brain.asked, ["what time is it"])
        XCTAssertEqual(sayings(line), ["say:Hi, it is Lara.", "say:It is noon.", "say:Okay, bye!"])
        await bridge.stop()
    }

    func testNobodyAnswersNoTalk() async {
        let line = FakeLine(); line.rings = false
        let bridge = make(line)
        await bridge.start()
        try? await Task.sleep(for: .milliseconds(200))
        _ = await bridge.callOwner(opening: "Hi")
        await until("hang up") { self.hungUp(line) }
        XCTAssertTrue(sayings(line).isEmpty)
        await bridge.stop()
    }

    func testSilenceEndsTheCall() async {
        let line = FakeLine(); line.heards = [nil, nil]
        let bridge = make(line)
        await bridge.start()
        try? await Task.sleep(for: .milliseconds(200))
        _ = await bridge.callOwner(opening: "Hi")
        await until("hang up") { self.hungUp(line) }
        XCTAssertEqual(sayings(line), ["say:Hi", "say:Are you still there?", "say:I'll let you go. Call me any time. Bye!"])
        await bridge.stop()
    }

    func testOnlyTheOwnerIsAnswered() async {
        let line = FakeLine()
        let bridge = make(line)
        await bridge.start()
        try? await Task.sleep(for: .milliseconds(200))
        line.emit(.incoming(from: "sip:stranger@sip.linphone.org"))
        await until("declined") { self.hungUp(line) }
        XCTAssertFalse(line.sentCommands.contains(.answer))
        await bridge.stop()
    }

    func testTheOwnerCallingInIsAnswered() async {
        let line = FakeLine(); line.heards = ["heard-1", "heard-2"]
        let brain = FakeBrain(events: [.text("Done.")])
        let bridge = make(line, brain: brain)
        await bridge.start()
        try? await Task.sleep(for: .milliseconds(200))
        line.emit(.incoming(from: "sip:me@sip.linphone.org"))
        await until("answered") { line.sentCommands.contains(.answer) }
        await until("hang up") { self.hungUp(line) }
        XCTAssertEqual(sayings(line).first, "say:Hi, it's Lara. What can I do for you?")
        XCTAssertEqual(brain.asked, ["what time is it"])
        await bridge.stop()
    }

    func testNoAnsweringWhileAMacTurnRuns() async {
        let line = FakeLine()
        let bridge = make(line, busy: { true })
        await bridge.start()
        try? await Task.sleep(for: .milliseconds(200))
        line.emit(.incoming(from: "sip:me@sip.linphone.org"))
        await until("declined") { self.hungUp(line) }
        XCTAssertFalse(line.sentCommands.contains(.answer))
        await bridge.stop()
    }

    func testOffMeansNothingStarts() async {
        let line = FakeLine()
        let bridge = make(line, settings: { PhoneSettings() })
        await bridge.start()
        try? await Task.sleep(for: .milliseconds(200))
        XCTAssertTrue(line.sentCommands.isEmpty)
        let placed = await bridge.callOwner(opening: "Hi")
        XCTAssertFalse(placed)
    }

    func testCallsPerHourAreLimited() async {
        let line = FakeLine(); line.rings = false
        var l = PhoneBridge.Limits(); l.maxOutgoingPerHour = 1
        let bridge = make(line, limits: l)
        await bridge.start()
        try? await Task.sleep(for: .milliseconds(200))
        let first = await bridge.callOwner(opening: "Hi")
        XCTAssertTrue(first)
        await until("first call over") { self.hungUp(line) }
        try? await Task.sleep(for: .milliseconds(300))
        let second = await bridge.callOwner(opening: "Hi again")
        XCTAssertFalse(second)
        await bridge.stop()
    }

    final class AskingBrain: Brain, @unchecked Sendable {
        var bridge: PhoneBridge?
        let answers = Box<[Bool?]>([])
        func reply(to text: String, image: ImageData?, onEvent: @escaping @Sendable (TurnEvent) -> Void) async -> TurnOutcome {
            let yes = await bridge?.askYesNo("Send it?")
            answers.update { $0.append(yes) }
            return TurnOutcome(messages: [], finalText: yes == true ? "Sent." : "Okay, not sent.", status: .completed)
        }
    }

    func testYesNoByVoiceOnTheCall() async {
        for (said, expect, reply) in [("yeah", true, "Sent."), ("no", false, "Okay, not sent."), ("banana", false, "Okay, not sent.")] {
            let line = FakeLine(); line.heards = ["h1", "h2", "h3", "h4"]
            let words = Box<[String]>(["send a message", said, said, "goodbye"])
            let brain = AskingBrain()
            let bridge = make(line, brain: brain, transcribe: { _ in
                var w = ""; words.update { if !$0.isEmpty { w = $0.removeFirst() } }; return w })
            brain.bridge = bridge
            await bridge.start()
            try? await Task.sleep(for: .milliseconds(200))
            _ = await bridge.callOwner(opening: "Hi")
            await until("hang up") { self.hungUp(line) }
            XCTAssertEqual(brain.answers.get().first, expect, said)
            XCTAssertTrue(sayings(line).contains("say:Send it?"), said)
            XCTAssertTrue(sayings(line).contains("say:\(reply)"), said)
            await bridge.stop()
        }
    }

    func testNoQuestionOutsideACall() async {
        let line = FakeLine()
        let bridge = make(line)
        await bridge.start()
        try? await Task.sleep(for: .milliseconds(200))
        let outside = await bridge.askYesNo("Send it?")
        XCTAssertNil(outside)
        XCTAssertTrue(sayings(line).isEmpty)
        await bridge.stop()
    }

    func testPhoneWords() {
        XCTAssertTrue(PhoneBridge.isGoodbye("Goodbye!"))
        XCTAssertTrue(PhoneBridge.isGoodbye("ok, bye"))
        XCTAssertTrue(PhoneBridge.isGoodbye("Please hang up."))
        XCTAssertFalse(PhoneBridge.isGoodbye("what does bye mean in French"))
        XCTAssertEqual(PhoneBridge.forPhone("**Hello** see https://x.example/a now"), "Hello see now")
        XCTAssertLessThanOrEqual(PhoneBridge.forPhone(String(repeating: "One sentence here. ", count: 60)).count, 450)
        XCTAssertTrue(PhoneBridge.forPhone(String(repeating: "One sentence here. ", count: 60)).hasSuffix("."))
    }
}

final class PhoneToolTests: XCTestCase {
    func testPlacesTheCallWithTheOpeningLine() async throws {
        let seen = Box<[String]>([])
        let tool = PhoneTool.make(place: { line in seen.update { $0.append(line) }; return true })
        XCTAssertEqual(tool.declaration.name, "call_me")
        XCTAssertEqual(tool.classify(.object(["opening": .string("Hi")])), .act)
        let r = try await tool.run(.object(["opening": .string("Hi, it's Lara.")]), ToolContext(turn: 1, callID: "t"))
        XCTAssertEqual(r.status, .ok)
        XCTAssertEqual(seen.get(), ["Hi, it's Lara."])
    }

    func testRefusesWithoutAnOpeningOrWhenItCannotRing() async throws {
        let tool = PhoneTool.make(place: { _ in false })
        let empty = try await tool.run(.object(["opening": .string("  ")]), ToolContext(turn: 1, callID: "t"))
        let busy = try await tool.run(.object(["opening": .string("Hi")]), ToolContext(turn: 1, callID: "t"))
        XCTAssertEqual(empty.status, .failed, "no opening line must fail")
        XCTAssertEqual(busy.status, .failed, "a call that can't be placed must say so")
    }
}
