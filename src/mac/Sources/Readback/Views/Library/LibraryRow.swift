import ReadbackKit
import SwiftUI

/// Tap to play. Deleting takes two clicks: the bin, then "Delete".
struct LibraryRow: View {
    let read: Read
    let isCurrent: Bool
    let isPlaying: Bool
    let play: () -> Void
    let delete: () -> Void
    @State private var hovering = false
    @State private var confirming = false

    var body: some View {
        HStack(spacing: 4) {
            Button(action: play) { summary }.buttonStyle(.press)
            trailing.padding(.trailing, Theme.inset)
        }
        .background(isCurrent ? Theme.raised : .clear)
        .overlay(alignment: .leading) {
            if isCurrent { Rectangle().fill(Theme.accent).frame(width: 2) }
        }
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.hairline).frame(height: 1) }
        .onHover { inside in
            hovering = inside
            if !inside { confirming = false }
        }
        .contextMenu {
            Button("Play", action: play)
            Button("Delete…") { confirming = true }
        }
        .accessibilityAction(named: "Delete") { confirming = true }
    }

    private var summary: some View {
        HStack(spacing: 12) {
        ArtworkView(title: read.title)
        VStack(alignment: .leading, spacing: 5) {
            Text(read.title).lineLimit(1)
            HStack(spacing: 0) {
                Text(read.source).lineLimit(1).truncationMode(.middle)
                Text(" · \(clock(read.duration)) · \(read.day)").fixedSize()
            }
            .font(Theme.mono(11)).foregroundStyle(Theme.dim)
        }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, Theme.inset).padding(.vertical, 11)
        .contentShape(.rect)
    }

    @ViewBuilder private var trailing: some View {
        if confirming {
            // Cancel sits where the bin was, so a double-click can't delete.
            HStack(spacing: 12) {
                Button("Delete", action: delete)
                    .font(Theme.mono(11, bold: true)).foregroundStyle(Theme.error)
                    .help("Removes the recording for good")
                Button("Cancel") { confirming = false }
                    .font(Theme.mono(11)).foregroundStyle(Theme.dim)
            }
            .buttonStyle(.press)
        } else if hovering {
            Button { confirming = true } label: {
                Image(systemName: "trash.fill").foregroundStyle(Theme.dim)
                    .frame(width: 24, height: 24).contentShape(.rect)
            }
            .buttonStyle(.press)
            .accessibilityLabel("Delete")
        } else if isCurrent {
            Image(systemName: "waveform").foregroundStyle(isPlaying ? Theme.accent : Theme.dim)
                .frame(width: 24, height: 24)
        }
    }
}
