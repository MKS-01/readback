import Foundation

public struct Read: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let summary: String?
    public let excerpt: String
    public let sourceURL: String
    public let mode: String
    public let duration: Double
    public let createdAt: String
    public let audioURL: URL

    public init(id: String, title: String, summary: String?, excerpt: String, sourceURL: String,
                mode: String, duration: Double, createdAt: String, audioURL: URL) {
        self.id = id
        self.title = title
        self.summary = summary
        self.excerpt = excerpt
        self.sourceURL = sourceURL
        self.mode = mode
        self.duration = duration
        self.createdAt = createdAt
        self.audioURL = audioURL
    }

    /// Host without `www.`, or the file name for a local source.
    public var source: String {
        if let host = URL(string: sourceURL)?.host() {
            return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        }
        return (sourceURL as NSString).lastPathComponent
    }

    /// "Dec 22", from the server's ISO timestamp.
    public var day: String {
        guard let date = try? Date(String(createdAt.prefix(10)), strategy: .iso8601.year().month().day())
        else { return "" }
        var style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        style.timeZone = .gmt
        style.locale = Locale(identifier: "en_US")
        return date.formatted(style)
    }
}

public func clock(_ seconds: Double) -> String {
    let total = Int(seconds.isFinite ? max(0, seconds) : 0)
    return "\(total / 60):" + String(format: "%02d", total % 60)
}
