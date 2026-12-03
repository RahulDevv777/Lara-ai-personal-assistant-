import AVFoundation

/// Plays WAV clips through the Mac's speakers, one at a time.
public final class AudioPlayer: NSObject, AudioOut, AVAudioPlayerDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private var player: AVAudioPlayer?
    private var waiting: CheckedContinuation<Void, Never>?
    /// Clips are numbered, so a timer or a cancel only ever ends its own (BUG-29). A player's memory address
    /// can't tell them apart: a new one often gets the address of the one just released.
    private var made = 0, playing = 0

    public override init() {}

    public func play(_ wav: Data) async throws {
        let p = try AVAudioPlayer(data: wav)
        p.delegate = self
        let clip = lock.withLock { made += 1; return made }
        await withTaskCancellationHandler {
            await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
                lock.withLock { finishLocked(); player = p; waiting = c; playing = clip }
                if !p.play() { NSLog("[lara] clip failed to start"); lock.withLock { finishLocked() }; return }
                NSLog("[lara] clip start %.1fs", p.duration)
                // If the clip never reports its end (an audio device change), give up after its length.
                let limit = p.duration + 1
                DispatchQueue.main.asyncAfter(deadline: .now() + limit) { [weak self] in
                    MainActor.assumeIsolated {
                        guard let self else { return }
                        if self.end(clip) { NSLog("[lara] clip TIMED OUT") }
                    }
                }
            }
        } onCancel: {
            DispatchQueue.main.async { MainActor.assumeIsolated { _ = self.end(clip) } }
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

    /// Ends that clip if it is still the one playing.
    private func end(_ clip: Int) -> Bool {
        lock.withLock {
            guard playing == clip, player != nil else { return false }
            finishLocked()
            return true
        }
    }

    private func finishLocked() {
        player?.stop(); player = nil
        waiting?.resume(); waiting = nil
    }
}
