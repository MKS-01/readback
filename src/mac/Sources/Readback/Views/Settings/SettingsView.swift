import SwiftUI

struct SettingsView: View {
    let model: AppModel
    @AppStorage("glass") private var glass = 0.5
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var serverRunning = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Settings").foregroundStyle(Theme.dim)
                Spacer()
                ToolButtons(model: model)
            }
            .padding(.bottom, 14)
            VStack(alignment: .leading, spacing: 10) {
                Text("Glass")
                Slider(value: $glass, in: 0...1) { Text("Glass") }
                    .labelsHidden()
                    .tint(Theme.accent)
                    .disabled(reduceTransparency)
                HStack {
                    Text("Solid"); Spacer(); Text("Frosted"); Spacer(); Text("Clear")
                }
                .font(Theme.mono(11)).foregroundStyle(Theme.dim)
                Text(reduceTransparency ? "Solid while Reduce Transparency is on in macOS."
                     : "Solid when macOS Reduce Transparency is on.")
                    .font(Theme.mono(11)).foregroundStyle(Theme.dim)
            }
            .padding(.bottom, 16)

            row("Speed") { SpeedMenu(player: model.player) }
            row("Library folder") {
                Button(model.folder.lastPathComponent, action: model.chooseFolder)
                    .buttonStyle(.press).foregroundStyle(Theme.accent)
                    .help(model.folder.path(percentEncoded: false))
            }
            row(serverRunning ? "Server and models" : "Server off") {
                if serverRunning {
                    Button("Stop") {
                        ServerControl.stopAll()
                        serverRunning = ServerControl.isRunning
                    }
                    .buttonStyle(.press).foregroundStyle(Theme.accent)
                    .help("Frees the memory the models use")
                }
            }
            row("") {
                Button("Quit readback") { NSApp.terminate(nil) }
                    .buttonStyle(.press).foregroundStyle(Theme.accent)
            }
        }
        .padding(Theme.inset)
        .frame(maxHeight: .infinity, alignment: .top)
        .onAppear { serverRunning = ServerControl.isRunning }
        Text("Space play · ← → 5 s · ⌘← → read · ⌘F library · media keys")
            .font(Theme.mono(10)).foregroundStyle(Theme.dim)
            .padding(.bottom, 10)
    }

    private func row(_ name: String, @ViewBuilder value: () -> some View) -> some View {
        HStack {
            Text(name).foregroundStyle(Theme.dim)
            Spacer()
            value()
        }
        .padding(.vertical, 12)
        .overlay(alignment: .top) { Rectangle().fill(Theme.hairline).frame(height: 1) }
    }
}
