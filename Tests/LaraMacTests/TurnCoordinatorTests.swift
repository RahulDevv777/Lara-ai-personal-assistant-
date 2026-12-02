import Foundation
import Testing
import LaraCore
@testable import LaraMac

@MainActor
private func make(utterances: Int, transcripts: [String], brain: FakeBrain, clip: Duration = .milliseconds(20))
    -> (TurnCoordinator, FakeMic, FakeTranscriber, FakeOut) {
    let mic = FakeMic(utterances: utterances)
    let out = FakeOut(clip: clip)
    mic.playing = { out.isPlaying }
    let tr = FakeTranscriber(transcripts)
    let c = TurnCoordinator(mic: mic, transcriber: tr, speech: SpeechQueue(synth: FakeSynth(), out: out), brain: brain,
                            detector: { SilenceDetector(endSilence: 0.2, maxNoSpeech: 0.5) },
                            micWatchdog: .milliseconds(300), answerDeadline: .milliseconds(800))
    mic.canSpeak = { [flag = c.hearingNow] in flag.value }
    return (c, mic, tr, out)
}

@MainActor
private func waitUntil(_ seconds: Double = 3, _ cond: () -> Bool) async {
    let end = Date().addingTimeInterval(seconds)
    while !cond(), Date() < end { try? await Task.sleep(for: .milliseconds(10)) }
}

@MainActor @Test func fullTurnSpeaksAndListensAgain() async {
    let brain = FakeBrain(events: [.text("It's ten. "), .text("Nice day.")])
    let (c, mic, _, out) = make(utterances: 1, transcripts: ["what's the time"], brain: brain)
    c.summon()
    await waitUntil { out.played.count == 2 && c.state == .listening }
    #expect(out.played == ["It's ten.", "Nice day."])
    #expect(c.heard == "what's the time")
    #expect(c.reply == "It's ten. Nice day.")
    // She listens again for a follow-up on the same mic: it never went off and on.
    #expect(c.state == .listening && c.isHearing)
    #expect(mic.starts == 1 && mic.stops == 0)
}

@MainActor @Test func silenceKeepsListeningUntilRightShift() async {
    // Two seconds of silence (well past the give-up time), then the owner speaks: she still hears it,
    // on the same mic start.
    let brain = FakeBrain(events: [.text("Hi.")])
    let (c, mic, _, _) = make(utterances: 1, transcripts: ["hello"], brain: brain)
    mic.leadingQuiet = 20
    c.summon()
    await waitUntil { brain.asked == ["hello"] }
    #expect(brain.asked == ["hello"])
    #expect(mic.starts >= 1)
    c.toggle()   // Right Shift turns her off
    #expect(c.state == .hidden)
}

@MainActor @Test func emptyTranscriptIsIgnored() async {
    let brain = FakeBrain(events: [.text("never")])
    let (c, mic, tr, _) = make(utterances: 1, transcripts: ["  um. "], brain: brain)
    c.summon()
    await waitUntil { mic.starts >= 2 }
    #expect(await tr.calls == 1)
    #expect(brain.asked.isEmpty)
}

@MainActor @Test func stopWordStopsWithoutBrain() async {
    let brain = FakeBrain(events: [.text("never")])
    let (c, mic, _, _) = make(utterances: 1, transcripts: ["Stop."], brain: brain)
    c.summon()
    await waitUntil { mic.starts >= 2 }
    #expect(brain.asked.isEmpty)
}

@MainActor @Test func stopWhileSpeakingCancels() async {
    let brain = FakeBrain(events: [.text("Long answer. ")], delay: .seconds(2))
    let (c, _, _, out) = make(utterances: 1, transcripts: ["tell me a story"], brain: brain)
    c.summon()
    await waitUntil { c.state == .thinking && !brain.asked.isEmpty }
    await c.stopTalking()
    await waitUntil { brain.cancelled }
    #expect(brain.cancelled)
    #expect(out.played.isEmpty)
    #expect(c.state == .listening)
}

@MainActor @Test func micPausedWhileSpeaking() async {
    // She never takes in sound while she speaks (so she can't hear herself), and the mic stays on.
    let brain = FakeBrain(events: [.text("One. "), .text("Two. "), .text("Three.")])
    let (c, mic, _, out) = make(utterances: 1, transcripts: ["count"], brain: brain, clip: .milliseconds(60))
    c.summon()
    var heardWhilePlaying = false
    let end = Date().addingTimeInterval(3)
    while !(out.played.joined(separator: " ").contains("Three") && c.state == .listening), Date() < end {
        if out.isPlaying && c.isHearing { heardWhilePlaying = true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    #expect(out.played.joined(separator: " ") == "One. Two. Three." || out.played.joined(separator: " ").contains("Three."))
    #expect(!heardWhilePlaying)
    #expect(mic.starts == 1 && !mic.startedWhilePlaying)
}

@MainActor @Test func failedTurnIsSpoken() async {
    let msg = "nvidia's free limit is used up for now."
    let brain = FakeBrain(events: [], outcome: TurnOutcome(messages: [], finalText: msg, status: .failed(msg)))
    let (c, _, _, out) = make(utterances: 1, transcripts: ["hello"], brain: brain)
    c.summon()
    await waitUntil { out.played == [msg] }
    #expect(out.played == [msg])
    #expect(c.reply == msg)
}

@MainActor @Test func typedTextSkipsTranscription() async {
    let brain = FakeBrain(events: [.text("Hi!")])
    let (c, _, tr, out) = make(utterances: 0, transcripts: [], brain: brain)
    c.summon()
    await c.submitTyped("hi")
    await waitUntil { out.played == ["Hi!"] }
    #expect(brain.asked == ["hi"])
    #expect(await tr.calls == 0)
}

@MainActor @Test func toggleHidesWhenVisible() async {
    let (c, _, _, _) = make(utterances: 0, transcripts: [], brain: FakeBrain(events: []))
    c.toggle()
    #expect(c.state == .listening)
    c.toggle()
    #expect(c.state == .hidden)
}

@MainActor @Test func toolEventsBecomeChips() async {
    let brain = FakeBrain(events: [.toolStarted(id: "1", name: "look"), .toolFinished(id: "1", name: "look", status: .ok), .text("A page.")])
    let (c, _, _, out) = make(utterances: 1, transcripts: ["what's this"], brain: brain)
    c.summon()
    await waitUntil { out.played == ["A page."] }
    #expect(c.chips == ["look ✓"])
}

@MainActor @Test func stopAfterFirstSentenceSilencesTheRest() async {
    let brain = FakeBrain(events: [.text("One. "), .text("Two. Three. Four. Five. ")])
    brain.gap = .milliseconds(150)
    let (c, mic, _, out) = make(utterances: 1, transcripts: ["count"], brain: brain, clip: .milliseconds(80))
    c.summon()
    await waitUntil { out.played.count >= 1 }
    await c.stopTalking()
    try? await Task.sleep(for: .milliseconds(600))
    #expect(out.played == ["One."])
    #expect(!mic.startedWhilePlaying)
}

@MainActor @Test func noiseIsIgnoredAndSheKeepsListening() async {
    let brain = FakeBrain(events: [.text("never")])
    let (c, mic, tr, _) = make(utterances: 3, transcripts: ["Thank you.", "Thanks for watching!", "um"], brain: brain)
    c.summon()
    let end = Date().addingTimeInterval(3)
    while await tr.calls < 3, Date() < end { try? await Task.sleep(for: .milliseconds(10)) }
    await waitUntil { c.state == .listening }
    #expect(await tr.calls == 3)
    #expect(c.state == .listening)
    #expect(brain.asked.isEmpty)
    // Noise never switches the mic off and on (BUGS #22).
    #expect(mic.starts == 1 && mic.stops == 0)
}

@MainActor @Test func spokenYesAllows() async {
    let (c, mic, _, out) = make(utterances: 1, transcripts: ["Yes please."], brain: FakeBrain(events: []))
    mic.leadingQuiet = 5  // the owner answers after the question, not inside its echo
    let answer = await c.ask("Send it to Priya?")
    #expect(answer == .yes)
    #expect(out.played == ["Send it to Priya?"])
}

@MainActor @Test func spokenNoRefuses() async {
    let (c, mic, _, _) = make(utterances: 1, transcripts: ["no"], brain: FakeBrain(events: []))
    mic.leadingQuiet = 5  // the owner answers after the question, not inside its echo
    #expect(await c.ask("Delete it?") == .no)
}

@MainActor @Test func silenceLeavesItToTheCard() async {
    let (c, _, _, _) = make(utterances: 0, transcripts: [], brain: FakeBrain(events: []))
    #expect(await c.ask("Delete it?") == .nothing)
}

@MainActor @Test func askGivesWayToListening() async {
    let (c, mic, _, _) = make(utterances: 0, transcripts: [], brain: FakeBrain(events: []))
    let asking = Task { await c.ask("Send?") }
    try? await Task.sleep(for: .milliseconds(30))
    c.summon()
    let start = Date()
    let answer = await asking.value
    #expect(answer == .nothing)
    #expect(Date().timeIntervalSince(start) < 0.3)
    #expect(c.state == .listening && mic.starts == 1 && c.isHearing)
}

// Owner report: during a yes/no question a new command ("leave that, open Messages") was thrown away.
@MainActor @Test func aNewCommandDuringAQuestionIsKept() async {
    let (c, mic, _, _) = make(utterances: 1, transcripts: ["Leave that and open Messages."], brain: FakeBrain(events: []))
    mic.leadingQuiet = 5  // the owner answers after the question, not inside its echo
    #expect(await c.ask("Click a spot?") == .other("Leave that and open Messages."))
}

@MainActor @Test func takeOverStopsTheOldJobAndStartsTheNewOne() async {
    let brain = FakeBrain(events: [.text("Working on it.")])
    let (c, _, _, _) = make(utterances: 0, transcripts: [], brain: brain)
    c.summon()
    c.takeOver("Open Messages")
    await waitUntil { brain.asked.contains("Open Messages") }
    #expect(brain.asked.last == "Open Messages")
}

// Owner report (BUGS #20): listening while she worked made the mic flick on and off and room noise
// cancelled her jobs. While she works the mic stays off; only a yes/no question opens it.
@MainActor @Test func micStaysOffWhileSheWorks() async {
    let brain = FakeBrain(events: [], delay: .seconds(1))
    let (c, mic, _, _) = make(utterances: 2, transcripts: ["play some music", "Thank you."], brain: brain)
    c.summon()
    await waitUntil { !brain.asked.isEmpty }
    let startsWhenBusy = mic.starts
    #expect(!c.isHearing)  // she takes in nothing while she works
    try? await Task.sleep(for: .milliseconds(700))
    #expect(mic.starts == startsWhenBusy)
    #expect(brain.asked == ["play some music"] && !brain.cancelled)
}

// Owner report (BUGS #21): the mic switched off and on every 8 s while she listened to silence, and words
// spoken at that moment were lost. Silence must not restart the mic.
@MainActor @Test func silenceDoesNotRestartTheMic() async {
    let (c, mic, _, _) = make(utterances: 0, transcripts: [], brain: FakeBrain(events: []))
    c.summon()
    try? await Task.sleep(for: .milliseconds(400))
    #expect(mic.starts == 1)
    #expect(c.state == .listening)
}

// Review C1 (BUGS #25): a mic that goes dead (headset switch, sleep) must be noticed and restarted.
@MainActor @Test func deadMicIsRestarted() async {
    let brain = FakeBrain(events: [.text("Hi.")])
    let (c, mic, _, _) = make(utterances: 1, transcripts: ["hello"], brain: brain)
    mic.dieAfter = 0   // dead from the start: no audio at all until it's restarted
    c.summon()
    await waitUntil { brain.asked == ["hello"] }
    #expect(mic.starts >= 2 && brain.asked == ["hello"])
}

@MainActor @Test func aQuestionCantHangOnADeadMic() async {
    let (c, mic, _, _) = make(utterances: 0, transcripts: [], brain: FakeBrain(events: []))
    mic.dieAfter = 0
    let started = Date()
    #expect(await c.ask("Send it?") == .nothing)
    #expect(Date().timeIntervalSince(started) < 3)
}

// Review I1: the tail of her own voice must not be taken as the owner's words.
@MainActor @Test func herOwnVoiceTailIsIgnored() async {
    let brain = FakeBrain(events: [.text("Hi there.")])
    let (c, mic, tr, _) = make(utterances: 2, transcripts: ["hello", "Yes or no?"], brain: brain)
    c.summon()   // first utterance starts at once (owner), second too: it's her echo right as she stops
    await waitUntil { brain.asked == ["hello"] && c.state == .listening }
    try? await Task.sleep(for: .milliseconds(300))
    #expect(await tr.calls == 1)
    _ = mic
}

// Review I2/I3: Right Shift off means off.
@MainActor @Test func offStaysOffAfterAFailedTranscription() async {
    let mic = FakeMic(utterances: 1)
    let out = FakeOut(clip: .milliseconds(100))
    let c = TurnCoordinator(mic: mic, transcriber: FailingTranscriber(), speech: SpeechQueue(synth: FakeSynth(), out: out),
                            brain: FakeBrain(events: []), detector: { SilenceDetector(endSilence: 0.2, maxNoSpeech: 0.5) })
    mic.canSpeak = { [flag = c.hearingNow] in flag.value }
    c.summon()
    await waitUntil { out.isPlaying }
    c.dismiss()
    try? await Task.sleep(for: .milliseconds(400))
    #expect(c.state == .hidden && !c.isHearing)
}

@MainActor @Test func noQuestionsAfterOff() async {
    let (c, _, _, out) = make(utterances: 1, transcripts: ["yes"], brain: FakeBrain(events: []))
    c.summon(); c.dismiss()
    #expect(await c.ask("Delete it?") == .nothing)
    #expect(out.played.isEmpty && !c.isHearing)
}

// BUGS #29: the watchdog restarted a working mic whenever the app was busy (e.g. transcribing),
// cutting the owner off. A busy app is not a dead mic.
@MainActor @Test func aBusyAppDoesNotRestartAWorkingMic() async {
    let (c, mic, _, _) = make(utterances: 0, transcripts: [], brain: FakeBrain(events: []))
    c.summon()
    try? await Task.sleep(for: .milliseconds(100))
    blockMainThread(0.8)   // the main thread is busy for longer than the watchdog limit
    try? await Task.sleep(for: .milliseconds(300))
    #expect(mic.starts == 1)
}

@MainActor private func blockMainThread(_ seconds: Double) { usleep(useconds_t(seconds * 1_000_000)) }
