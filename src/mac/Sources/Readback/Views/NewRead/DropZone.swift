import SwiftUI

/// One row: paste a link, or drop one anywhere on the window. It keeps its
/// height in every state, so dragging doesn't make the panel jump.
struct DropZone: View {
    let model: AppModel

    var body: some View {
        Button(action: model.paste) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint ?? Theme.accent)
                    .frame(width: 16)
                Text(label)
                    .foregroundStyle(tint ?? Theme.dim)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(model.dragging ? Theme.accentWash : Theme.raised, in: .rect(cornerRadius: Theme.radius))
            .overlay {
                if let tint { RoundedRectangle(cornerRadius: Theme.radius).stroke(tint.opacity(0.7)) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .help("Paste a link, or drop a link, page photo or folder")
    }

    private var label: String {
        model.dragging ? "Release to read this" : model.job.notice ?? "Paste or drop a link"
    }

    private var icon: String {
        if model.dragging { "arrow.down" } else if model.job.notice != nil { "exclamationmark.circle" } else { "link" }
    }

    private var tint: Color? {
        if model.dragging { Theme.accent } else if model.job.notice != nil { Theme.error } else { nil }
    }
}
