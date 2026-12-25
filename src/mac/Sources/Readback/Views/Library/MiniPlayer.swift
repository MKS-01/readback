import ReadbackKit
import SwiftUI

struct MiniPlayer: View {
    let model: AppModel
    let read: Read

    var body: some View {
        let player = model.player
        HStack(spacing: 10) {
            IconButton(icon: player.isPlaying ? "pause.fill" : "play.fill",
                       label: player.isPlaying ? "Pause" : "Play",
                       tint: Theme.accent, filled: player.isPlaying) { player.toggle() }
                .disabled(model.playbackError != nil)
            ArtworkView(title: read.title, size: 30)
            Button { model.screen = .now } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(read.title).font(Theme.mono(11)).lineLimit(1)
                    Text(model.playbackError ?? "\(clock(player.elapsed)) / \(clock(player.duration))")
                        .font(Theme.mono(10))
                        .foregroundStyle(model.playbackError == nil ? Theme.dim : Theme.error)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.press)
        }
        .padding(.horizontal, Theme.inset).padding(.vertical, 9)
        .background(Theme.raised)
        .overlay(alignment: .top) { Rectangle().fill(Theme.hairline).frame(height: 1) }
    }
}
