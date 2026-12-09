import Foundation

/// Decides when the owner has started and finished speaking, from the loudness of mic chunks.
public struct SilenceDetector: Sendable {
    public enum Event: Equatable, Sendable { case speechStarted, utteranceEnded, gaveUp }

    var threshold: Float
    private let endSilenceSamples: Int
    private let noSpeechSamples: Int
    private let maxUtteranceSamples: Int
    private let minSpeechSamples: Int
    private var total = 0, utterance = 0, quiet = 0, loudRun = 0
    private var started = false, done = false
    /// The room's own noise (a fan, traffic): the quietest it has been, creeping up slowly. Speech must be clearly above it.
    private var floor: Float?

    public init(sampleRate: Double = 16_000, threshold: Float = 0.012, endSilence: TimeInterval = 1.0,
                maxNoSpeech: TimeInterval = 8, maxUtterance: TimeInterval = 30, minSpeech: TimeInterval = 0.25) {
        minSpeechSamples = Int(minSpeech * sampleRate)
        self.threshold = threshold
        endSilenceSamples = Int(endSilence * sampleRate)
        noSpeechSamples = Int(maxNoSpeech * sampleRate)
        maxUtteranceSamples = Int(maxUtterance * sampleRate)
    }

    public mutating func feed(_ chunk: [Float]) -> Event? {
        guard !done, !chunk.isEmpty else { return nil }
        let n = chunk.count
        total += n
        let level = Self.rms(chunk)
        if let f = floor { floor = min(level, f + 0.0002) } else if level < 0.05 { floor = level }
        let loud = level > max(threshold, (floor ?? 0) * 2)
        if !started {
            if loud {
                loudRun += n
                // A cough or a click is too short to count as speech.
                if loudRun >= minSpeechSamples { started = true; utterance = loudRun; quiet = 0; return .speechStarted }
            } else {
                loudRun = 0
            }
            if total >= noSpeechSamples { done = true; return .gaveUp }
            return nil
        }
        utterance += n
        quiet = loud ? 0 : quiet + n
        if quiet >= endSilenceSamples || utterance >= maxUtteranceSamples { done = true; return .utteranceEnded }
        return nil
    }

    /// The last chunk's loudness, 0…1, for the orb.
    public static func rms(_ chunk: [Float]) -> Float {
        guard !chunk.isEmpty else { return 0 }
        var sum: Float = 0
        for s in chunk { sum += s * s }
        return (sum / Float(chunk.count)).squareRoot()
    }
}
