import Foundation
import FluidAudio

/// Kokoro-82M on the Neural Engine (FluidAudio). The model downloads once, on first use.
public actor KokoroSynthesizer: Synthesizer {
    private let voice: String
    private let speed: Float
    private var manager: KokoroAneManager?

    public init(voice: String = "af_heart", speed: Float = 1.0) { self.voice = voice; self.speed = speed }

    public func prepare() async throws {
        guard manager == nil else { return }
        let m = KokoroAneManager(defaultVoice: voice)
        try await m.initialize()
        manager = m
    }

    public func audio(for text: String) async throws -> Data {
        try await prepare()
        return try await manager!.synthesize(text: text, voice: voice, speed: speed)
    }

    /// Kokoro's English voices, for the voice picker.
    public static let voices = ["af_heart", "af_bella", "af_nicole", "af_sarah", "af_sky", "am_adam", "am_michael",
                                "bf_emma", "bf_isabella", "bm_george", "bm_lewis"]
}
