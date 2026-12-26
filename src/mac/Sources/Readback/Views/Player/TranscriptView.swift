import ReadbackKit
import SwiftUI

/// The spoken summary with words highlighted as they are read. Full reads have
/// no stored text beyond an excerpt, shown without highlighting.
struct TranscriptView: View {
    let read: Read
    let player: Player
    private let text: ReadText
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(read: Read, player: Player) {
        self.read = read
        self.player = player
        text = ReadText(read)
    }

    var body: some View {
        let spoken = text.spoken(by: player)
        let current = text.currentLine(spoken)?.id ?? 0
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(text.paragraphs, id: \.first?.id) { lines in
                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(lines) { transcriptLine($0, spoken: spoken).id($0.id) }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.never)
            .mask {
                VStack(spacing: 0) {
                    Color.black
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: 24)
                }
            }
            .onChange(of: current, initial: true) { _, line in
                // After layout, so it also works when the view has just appeared.
                Task {
                    withAnimation(reduceMotion ? nil : Theme.scroll) {
                        proxy.scrollTo(line, anchor: .center)
                    }
                }
            }
        }
    }
}
