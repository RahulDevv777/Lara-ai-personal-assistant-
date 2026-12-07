import Foundation
import Testing
@testable import LaraCore

@Test func configRoundTripsAndDefaultsWhenMissing() throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("cfg-\(UUID()).json")
    defer { try? FileManager.default.removeItem(at: url) }
    #expect(try LaraConfig.load(from: url) == .defaults)
    var c = LaraConfig.defaults
    c.routing.fallbacks = [ModelRef("nvidia:some/model")!]
    c.probes["gemini:x"] = ProbeResult(streams: true, toolCalls: true, images: false, error: nil)
    try c.save(to: url)
    #expect(try LaraConfig.load(from: url) == c)
}

@Test func defaultsPointAtFreeProviders() {
    let d = LaraConfig.defaults
    #expect(d.routing.main == ModelRef("gemini:gemini-flash-latest"))
    #expect(d.providers.map(\.id) == ["gemini", "nvidia", "ollama"])
    #expect(d.providers[1].baseURL == URL(string: "https://integrate.api.nvidia.com/v1"))
}

@Test func clientsNeedKeysExceptOllama() {
    struct NoKeys: KeyStore { func key(for id: String) -> String? { nil } }
    #expect(Clients.make(ModelRef("gemini:g")!, config: .defaults, keys: NoKeys(), transport: FakeTransport()) == nil)
    #expect(Clients.make(ModelRef("ollama:qwen3:4b")!, config: .defaults, keys: NoKeys(), transport: FakeTransport()) != nil)
    #expect(Clients.make(ModelRef("unknown:m")!, config: .defaults, keys: NoKeys(), transport: FakeTransport()) == nil)
}

@Test func environmentKeyStoreNaming() {
    #expect(EnvironmentKeyStore(environment: ["LARA_GEMINI_KEY": "abc"]).key(for: "gemini") == "abc")
    #expect(EnvironmentKeyStore(environment: [:]).key(for: "nvidia") == nil)
}

@Test func catalogListsGeminiChatModels() async throws {
    let t = FakeTransport(lines: [#"{"models":[{"name":"models/gemini-x","supportedGenerationMethods":["generateContent"]},{"name":"models/embed","supportedGenerationMethods":["embedContent"]}]}"#])
    #expect(try await ModelCatalog.list(LaraConfig.defaults.providers[0], key: "k", transport: t) == ["gemini-x"])
}

@Test func aConfigSavedBeforeTheInterruptSettingKeepsItsVoice() throws {
    let old = #"{"voice":{"voice":"bf_emma","speed":1.2,"wakeWord":false}}"#
    let c = try JSONDecoder().decode(LaraConfig.self, from: Data(old.utf8))
    #expect(c.voice.voice == "bf_emma" && c.voice.speed == 1.2 && !c.voice.wakeWord && c.voice.interrupt)
}
