import Foundation

/// What the server sends over `/ws`; see the protocol note in `server.py`.
public enum ServerMessage: Equatable, Sendable {
    case phase(String)
    case progress(done: Int, total: Int)
    /// The new WAV's file name, which is how the library row is found.
    case done(audioFile: String)
    case failed(String)
    case other

    public init(json: String) {
        struct Wire: Decodable {
            let type: String
            let value: String?
            let done: Int?
            let total: Int?
            let audio_url: String?
            let message: String?
        }
        guard let wire = try? JSONDecoder().decode(Wire.self, from: Data(json.utf8)) else {
            self = .other
            return
        }
        switch wire.type {
        case "phase": self = .phase(wire.value ?? "working")
        case "progress": self = .progress(done: wire.done ?? 0, total: max(1, wire.total ?? 1))
        case "done":
            let file = wire.audio_url?.split(separator: "/").last.map(String.init)
            self = file.map { .done(audioFile: $0) } ?? .failed("The server sent no audio.")
        case "error": self = .failed(wire.message ?? "The server could not read that.")
        default: self = .other
        }
    }
}

/// The parts of `/api/config` the app uses.
public struct ServerConfig: Decodable, Equatable, Sendable {
    public struct Voice: Codable, Equatable, Sendable, Identifiable {
        public let id: String
        public let label: String
    }
    public let voices_available: [Voice]
    public let voice: String
    /// 0 when no sites are configured.
    public let feed_picks: Int?
}

public struct FeedPick: Decodable, Equatable, Sendable, Identifiable {
    public let title: String
    public let url: String
    public let source: String
    public var id: String { url }

    public init(title: String, url: String, source: String) {
        (self.title, self.url, self.source) = (title, url, source)
    }
}

public struct Feed: Decodable, Sendable {
    public let items: [FeedPick]
}
