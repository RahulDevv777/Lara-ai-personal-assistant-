import AVFoundation

/// Plays WAV clips through the Mac's speakers, one at a time.
public final class AudioPlayer: NSObject, AudioOut, AVAudioPlayerDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private var player: AVAudioPlayer?
    private var waiting: CheckedContinuation<Void, Never>?

    public override init() {}

    public func play(_ wav: Data) async throws {
        let p = try AVAudioPlayer(data: wav)
        p.delegate = self
        await withTaskCancellationHandler {
            await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
                lock.withLock { finishLocked(); player = p; waiting = c }
                if !p.play() { lock.withLock { finishLocked() } }
            }
        } onCancel: {
            self.lock.withLock { self.finishLocked() }
        }
    }

    public func stop() async { lock.withLock { finishLocked() } }

    public func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully flag: Bool) {
        lock.withLock { if p === player { finishLocked() } }
    }

    private func finishLocked() {
        player?.stop(); player = nil
        waiting?.resume(); waiting = nil
    }
}
