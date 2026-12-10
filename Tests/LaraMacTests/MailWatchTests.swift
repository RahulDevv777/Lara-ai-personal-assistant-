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
