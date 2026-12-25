import ReadbackKit
import SwiftUI

/// The menu bar item: a plain icon until something is loaded and started, then
/// the voice's loudness and the time left.
struct MenuBarLabel: View {
    let model: AppModel

    var body: some View {
        let player = model.player
        if player.isPlaying || player.elapsed > 0 {
            Image(nsImage: Self.wave(player.isPlaying ? player.levels : Self.resting,
                                     playing: player.isPlaying))
            Text(clock(player.duration - player.elapsed))
        } else {
            Image(systemName: "waveform")
        }
    }

    private static let resting: [Float] = [0.25, 0.45, 0.7, 0.45, 0.6, 0.35, 0.2]

    /// Menu bar labels take only images and text, so the bars are drawn.
    static func wave(_ levels: [Float], playing: Bool) -> NSImage {
        let color = playing ? NSColor(Theme.accent) : .black
        // AppKit may draw this off the main thread.
        let image = NSImage(size: NSSize(width: 27, height: 14), flipped: false) { @Sendable rect in
            color.setFill()
            for (index, level) in levels.enumerated() {
                let height = max(2, CGFloat(level) * rect.height)
                let bar = NSRect(x: CGFloat(index) * 4, y: (rect.height - height) / 2, width: 2.5, height: height)
                NSBezierPath(roundedRect: bar, xRadius: 1.25, yRadius: 1.25).fill()
            }
            return true
        }
        // Paused it follows the menu bar's own colour.
        image.isTemplate = !playing
        return image
    }
}
