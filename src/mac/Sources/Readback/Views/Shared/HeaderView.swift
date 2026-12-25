import SwiftUI

struct HeaderView: View {
    let model: AppModel

    var body: some View {
        HStack(spacing: 10) {
            Text("READ\(Text("BACK").foregroundStyle(Theme.accent))").font(Theme.wordmark)
            Spacer()
            if model.screen != .now {
                button("chevron.left", "Back to now playing") { model.screen = .now }
            }
            button("slider.horizontal.3", "Settings") {
                model.screen = model.screen == .settings ? .now : .settings
            }
        }
        .padding(.horizontal, Theme.inset)
        .padding(.vertical, 8)
        Rectangle().fill(Theme.hairline).frame(height: 1)
    }

    private func button(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).foregroundStyle(Theme.dim).frame(width: 24, height: 24)
                .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityLabel(label)
        .help(label)
    }
}
