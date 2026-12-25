import ReadbackKit
import SwiftUI

/// One wrapped line, with the words already spoken in the accent colour.
func transcriptLine(_ line: Transcript.Line, spoken: Int) -> Text {
    let count = min(max(0, spoken - line.id), line.words.count)
    var done = AttributedString(line.words.prefix(count).joined(separator: " "))
    done.foregroundColor = Theme.accent
    var rest = AttributedString(line.words.dropFirst(count).joined(separator: " "))
    rest.foregroundColor = Theme.dim
    if count > 0, count < line.words.count { done += " " }
    return Text(done + rest)
}

/// What a read has to show, wrapped for the window.
struct ReadText {
    let transcript: Transcript
    let paragraphs: [[Transcript.Line]]
    private let timed: Bool

    /// What fits the window: 12pt Plex Mono is 7.2pt a character.
    private static let columns = Int((Theme.windowSize.width - Theme.inset * 2) / 7.2)
    /// The server cuts excerpts at this length.
    private static let excerptLimit = 300

    init(_ read: Read) {
        let cut = read.excerpt.count >= Self.excerptLimit ? "…" : ""
        transcript = Transcript(read.summary ?? read.excerpt + cut)
        paragraphs = transcript.lines(columns: Self.columns)
        timed = read.summary != nil
    }

    /// Full reads store only an excerpt, so nothing is highlighted.
    func spoken(by player: Player) -> Int {
        timed ? transcript.spoken(elapsed: player.elapsed, duration: player.duration) : 0
    }

    func currentLine(_ spoken: Int) -> Transcript.Line? {
        paragraphs.joined().last { $0.id < spoken } ?? paragraphs.first?.first
    }
}
