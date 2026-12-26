import ReadbackKit
import SwiftUI

nonisolated struct WaveMark: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        var path = Path()
        for bar in Wave.bars(side: side) {
            path.addRoundedRect(
                in: bar.offsetBy(dx: rect.midX - side / 2, dy: rect.midY - side / 2),
                cornerSize: CGSize(width: bar.width / 2, height: bar.width / 2))
        }
        return path
    }
}

/// Reads have no images, so every one gets the same tile.
struct ArtworkView: View {
    var size: CGFloat = 36

    var body: some View {
        WaveMark()
            .fill(Theme.accent)
            .frame(width: size, height: size)
            .background(Theme.raised, in: .rect(cornerRadius: Theme.radius))
            .accessibilityHidden(true)
    }
}
