import Testing
import LaraCore
@testable import LaraMac

@Test func everyLooksVoiceIsOneSheHas() {
    #expect(Look.allCases.allSatisfy { KokoroSynthesizer.voices.contains($0.voice) })
}
