import Foundation
import Testing
@testable import LaraCore

@Test func promptCarriesSettings() {
    var s = PersonaSettings(); s.addressAs = "boss"
    let p = Persona.systemPrompt(s, ownerName: "Rahul", platform: "This is a Mac.", voice: true)
    #expect(p.contains("Lara") && p.contains("boss") && p.contains("This is a Mac."))
    #expect(p.lowercased().contains("markdown"))
    #expect(!Persona.systemPrompt(s, ownerName: "Rahul", platform: "", voice: false).lowercased().contains("markdown"))
    #expect(Persona.systemPrompt(PersonaSettings(), ownerName: "Rahul", platform: "", voice: false).contains("Rahul"))
}

@Test func stateBlockFormat() {
    let d = ISO8601DateFormatter().date(from: "2026-12-02T08:35:00Z")!
    #expect(StateBlock.render(now: d, timeZone: TimeZone(identifier: "Asia/Kolkata")!, frontApp: "Safari", actionsEnabled: true)
        == "<state>\ntime: Wednesday 2 December 2026, 14:05 (Asia/Kolkata, UTC+05:30)\nfront app: Safari\nactions: on\n</state>")
    #expect(StateBlock.render(now: d, timeZone: TimeZone(identifier: "UTC")!, frontApp: nil, actionsEnabled: false, extra: ["memory: none"])
        == "<state>\ntime: Wednesday 2 December 2026, 08:35 (GMT, UTC+00:00)\nactions: off\nmemory: none\n</state>")
}

@Test func controlWordsOnlyWholeUtterance() {
    #expect(ControlWord.detect("Stop.", awaitingAnswer: false) == .stop)
    #expect(ControlWord.detect("Hey Lara, yes please", awaitingAnswer: true) == .yes)
    #expect(ControlWord.detect("yes", awaitingAnswer: false) == nil)
    #expect(ControlWord.detect("no, send it to Priya instead", awaitingAnswer: true) == nil)
    #expect(ControlWord.detect("cancel", awaitingAnswer: true) == .no)
    #expect(ControlWord.detect("cancel", awaitingAnswer: false) == .stop)
}

@Test func speechCleaningAndChunking() {
    #expect(SpeechText.clean("**Done.** See [the doc](https://x.y) or https://a.b/c") == "Done. See the doc or the link")
    #expect(SpeechText.clean("# Title\n- one\n2. two") == "Title one two")
    var c = SentenceChunker()
    #expect(c.push("Dr. Rao paid 3.5 lakh. Next") == ["Dr. Rao paid 3.5 lakh."])
    #expect(c.push(" one! And") == ["Next one!"])
    #expect(c.flush() == "And")
    #expect(c.flush() == nil)
}
