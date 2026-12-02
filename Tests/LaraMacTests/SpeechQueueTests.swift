import Foundation
import Testing
@testable import LaraMac

@Test func speaksInOrder() async {
    let out = FakeOut()
    let q = SpeechQueue(synth: FakeSynth(), out: out)
    await q.say("One.")
    await q.say("Two.")
    await q.finish()
    #expect(out.played == ["One.", "Two."])
}

@Test func cleansMarkdown() async {
    let out = FakeOut()
    let q = SpeechQueue(synth: FakeSynth(), out: out)
    await q.say("**Hi**")
    await q.say("   ")
    await q.finish()
    #expect(out.played == ["Hi"])
}

@Test func stopDropsTheRest() async {
    let out = FakeOut()
    let q = SpeechQueue(synth: FakeSynth(), out: out)
    for i in 1...5 { await q.say("Sentence \(i).") }
    try? await Task.sleep(for: .milliseconds(60))
    await q.stop()
    try? await Task.sleep(for: .milliseconds(200))
    #expect(out.played.count <= 2)
    #expect(await q.isSpeaking == false)
}
