import AppKit
import AVFoundation
import Observation

@Observable
final class Player {
    private(set) var isPlaying = false
    private(set) var elapsed = 0.0
    private(set) var duration = 0.0
    /// Recent loudness, newest last, for the menu bar wave.
    private(set) var levels = [Float](repeating: 0.15, count: 7)
    private let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

    var rate: Double = UserDefaults.standard.object(forKey: "speed") as? Double ?? 1 {
        didSet {
            UserDefaults.standard.set(rate, forKey: "speed")
            audio?.rate = Float(rate)
            onChange?()
        }
    }

    /// Called when playback starts, stops or jumps.
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private var audio: AVAudioPlayer?
    @ObservationIgnored private var ticker: Task<Void, Never>?

    /// False when the file can't be opened.
    @discardableResult
    func load(_ url: URL) -> Bool {
        stop()
        audio = try? AVAudioPlayer(contentsOf: url)
        audio?.enableRate = true
        audio?.isMeteringEnabled = true
        audio?.rate = Float(rate)
        duration = audio?.duration ?? 0
        elapsed = 0
        onChange?()
        return audio != nil
    }

    /// Lets go of the file, so a play key can't bring back a deleted read.
    func unload() {
        stop()
        audio = nil
        duration = 0
        elapsed = 0
    }

    func toggle() { isPlaying ? pause() : play() }

    func play() {
        guard let audio else { return }
        if elapsed >= duration { audio.currentTime = 0 }
        guard audio.play() else { return }
        isPlaying = true
        onChange?()
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick()
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    func pause() {
        audio?.pause()
        stopTicking()
    }

    func stop() {
        audio?.stop()
        stopTicking()
    }

    func seek(to seconds: Double) {
        guard let audio else { return }
        elapsed = min(max(0, seconds), duration)
        // Setting the very end would wrap to the start.
        audio.currentTime = min(elapsed, max(0, duration - 0.05))
        onChange?()
    }

    func skip(_ seconds: Double) { seek(to: elapsed + seconds) }

    private func stopTicking() {
        ticker?.cancel()
        isPlaying = false
        onChange?()
    }

    private func tick() {
        guard let audio else { return }
        if audio.isPlaying {
            elapsed = audio.currentTime
            if !still {
                audio.updateMeters()
                // Speech sits between about -40 dB and -8 dB.
                let level = max(0.15, min(1, (audio.averagePower(forChannel: 0) + 40) / 32))
                levels = levels.dropFirst() + [level]
            }
        } else if isPlaying {
            // A finished player rewinds to 0; an interrupted one stays put.
            elapsed = audio.currentTime > 0 ? audio.currentTime : duration
            stopTicking()
        }
    }
}
