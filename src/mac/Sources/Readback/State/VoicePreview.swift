import AVFoundation
import Observation
import ReadbackKit

/// Plays the clip behind a voice. A copy is kept, so hearing one again doesn't
/// need the server and its models.
@Observable
final class VoicePreview: NSObject, AVAudioPlayerDelegate {
    private(set) var voices = ServerControl.knownVoices
    private(set) var loading: String?
    private(set) var playing: String?
    private(set) var message: String?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var task: Task<Void, Never>?

    func toggle(_ voice: String) {
        let wasActive = playing == voice || loading == voice
        stop()
        guard !wasActive else { return }
        loading = voice
        task = Task {
            do {
                let clip = try await clip(for: voice)
                try Task.checkCancellation()
                let player = try AVAudioPlayer(contentsOf: clip)
                player.delegate = self
                self.player = player
                player.play()
                playing = voice
            } catch {
                guard !Task.isCancelled else { return }
                message = (error as? ServerControl.Failure)?.message ?? "Could not play that sample."
            }
            loading = nil
        }
    }

    /// Starts the server, only to learn which voices there are.
    func loadVoices() {
        stop()
        loading = ""
        task = Task {
            do {
                voices = try await ServerControl.connect().voices_available
            } catch {
                guard !Task.isCancelled else { return }
                message = (error as? ServerControl.Failure)?.message ?? "Could not list the voices."
            }
            loading = nil
        }
    }

    func stop() {
        task?.cancel()
        player?.stop()
        player = nil
        loading = nil
        playing = nil
        message = nil
    }

    private func clip(for voice: String) async throws -> URL {
        let folder = URL.cachesDirectory.appending(path: "dev.mksbrew.readback/voices")
        let file = folder.appending(path: voice.replacing("/", with: "-") + ".wav")
        let cached = FileManager.default.fileExists(atPath: file.path(percentEncoded: false))
        // A running server may have a newer clip than the copy.
        if await ServerControl.config() == nil {
            if cached { return file }
            voices = try await ServerControl.connect().voices_available
        }
        let name = voice.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? voice
        let (data, response) = try await URLSession.shared.data(from: ServerControl.url("/api/voices/\(name)/sample"))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            if cached { return file }
            throw ServerControl.Failure(message: "No sample. If the server was already running, stop it and try again.")
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: file, options: .atomic)
        return file
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in playing = nil }
    }
}
