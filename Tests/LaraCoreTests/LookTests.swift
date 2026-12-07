import Foundation
import Testing
@testable import LaraCore

@Test func theThreeLooksSoundAsDesigned() {
    #expect(Look.allCases.map(\.title) == ["Calm", "Commander", "Butler"])
    #expect(Look.allCases.map(\.voice) == ["af_heart", "bm_lewis", "bm_george"])
    #expect(Look.allCases.map(\.speed) == [1.0, 1.05, 0.95])
}

@Test func wearingALookChangesOnlyHowSheSounds() {
    var v = VoiceSettings()
    v.wakeWord = false; v.interrupt = false
    v.wear(.butler)
    #expect(v.look == .butler && v.voice == "bm_george" && v.speed == 0.95 && !v.wakeWord && !v.interrupt)
    v.wear(.calm)
    #expect(v.look == .calm && v.voice == "af_heart" && v.speed == 1.0)
}

@Test(arguments: [#"{"voice":"af_sky","speed":1.1,"wakeWord":false}"#, #"{"voice":"af_sky","speed":1.1,"wakeWord":false,"look":"pirate"}"#,
                  #"{"voice":"af_sky","speed":1.1,"wakeWord":false,"look":7}"#])
func aSavedFileWithoutAKnownLookIsCalmAndKeepsTheRest(_ json: String) throws {
    let v = try JSONDecoder().decode(VoiceSettings.self, from: Data(json.utf8))
    #expect(v.look == .calm && v.voice == "af_sky" && v.speed == 1.1 && !v.wakeWord)
}

@Test func theLookIsSaved() throws {
    var v = VoiceSettings(); v.wear(.commander)
    #expect(try JSONDecoder().decode(VoiceSettings.self, from: JSONEncoder().encode(v)) == v)
}

private func prompt(_ look: Look?) -> String {
    let s = PersonaSettings()
    return look.map { Persona.systemPrompt(s, ownerName: "Sam", platform: "p", voice: true, look: $0) }
        ?? Persona.systemPrompt(s, ownerName: "Sam", platform: "p", voice: true)
}

@Test func calmTalksExactlyAsBefore() {
    #expect(prompt(.calm) == prompt(nil) && prompt(.calm).contains("Be playful and witty"))
}

@Test func theOtherLooksChangeHowSheTalksAndNothingElse() {
    let rules = { (p: String) in String(p[p.range(of: "How you work:")!.lowerBound...]) }
    for look in [Look.commander, .butler] {
        let p = prompt(look)
        #expect(p != prompt(.calm) && !p.contains("Be playful and witty") && p.contains("You are Lara"))
        #expect(rules(p) == rules(prompt(.calm)))
    }
    #expect(prompt(.commander).contains("commanding officer") && prompt(.butler).contains("butler"))
}
