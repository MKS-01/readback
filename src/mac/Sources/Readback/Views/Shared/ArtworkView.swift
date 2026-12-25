import ReadbackKit
import SwiftUI

struct ArtworkView: View {
    let title: String
    var size: CGFloat = 36

    var body: some View {
        let artwork = Artwork(title: title)
        Text(artwork.initials)
            .font(Theme.mono(size * 0.34, bold: true))
            .foregroundStyle(Theme.accent)
            .frame(width: size, height: size)
            .background(Theme.raised, in: .rect(cornerRadius: Theme.radius))
            .accessibilityHidden(true)
    }
}
