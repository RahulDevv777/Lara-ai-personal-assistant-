import Foundation
import Testing
@testable import LaraMac

private let quiet = [Float](repeating: 0, count: 1600)
private let loud: [Float] = (0..<1600).map { Float(sin(Double($0) * 0.2) * 0.1) }

private func run(_ d: inout SilenceDetector, _ chunks: [[Float]]) -> [SilenceDetector.Event] {
    chunks.compactMap { d.feed($0) }
}

@Test func quietThenSpeechThenQuietEnds() {
    var d = SilenceDetector()
    let events = run(&d, Array(repeating: quiet, count: 5) + Array(repeating: loud, count: 10) + Array(repeating: quiet, count: 11))
    #expect(events == [.speechStarted, .utteranceEnded])
}

@Test func noSpeechGivesUp() {
    var d = SilenceDetector()
    #expect(run(&d, Array(repeating: quiet, count: 81)) == [.gaveUp])
}

@Test func longSpeechEndsAtMax() {
    var d = SilenceDetector(maxUtterance: 1)
    #expect(run(&d, Array(repeating: loud, count: 11)) == [.speechStarted, .utteranceEnded])
}

@Test func shortPauseDoesNotEnd() {
    var d = SilenceDetector()
    let events = run(&d, Array(repeating: loud, count: 5) + Array(repeating: quiet, count: 5) + Array(repeating: loud, count: 5))
    #expect(events == [.speechStarted])
}

@Test func coughIsNotSpeech() {
    var d = SilenceDetector()
    #expect(run(&d, [loud] + Array(repeating: quiet, count: 20)) == [])
}

/// A fan or traffic a little above the fixed level must not keep her waiting for the end of speech.
@Test func steadyRoomNoiseDoesNotDelayTheEnd() {
    let hum: [Float] = (0..<1600).map { Float(sin(Double($0) * 0.5) * 0.02) }   // rms about 0.014, above the fixed 0.012
    let speech: [Float] = (0..<1600).map { Float(sin(Double($0) * 0.2) * 0.3) }
    var d = SilenceDetector(endSilence: 1.0)
    let events = run(&d, Array(repeating: hum, count: 5) + Array(repeating: speech, count: 6) + Array(repeating: hum, count: 11))
    #expect(events == [.speechStarted, .utteranceEnded])
}
