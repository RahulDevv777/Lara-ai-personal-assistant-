import LaraCore
import Testing
@testable import LaraMac

private func tools() -> [ToolSpec] { HandsTools.make(driver: FakeDriver([FakeNode("AXWindow")]), listWindows: { ["Mail — Inbox (front)"] }) }
private func tool(_ n: String) -> ToolSpec { tools().first { $0.name == n }! }
private func args(_ s: String) -> JSONValue { try! JSONValue(parsing: s) }

@Test func riskyStepMakesWholeCallOutward() {
    let risk = tool("operate").classify(args(#"{"target":"Mail","steps":[{"do":"fill","field":"To","text":"a"},{"do":"click_text","text":"Send"}]}"#))
    #expect(risk == .outward(.riskyClick, summary: "Click \"Send\" in Mail?"))
}

@Test func handsOffAppIsBlocked() {
    #expect(tool("operate").classify(args(#"{"target":"1Password","steps":[{"do":"click_text","text":"Copy"}]}"#)).isBlocked)
    #expect(tool("inspect").classify(args(#"{"target":"Keychain Access"}"#)).isBlocked)
}

@Test func plainStepsAreAct() {
    #expect(tool("operate").classify(args(#"{"steps":[{"do":"click_text","text":"Compose"}]}"#)) == .act)
    #expect(tool("inspect").classify(args("{}")) == .observe)
    #expect(tool("windows").classify(args("{}")) == .observe)
}

@Test func schemaHasItemsAndEnum() {
    let schema = tool("operate").declaration.parameters.jsonValue()
    #expect(schema["properties"]?["steps"]?["items"]?["properties"]?["do"]?["enum"]?.arrayValue?.count == Step.Kind.allCases.count)
}

@Test func submittingKeysAndPointClicksAsk() {
    #expect(tool("operate").classify(args(#"{"steps":[{"do":"key","key":"return"}]}"#)) != .act)
    #expect(tool("operate").classify(args(#"{"steps":[{"do":"key","key":"cmd+return"}]}"#)) != .act)
    #expect(tool("operate").classify(args(#"{"steps":[{"do":"click_at","x":1,"y":2}]}"#)) != .act)
    #expect(tool("operate").classify(args(#"{"steps":[{"do":"type","text":"hi\n"}]}"#)) != .act)
    #expect(tool("operate").classify(args(#"{"steps":[{"do":"key","key":"cmd+a"}]}"#)) == .act)
}

@Test func passwordAppsBlockedByBundle() {
    #expect(HandsTools.blocksApp(bundleID: "com.1password.1password", name: "1Password 8"))
    #expect(HandsTools.blocksApp(bundleID: "com.apple.keychainaccess", name: "Keychain Access"))
    #expect(HandsTools.blocksApp(bundleID: "com.apple.Passwords", name: "Passwords"))
    #expect(!HandsTools.blocksApp(bundleID: "com.apple.Safari", name: "Safari"))
}

@Test func returnAfterFillingASearchBoxDoesNotAsk() {
    let a: JSONValue = .object(["target": .string("Safari"), "steps": .array([
        .object(["do": .string("fill"), "field": .string("Search"), "text": .string("Kalyani music")]),
        .object(["do": .string("key"), "key": .string("return")])])])
    #expect(HandsTools.classifyOperate(a) == .act)
}

@Test func returnAfterFillingAMessageBoxStillAsks() {
    let a: JSONValue = .object(["target": .string("Messages"), "steps": .array([
        .object(["do": .string("fill"), "field": .string("iMessage"), "text": .string("hi")]),
        .object(["do": .string("key"), "key": .string("return")])])])
    if case .outward = HandsTools.classifyOperate(a) {} else { Issue.record("should ask") }
}
