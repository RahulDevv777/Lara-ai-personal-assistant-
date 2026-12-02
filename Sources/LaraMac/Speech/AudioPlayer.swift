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
                if !p.play() { NSLog("[lara] clip failed to start"); lock.withLock { finishLocked() }; return }
                NSLog("[lara] clip start %.1fs", p.duration)
                // If the clip never reports its end (an audio device change), give up after its length.
                let limit = p.duration + 1, id = ObjectIdentifier(p)
                DispatchQueue.main.asyncAfter(deadline: .now() + limit) { [weak self] in
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        self.lock.withLock { if let cur = self.player, ObjectIdentifier(cur) == id { NSLog("[lara] clip TIMED OUT"); self.finishLocked() } }
                    }
                }
            }
        } onCancel: {
            DispatchQueue.main.async { MainActor.assumeIsolated { self.lock.withLock { self.finishLocked() } } }
        }
    }

    public func stop() async { NSLog("[lara] speech stopped"); lock.withLock { finishLocked() } }

    public func audioPlayerDecodeErrorDidOccur(_ p: AVAudioPlayer, error: Error?) {
        NSLog("[lara] clip decode error")
        lock.withLock { if p === player { finishLocked() } }
    }

    public func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully flag: Bool) {
        NSLog("[lara] clip finished ok=%d", flag ? 1 : 0)
        lock.withLock { if p === player { finishLocked() } }
    }

    private func finishLocked() {
        player?.stop(); player = nil
        waiting?.resume(); waiting = nil
    }
}
