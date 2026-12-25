import SwiftUI

/// The window's buttons. There is no title bar: each screen puts these on its
/// first line, so they cost no height.
struct ToolButtons: View {
    let model: AppModel

    var body: some View {
        HStack(spacing: 4) {
            if model.screen != .now {
                button("chevron.left", "Back to now playing") { model.screen = .now }
            }
            if model.job.state == .idle, model.screen != .settings {
                button(model.showsLinkRow ? "xmark" : "plus",
                       model.showsLinkRow ? "Close" : "New read") { model.showsLinkRow.toggle() }
            }
            if model.screen != .feed {
                button("dot.radiowaves.up.forward", "New from your sites") { model.screen = .feed }
            }
            button("slider.horizontal.3", "Settings") {
                model.screen = model.screen == .settings ? .now : .settings
            }
        }
        .font(.system(size: 13))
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
