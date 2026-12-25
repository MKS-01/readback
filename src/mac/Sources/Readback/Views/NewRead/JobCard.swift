import ReadbackKit
import SwiftUI

/// The new read's card: choose how, watch it being made, then play it.
struct JobCard: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch model.job.state {
            case .idle: EmptyView()
            case .choosing(let draft): choosing(draft)
            case .making(let draft, let phase, let fraction): making(draft, phase, fraction)
            case .ready(let read): ready(read)
            case .failed(let draft, let message): failed(draft, message)
            }
            if let notice = model.job.notice {
                Text(notice).font(Theme.mono(11)).foregroundStyle(Theme.error)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.raised, in: .rect(cornerRadius: Theme.radius))
        .overlay { RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.hairline) }
    }

    private func heading(_ draft: ReadJob.Draft) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(draft.title).font(Theme.mono(13)).lineLimit(2)
            Text(URL(string: draft.source)?.host() ?? draft.source)
                .font(Theme.mono(11)).foregroundStyle(Theme.dim)
                .lineLimit(1).truncationMode(.middle)
        }
    }

    @ViewBuilder private func choosing(_ draft: ReadJob.Draft) -> some View {
        heading(draft)
        HStack(spacing: 6) {
            ForEach(["summary", "full"], id: \.self) { mode in
                TextButton(mode.capitalized, primary: draft.mode == mode, fill: true) {
                    var changed = draft
                    changed.mode = mode
                    model.job.edit(changed)
                }
                .accessibilityAddTraits(draft.mode == mode ? .isSelected : [])
            }
        }
        HStack {
            Text("Voice").foregroundStyle(Theme.dim)
            Spacer()
            voiceMenu(draft)
        }
        .font(Theme.mono(11))
        HStack(spacing: 8) {
            Spacer()
            TextButton("Cancel", action: model.job.dismiss)
            TextButton("Read it", primary: true) { model.job.start(draft) }
                // Return in the search field must not start a read.
                .keyboardShortcut(model.searchFocused ? nil : .defaultAction)
        }
    }

    @ViewBuilder private func voiceMenu(_ draft: ReadJob.Draft) -> some View {
        let voices = model.job.voices
        if voices.isEmpty {
            Text(draft.voice ?? "default")
        } else {
            Menu(voices.first { $0.id == draft.voice }?.id ?? "default") {
                Button("Default") { pick(nil, for: draft) }
                ForEach(voices) { voice in
                    Button(voice.label) { pick(voice.id, for: draft) }
                }
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
    }

    private func pick(_ voice: String?, for draft: ReadJob.Draft) {
        var changed = draft
        changed.voice = voice
        model.job.edit(changed)
    }

    @ViewBuilder private func making(_ draft: ReadJob.Draft, _ phase: String, _ fraction: Double?) -> some View {
        Text(draft.title).font(Theme.mono(13)).lineLimit(2)
        HStack {
            Text(fraction.map { "\(phase) \(Int($0 * 100))%" } ?? phase).foregroundStyle(Theme.accent)
            Spacer()
            Button("Cancel", action: model.job.dismiss)
                .buttonStyle(.press).font(Theme.mono(11)).foregroundStyle(Theme.error)
        }
        ProgressView(value: fraction)
            .progressViewStyle(.linear).tint(Theme.accent)
    }

    private func ready(_ read: Read) -> some View {
        HStack(spacing: 10) {
            IconButton(icon: "play.fill", label: "Play the new read", size: 34, tint: Theme.accent) {
                model.play(read)
                model.job.dismiss()
                model.screen = .now
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(read.title).lineLimit(1)
                Text("New · \(clock(read.duration))").font(Theme.mono(11)).foregroundStyle(Theme.accent)
            }
            Spacer(minLength: 0)
            Button(action: model.job.dismiss) {
                Image(systemName: "xmark").foregroundStyle(Theme.dim).frame(width: 24, height: 24)
                    .contentShape(.rect)
            }
            .buttonStyle(.press)
            .accessibilityLabel("Dismiss")
        }
    }

    @ViewBuilder private func failed(_ draft: ReadJob.Draft?, _ message: String) -> some View {
        Label("Could not make that read", systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(Theme.error)
        Text(message).font(Theme.mono(11)).foregroundStyle(Theme.dim)
            .lineLimit(5).textSelection(.enabled)
        HStack(spacing: 8) {
            if let draft {
                TextButton("Try again", primary: true) { model.job.start(draft) }
            }
            TextButton("Dismiss", action: model.job.dismiss)
        }
    }
}
