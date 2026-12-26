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
            .padding(.bottom, 8)

            row("Glass") {
                Slider(value: $glass, in: 0...1) { Text("Glass, solid to clear") }
                    .labelsHidden()
                    .tint(Theme.accent)
                    .frame(width: 190)
                    .disabled(reduceTransparency)
                    .help("Solid to clear")
            }
            if reduceTransparency {
                Text("Solid while Reduce Transparency is on in macOS.")
                    .font(Theme.mono(11)).foregroundStyle(Theme.dim).padding(.bottom, 10)
            }
            row("Speed") { SpeedMenu(player: model.player) }
            VoiceList(model: model)
                .padding(.vertical, 12)
                .overlay(alignment: .top) { divider }
            row("Library folder") {
                Button(model.folder.lastPathComponent, action: model.chooseFolder)
                    .buttonStyle(.press).foregroundStyle(Theme.accent)
                    .help(model.folder.path(percentEncoded: false))
            }
            row("Server and models") {
                if serverRunning {
                    Button("Stop") {
                        ServerControl.stopAll()
                        serverRunning = ServerControl.isRunning
                    }
                    .buttonStyle(.press).foregroundStyle(Theme.accent)
                    .help("Frees the memory the models use")
                } else {
                    Text("Off").foregroundStyle(Theme.dim)
                }
            }
            keys
            Button { NSApp.terminate(nil) } label: {
                Text("Quit ReadBack").foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity, minHeight: 32)
                    .contentShape(.rect)
            }
            .buttonStyle(.press)
            .overlay(alignment: .top) { divider }
        }
        .padding(Theme.inset)
        .onAppear { serverRunning = ServerControl.isRunning }
        .onChange(of: model.preview.loading) { serverRunning = ServerControl.isRunning }
        .onDisappear { model.preview.stop() }
    }

    private var keys: some View {
        Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 6) {
            GridRow { key("space", "play"); key("⌘← ⌘→", "read") }
            GridRow { key("← →", "5 seconds"); key("⌘F", "search") }
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) { divider }
    }

    private func key(_ key: String, _ what: String) -> some View {
        HStack(spacing: 8) {
            Text(key).frame(width: 52, alignment: .leading)
            Text(what).foregroundStyle(Theme.dim).frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(Theme.mono(11))
    }

    private var divider: some View { Rectangle().fill(Theme.hairline).frame(height: 1) }

    private func row(_ name: String, @ViewBuilder value: () -> some View) -> some View {
        HStack {
            Text(name).foregroundStyle(Theme.dim)
            Spacer()
            value()
        }
        .frame(minHeight: 20)
        .padding(.vertical, 11)
        .overlay(alignment: .top) { divider }
    }
}
