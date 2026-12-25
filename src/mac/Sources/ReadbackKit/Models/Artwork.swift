import AppKit

/// There are no article images, so a read is drawn as its title's initials.
public struct Artwork: Sendable, Equatable {
    public let initials: String
    private static let filler: Set<String> = ["a", "an", "the", "how", "why", "what", "of", "to", "in", "on", "for", "and", "with", "your"]

    public init(title: String) {
        let words = title.split { !$0.isLetter && !$0.isNumber && $0 != "-" && $0 != "'" && $0 != "’" }
            .map(String.init)
        let meaningful = words.filter { !Self.filler.contains($0.lowercased()) }
        let letters = (meaningful.isEmpty ? words : meaningful).prefix(2)
            .compactMap { $0.first(where: { $0.isLetter || $0.isNumber }) }
        initials = letters.isEmpty ? "?" : String(letters).uppercased()
    }
}

extension Artwork {
    /// For Control Center and the Lock Screen, which draw it on their own thread,
    /// so this must stay out of the main-actor target.
    public var image: NSImage {
        let side = 256.0
        return NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            // The theme's raised grey on canvas, and its accent blue.
            NSColor(srgbRed: 0x20 / 255, green: 0x20 / 255, blue: 0x22 / 255, alpha: 1).setFill()
            rect.fill()
            let text = NSAttributedString(string: initials, attributes: [
                .font: NSFont.monospacedSystemFont(ofSize: side * 0.36, weight: .bold),
                .foregroundColor: NSColor(srgbRed: 0x4D / 255, green: 0xA3 / 255, blue: 0xFF / 255, alpha: 1),
            ])
            let size = text.size()
            text.draw(at: NSPoint(x: (side - size.width) / 2, y: (side - size.height) / 2))
            return true
        }
    }
}
