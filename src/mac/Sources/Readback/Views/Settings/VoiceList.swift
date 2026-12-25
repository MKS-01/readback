import SwiftUI

/// The voice for new reads, each with a sample to hear.
struct VoiceList: View {
    let model: AppModel
    /// Empty means the server's own voice.
    @AppStorage("newReadVoice") private var chosen = ""

    var body: some View {
        let preview = model.preview
        VStack(alignment: .leading, spacing: 2) {
            Text("Voice").foregroundStyle(Theme.dim).padding(.bottom, 4)
            if preview.voices.isEmpty {
                HStack {
                    Text("Start the server once to list them.").font(Theme.mono(11))
                        .foregroundStyle(Theme.dim)
                    Spacer()
                    if preview.loading != nil {
                        ProgressView().controlSize(.small)
                    } else {
                        TextButton("Start", action: preview.loadVoices)
                    }
                }
            }
            ForEach(preview.voices) { voice in
                row(voice.id, voice.label)
            }
            if let message = preview.message {
                Text(message).font(Theme.mono(11)).foregroundStyle(Theme.error).lineLimit(4)
            }
        }
    }

    private func row(_ id: String, _ label: String) -> some View {
        HStack(spacing: 8) {
            Button { chosen = chosen == id ? "" : id } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.accent)
                        .opacity(chosen == id ? 1 : 0)
                        .frame(width: 14)
                    Text(label).lineLimit(1)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 30)
                .contentShape(.rect)
            }
            .buttonStyle(.press)
            .accessibilityAddTraits(chosen == id ? .isSelected : [])
            if model.preview.loading == id {
                ProgressView().controlSize(.small).frame(width: 26, height: 26)
            } else {
                IconButton(icon: model.preview.playing == id ? "stop.fill" : "play.fill",
                           label: model.preview.playing == id ? "Stop the sample" : "Hear \(label)",
                           size: 26, tint: model.preview.playing == id ? Theme.accent : Theme.text) {
                    if model.player.isPlaying { model.player.toggle() }
                    model.preview.toggle(id)
                }
            }
        }
    }
}
