import Foundation
import Observation
import ReadbackKit

/// One new read, from the pasted link to the finished audio.
@Observable
final class ReadJob {
    struct Draft: Equatable {
        var source: String
        var title: String
        var mode = UserDefaults.standard.string(forKey: "newReadMode") ?? "summary"
        /// Nil means the server's own voice.
        var voice = UserDefaults.standard.string(forKey: "newReadVoice")
    }

    enum State: Equatable {
        case idle
        case choosing(Draft)
        case making(Draft, phase: String, fraction: Double?)
        case ready(Read)
        case failed(Draft?, String)
    }

    private(set) var state = State.idle
    /// A short complaint shown in the drop zone, or under a running read.
    private(set) var notice: String?
    private(set) var voices = ServerControl.knownVoices
    @ObservationIgnored var offered: () -> Void = {}
    /// Reloads the library and returns the row for that audio file.
    @ObservationIgnored var finished: (String) -> Read? = { _ in nil }
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var socket: URLSessionWebSocketTask?
    @ObservationIgnored private var noticeTask: Task<Void, Never>?

    var isMaking: Bool { if case .making = state { true } else { false } }

    func offer(_ source: String?, title: String? = nil, mode: String? = nil) {
        guard let source else { return complain("Not a link, page photo or folder") }
        guard !isMaking else { return complain("One read at a time. Cancel this one first") }
        notice = nil
        var draft = Draft(source: source, title: title ?? LinkInput.name(of: source))
        if let mode { draft.mode = mode }
        state = .choosing(draft)
        offered()
        // Voices are only known once a server is up.
        Task {
            if let config = await ServerControl.config() { voices = config.voices_available }
        }
    }

    func edit(_ draft: Draft) { state = .choosing(draft) }

    func dismiss() {
        task?.cancel()
        socket?.send(.string(#"{"type":"cancel"}"#)) { _ in }
        socket?.cancel(with: .goingAway, reason: nil)
        socket = nil
        state = .idle
    }

    func start(_ draft: Draft) {
        UserDefaults.standard.set(draft.mode, forKey: "newReadMode")
        UserDefaults.standard.set(draft.voice, forKey: "newReadVoice")
        task?.cancel()
        state = .making(draft, phase: "starting the server", fraction: nil)
        task = Task {
            do {
                try await run(draft)
            } catch {
                // Cancelling throws too, and must not show as a failure.
                guard !Task.isCancelled else { return }
                let message = (error as? ServerControl.Failure)?.message
                    ?? "Lost the server while reading. Try again."
                state = .failed(draft, message)
            }
            socket?.cancel(with: .goingAway, reason: nil)
        }
    }

    private func run(_ draft: Draft) async throws {
        let config = try await ServerControl.connect()
        try Task.checkCancellation()
        voices = config.voices_available

        var request = URLRequest(url: ServerControl.url("/ws", scheme: "ws"))
        // A long summary can be silent for minutes.
        request.timeoutInterval = 3600
        let socket = URLSession.shared.webSocketTask(with: request)
        self.socket = socket
        socket.resume()

        var body = ["type": "read", "url": draft.source, "mode": draft.mode]
        // A voice that has since left the config falls back to the server's own.
        if let voice = draft.voice, voices.contains(where: { $0.id == voice }) { body["voice"] = voice }
        let data = try JSONEncoder().encode(body)
        try await socket.send(.string(String(decoding: data, as: UTF8.self)))

        while true {
            let received = try await socket.receive()
            try Task.checkCancellation()
            guard case .string(let text) = received else { continue }
            switch ServerMessage(json: text) {
            case .phase(let phase):
                state = .making(draft, phase: phase == "loading" ? "loading models" : phase, fraction: nil)
            case .progress(let done, let total):
                state = .making(draft, phase: "synthesizing", fraction: Double(done) / Double(total))
            case .done(let file):
                if let read = finished(file) {
                    state = .ready(read)
                } else {
                    state = .failed(nil, "The read was saved to another library folder. Check Settings.")
                }
                return
            case .failed(let message):
                state = .failed(draft, message)
                return
            case .other:
                continue
            }
        }
    }

    private func complain(_ message: String) {
        notice = message
        noticeTask?.cancel()
        noticeTask = Task {
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { notice = nil }
        }
    }

    #if DEBUG
    func preview(_ state: State, voices: [ServerConfig.Voice] = []) {
        self.state = state
        self.voices = voices
    }
    #endif
}
