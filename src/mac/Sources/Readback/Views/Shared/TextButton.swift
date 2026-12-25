import SwiftUI

/// A labelled button with a hairline; the accent marks the one to press.
struct TextButton: View {
    let label: String
    var primary = false
    var fill = false
    let action: () -> Void

    init(_ label: String, primary: Bool = false, fill: Bool = false, action: @escaping () -> Void) {
        (self.label, self.primary, self.fill, self.action) = (label, primary, fill, action)
    }

    var body: some View {
        Button(action: action) {
            Text(label)
                .foregroundStyle(primary ? Theme.accent : Theme.text)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .frame(maxWidth: fill ? .infinity : nil)
                .background(primary ? Theme.accentWash : .clear, in: .rect(cornerRadius: Theme.radius))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.radius).stroke(primary ? Theme.accent : Theme.hairline)
                }
                .contentShape(.rect)
        }
        .buttonStyle(.press)
    }
}
