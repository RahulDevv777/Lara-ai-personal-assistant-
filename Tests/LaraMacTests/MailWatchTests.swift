import Foundation
import Testing
@testable import LaraMac

@Test func mailLinesBecomeMessagesWithTheirTimes() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let out = "41\tPriya Shah <priya@example.com>\tYour visa\t90\n42\tOmar <o@x.org>\tLunch\t7200\nbroken line\n"
    let m = MailWatch.parse(out, now: now)
    #expect(m.count == 2)
    #expect(m[0] == MailWatch.Message(id: "41", sender: "Priya Shah <priya@example.com>", subject: "Your visa", received: now.addingTimeInterval(-90)))
}

@Test func theGistIsTwoSentences() {
    #expect(MailWatch.gist("Hi. Your slot is booked. Bring your passport. Thanks.") == "Hi. Your slot is booked.")
}

@Test(arguments: [("keep an eye on my mail and call me when Priya writes", true), ("watch the visa page and call me once a date opens", true),
                  ("keep checking the price and ring me when it drops", true), ("research MacBooks and call me when the report is ready", false)])
func aWatchRequestIsNotACallAfterAnAgent(_ words: String, _ watch: Bool) {
    #expect(PhoneTool.isWatchRequest(words) == watch)
    #expect(PhoneTool.asksForCallAfter(words))
}

@Test func aMailAlreadySeenIsNotNewAgainWhenItsTimeDrifts() {
    let seen = Date(timeIntervalSince1970: 1_800_000_000)
    let old = MailWatch.Message(id: "1", sender: "a", subject: "", received: seen.addingTimeInterval(1))
    let new = MailWatch.Message(id: "2", sender: "a", subject: "", received: seen.addingTimeInterval(60))
    #expect(MailWatch.fresh([new, old], since: seen) == [new])
}
