import Testing
@testable import LaraMac

@Test func unclearAnswersCountAsNoInsteadOfWaitingForever() async {
    var asked = 0
    let yes = await YesNo.byVoice("Delete it?") { _ in asked += 1; return nil }
    #expect(yes == false)
    #expect(asked == 2)
}

@Test func secondTryAnswerIsUsed() async {
    var answers: [Bool?] = [nil, true]
    let yes = await YesNo.byVoice("Send it?") { _ in answers.removeFirst() }
    #expect(yes == true)
}
