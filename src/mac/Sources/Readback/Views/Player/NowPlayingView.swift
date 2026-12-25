import ReadbackKit
import SwiftUI

struct NowPlayingView: View {
    let model: AppModel

    var body: some View {
        if let read = model.current {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    heading(read)
                    if let error = model.playbackError {
                        Text(error).foregroundStyle(Theme.error)
                    }
                    if model.showsTranscript {
                        TranscriptView(read: read, player: model.player).id(read.id)
                    } else {
                        spokenLine(read)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: model.showsTranscript ? .infinity : nil,
                       alignment: .topLeading)
                .padding(.horizontal, Theme.inset)
                .padding(.vertical, Theme.inset)

                PlayerBar(model: model)
                if let next = model.next { nextRow(next) }
            }
        }
    }

    private func heading(_ read: Read) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ArtworkView(title: read.title, size: 56)
            VStack(alignment: .leading, spacing: 5) {
                Text(read.title).font(Theme.mono(13, bold: true)).lineLimit(model.showsTranscript ? 3 : 2)
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    // A long site name drops the mode rather than cutting off.
                    ViewThatFits(in: .horizontal) {
                        Text("\(read.source) · \(read.mode)").fixedSize()
                        Text(read.source).lineLimit(1)
                    }
                    .font(Theme.mono(11)).foregroundStyle(Theme.dim)
                    Spacer(minLength: 0)
                    ToolButtons(model: model)
                }
            }
            .frame(minHeight: 56)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private func spokenLine(_ read: Read) -> some View {
        let text = ReadText(read)
        let spoken = text.spoken(by: model.player)
        if let line = text.currentLine(spoken) {
            transcriptLine(line, spoken: spoken).lineLimit(1)
        }
    }

    private func nextRow(_ read: Read) -> some View {
        Button { model.play(read) } label: {
            HStack(spacing: 8) {
                Text("Next").foregroundStyle(Theme.accent)
                Text(read.title).foregroundStyle(Theme.dim).lineLimit(1)
                Spacer(minLength: 0)
            }
            .font(Theme.mono(11))
            .padding(.horizontal, Theme.inset).padding(.vertical, 11)
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .overlay(alignment: .top) { Rectangle().fill(Theme.hairline).frame(height: 1) }
    }
}
