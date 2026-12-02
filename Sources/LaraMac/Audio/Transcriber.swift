import Foundation
import WhisperKit

/// Turns 16 kHz mono audio into text.
public protocol Transcriber: Sendable {
    func prepare() async throws
    func transcribe(_ samples: [Float]) async throws -> String
}

public struct TranscriberError: LocalizedError {
    public let errorDescription: String?
}

/// WhisperKit on the Neural Engine. The model downloads once, on first use.
public actor WhisperTranscriber: Transcriber {
    private let model: String
    private var kit: WhisperKit?

    public init(model: String = "large-v3-v20240930_turbo_632MB") { self.model = model }

    public func prepare() async throws {
        guard kit == nil else { return }
        do {
            kit = try await WhisperKit(WhisperKitConfig(model: model))
        } catch {
            throw TranscriberError(errorDescription: "I couldn't load my ears (Whisper model \(model)): \(error.localizedDescription)")
        }
    }

    public func transcribe(_ samples: [Float]) async throws -> String {
        try await prepare()
        guard let kit, !samples.isEmpty else { return "" }
        let results = await kit.transcribe(audioArrays: [samples])
        let text = (results.first ?? nil)?.map(\.text).joined(separator: " ") ?? ""
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
