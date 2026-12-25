import SwiftUI

/// An empty or broken state: what is missing, what to do, one button at most.
struct MessageView: View {
    let icon: String
    let title: String
    let detail: String
    var action: (label: String, run: () -> Void)?

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 24)).foregroundStyle(Theme.dim)
            Text(title).font(Theme.mono(13))
            Text(detail).font(Theme.mono(11)).foregroundStyle(Theme.dim)
            if let action {
                Button(action: action.run) {
                    Text(action.label)
                        .foregroundStyle(Theme.accent)
                        .padding(.horizontal, 14).padding(.vertical, 7)
                        .overlay { RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.accent) }
                }
                .buttonStyle(.press)
                .padding(.top, 4)
            }
        }
        .multilineTextAlignment(.center)
        .padding(24)
    }
}
