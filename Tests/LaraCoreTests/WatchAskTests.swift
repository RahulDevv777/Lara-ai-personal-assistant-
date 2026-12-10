import Testing
@testable import LaraCore

@Test(arguments: ["keep going", "yes", "Yeah, keep checking.", "continue", "go on please", "carry on", "sure", "keep looking", "look again"])
func keepWordsKeep(_ s: String) { #expect(WatchAsk.read(s) == .keep) }

@Test(arguments: ["that's enough", "stop", "no", "cancel", "leave it", "that's fine", "no thanks, that's all", "done", "enough"])
func stopWordsStop(_ s: String) { #expect(WatchAsk.read(s) == .stop) }

@Test func theLastWordWins() {
    #expect(WatchAsk.read("no, keep going") == .keep)
    #expect(WatchAsk.read("yes, I mean stop") == .stop)
}

@Test func mumblingIsUnclear() {
    #expect(WatchAsk.read("hmm what was the price") == nil)
    #expect(WatchAsk.read("") == nil)
    #expect(WatchAsk.read("nobody") == nil)
}

@Test func silenceTakesTheDefault() {
    #expect(WatchAsk.default(for: .every) == .keep && WatchAsk.default(for: .new) == .keep)
    #expect(WatchAsk.default(for: .when) == .stop && WatchAsk.default(for: .once) == .stop)
    #expect(WatchAsk.reply(.keep, everyMinutes: 5) == "Okay, I'll keep checking every 5 minutes.")
    #expect(WatchAsk.reply(.stop, everyMinutes: 5) == "Okay, I've stopped watching that.")
}
