import SwiftUI

struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(Theme.press, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressStyle {
    static var press: PressStyle { PressStyle() }
}

/// A bare icon in a square hit area; filled while it is the active one.
struct IconButton: View {
    let icon: String
    let label: String
    var size: CGFloat = 30
    var tint = Theme.text
    var filled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.46, weight: .medium))
                .foregroundStyle(filled ? Theme.canvas : tint)
                .frame(width: size, height: size)
                .background(filled ? Theme.accent : .clear, in: .rect(cornerRadius: Theme.radius))
                .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityLabel(label)
        .help(label)
    }
}
