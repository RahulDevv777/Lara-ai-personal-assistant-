import AVFoundation

/// Where Lara's ears get audio from: 16 kHz mono Float chunks.
public protocol MicSource: AnyObject, Sendable {
    func start(_ onChunk: @escaping @Sendable ([Float]) -> Void) throws
    func stop()
}

public struct MicError: LocalizedError {
    public let errorDescription: String?
}

/// The Mac's microphone, converted to 16 kHz mono for Whisper.
public final class MicCapture: MicSource, @unchecked Sendable {
    private var engine = AVAudioEngine()
    private let lock = NSLock()
    private var running = false
    private let target = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16_000, channels: 1, interleaved: false)!

    public init() {}

    public func start(_ onChunk: @escaping @Sendable ([Float]) -> Void) throws {
        try lock.withLock {
            guard !running else { return }
            engine = AVAudioEngine()
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, let converter = AVAudioConverter(from: format, to: target) else {
                throw MicError(errorDescription: "I can't open the microphone. Check that Lara has Microphone permission.")
            }
            let target = self.target
            input.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in
                let capacity = AVAudioFrameCount(Double(buffer.frameLength) * target.sampleRate / format.sampleRate) + 32
                guard let out = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else { return }
                nonisolated(unsafe) var fed = false
                var error: NSError?
                converter.convert(to: out, error: &error) { _, status in
                    if fed { status.pointee = .noDataNow; return nil }
                    fed = true; status.pointee = .haveData; return buffer
                }
                guard error == nil, let data = out.floatChannelData else { return }
                onChunk(Array(UnsafeBufferPointer(start: data[0], count: Int(out.frameLength))))
            }
            engine.prepare()
            do { try engine.start() } catch {
                input.removeTap(onBus: 0)
                throw MicError(errorDescription: "I can't start the microphone: \(error.localizedDescription)")
            }
            running = true
        }
    }

    public func stop() {
        lock.withLock {
            guard running else { return }
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            running = false
        }
    }
}
