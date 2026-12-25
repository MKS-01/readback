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

/// A square control with an 8px radius; filled while it is the active one.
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
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(filled ? Theme.canvas : tint)
                .frame(width: size, height: size)
                .background(filled ? Theme.accent : .clear, in: .rect(cornerRadius: Theme.radius))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.radius)
                        .stroke(tint == Theme.accent ? Theme.accent : Theme.hairline)
                }
                .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityLabel(label)
        .help(label)
    }
}
