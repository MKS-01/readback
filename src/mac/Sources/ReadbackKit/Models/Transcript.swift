/// Words with estimated timing: there are no timestamps, so each word gets time
/// in proportion to its length, as the CLI and dashboard do.
public struct Transcript: Sendable, Equatable {
    public let paragraphs: [[String]]
    private let cumulative: [Int]

    public init(_ text: String) {
        paragraphs = text.split(whereSeparator: \.isNewline)
            .map { $0.split(whereSeparator: \.isWhitespace).map(String.init) }
            .filter { !$0.isEmpty }
        var total = 0
        cumulative = paragraphs.joined().map { total += $0.count; return total }
    }

    public struct Line: Sendable, Equatable, Identifiable {
        /// Index of the line's first word in the whole text.
        public let id: Int
        public let words: [String]
    }

    /// Paragraphs wrapped at `columns` characters; exact in a monospaced font.
    public func lines(columns: Int) -> [[Line]] {
        var start = 0
        return paragraphs.map { words in
            var lines: [Line] = []
            var line: [String] = []
            var length = 0
            for word in words {
                if !line.isEmpty, length + 1 + word.count > columns {
                    lines.append(Line(id: start, words: line))
                    start += line.count
                    (line, length) = ([], 0)
                }
                length += (line.isEmpty ? 0 : 1) + word.count
                line.append(word)
            }
            lines.append(Line(id: start, words: line))
            start += line.count
            return lines
        }
    }

    /// How many words have been spoken at `elapsed` seconds.
    public func spoken(elapsed: Double, duration: Double) -> Int {
        guard duration > 0, let total = cumulative.last else { return 0 }
        let target = elapsed / duration * Double(total)
        return cumulative.prefix { Double($0) <= target }.count
    }
}
