import ReadbackKit
import SwiftUI

struct PlayerBar: View {
    let model: AppModel

    var body: some View {
        let player = model.player
        VStack(spacing: 10) {
            WaveformView(peaks: model.peaks, player: player)
            HStack(spacing: 6) {
                IconButton(icon: "gobackward.5", label: "Back 5 seconds") { player.skip(-5) }
                IconButton(icon: player.isPlaying ? "pause.fill" : "play.fill",
                           label: player.isPlaying ? "Pause" : "Play",
                           size: 36, tint: Theme.accent, filled: player.isPlaying) { player.toggle() }
                IconButton(icon: "goforward.5", label: "Forward 5 seconds") { player.skip(5) }
                Spacer(minLength: 4)
                Text("\(clock(player.elapsed)) / \(clock(player.duration))")
                    .font(Theme.mono(11)).foregroundStyle(Theme.dim).monospacedDigit()
                SpeedMenu(player: player)
                IconButton(icon: "text.alignleft",
                           label: model.showsTranscript ? "Hide transcript" : "Show transcript",
                           tint: model.showsTranscript ? Theme.accent : Theme.text) {
                    model.showsTranscript.toggle()
                }
                IconButton(icon: "books.vertical.fill", label: "Library") { model.screen = .library }
            }
        }
        .padding(.horizontal, Theme.inset).padding(.vertical, 12)
        .background(Theme.raised)
        .overlay(alignment: .top) { Rectangle().fill(Theme.hairline).frame(height: 1) }
    }
}

struct SpeedMenu: View {
    let player: Player

    var body: some View {
        Menu(label(player.rate)) {
            ForEach([0.8, 1, 1.1, 1.2, 1.3, 1.5, 1.75, 2], id: \.self) { rate in
                Button(label(rate)) { player.rate = rate }
            }
        }
        .menuStyle(.button)
        .buttonStyle(.press)
        .menuIndicator(.hidden)
        .fixedSize()
        .font(Theme.mono(11))
        .foregroundStyle(Theme.accent)
        .accessibilityLabel("Speed")
    }

    private func label(_ rate: Double) -> String { "\(rate.formatted())×" }
}

/// Click or drag to seek.
struct WaveformView: View {
    let peaks: [Float]
    let player: Player

    var body: some View {
        let progress = player.duration > 0 ? player.elapsed / player.duration : 0
        GeometryReader { geometry in
            Canvas { context, size in
                guard !peaks.isEmpty else {
                    let rail = CGRect(x: 0, y: size.height / 2 - 1.5, width: size.width, height: 3)
                    context.fill(Path(rail), with: .color(Theme.rail))
                    context.fill(Path(rail.divided(atDistance: size.width * progress, from: .minXEdge).slice),
                                 with: .color(Theme.accent))
                    return
                }
                let step = size.width / Double(peaks.count)
                for (index, peak) in peaks.enumerated() {
                    let height = max(2, Double(peak) * size.height)
                    let bar = CGRect(x: Double(index) * step, y: (size.height - height) / 2,
                                     width: step * 0.55, height: height)
                    let played = Double(index) / Double(peaks.count) < progress
                    context.fill(Path(roundedRect: bar, cornerRadius: 1),
                                 with: .color(played ? Theme.accent : Theme.rail))
                }
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                player.seek(to: value.location.x / geometry.size.width * player.duration)
            })
        }
        .frame(height: 30)
        .accessibilityElement()
        .accessibilityLabel("Position")
        .accessibilityValue("\(clock(player.elapsed)) of \(clock(player.duration))")
        .accessibilityAdjustableAction { player.skip($0 == .increment ? 5 : -5) }
    }
}
