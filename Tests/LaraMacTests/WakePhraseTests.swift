import Testing
@testable import LaraMac

@Test func heyLaraMatches() {
    #expect(WakePhrase.matches("Hey Lara, what's up"))
    #expect(WakePhrase.matches("hey laura"))
    #expect(WakePhrase.matches("Okay Lara open safari"))
}

@Test func nameAloneDoesNotMatch() {
    #expect(!WakePhrase.matches("Lara Croft movie"))
    #expect(!WakePhrase.matches("they clara said"))
}

@Test func otherNamesDoNotMatch() {
    #expect(!WakePhrase.matches("hey there"))
}
