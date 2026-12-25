import SwiftUI

struct RootView: View {
    let model: AppModel
    @AppStorage("glass") private var glass = 0.5
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        VStack(spacing: 0) {
            HeaderView(model: model)
            content.frame(maxWidth: .infinity, maxHeight: isCompact ? nil : .infinity)
        }
        .frame(width: Theme.windowSize.width, height: isCompact ? nil : Theme.windowSize.height)
        .fixedSize(horizontal: false, vertical: isCompact)
        .foregroundStyle(Theme.text)
        .font(Theme.mono(12))
        .background { backdrop }
        .background { shortcuts }
        .onAppear { model.reload() }
    }

    /// Now playing is a small panel; everything else gets the full window.
    private var isCompact: Bool {
        model.screen == .now && !model.showsTranscript && model.current != nil && !model.reads.isEmpty
    }

    @ViewBuilder private var content: some View {
        if model.screen == .settings {
            SettingsView(model: model)
        } else {
            switch model.library {
            case .missing:
                MessageView(icon: "books.vertical.fill", title: "Can’t find your library",
                            detail: "Choose the readback-audio-db folder.",
                            action: ("Choose folder", model.chooseFolder))
            case .unreadable(let reason):
                MessageView(icon: "books.vertical.fill", title: "Could not read your library",
                            detail: reason, action: ("Choose folder", model.chooseFolder))
            case .loaded(let reads) where reads.isEmpty:
                MessageView(icon: "waveform", title: "No reads yet",
                            detail: "Make the first one with readback-cli.")
            case .loaded:
                if model.screen == .library {
                    LibraryView(model: model)
                } else {
                    NowPlayingView(model: model)
                }
            }
        }
    }

    /// Window-wide keys. Those a text field needs are off while searching.
    private var shortcuts: some View {
        Group {
            Group {
                Button("Play or pause") { model.player.toggle() }.keyboardShortcut(.space, modifiers: [])
                Button("Back 5 seconds") { model.player.skip(-5) }.keyboardShortcut(.leftArrow, modifiers: [])
                Button("Forward 5 seconds") { model.player.skip(5) }.keyboardShortcut(.rightArrow, modifiers: [])
                Button("Next read") { model.playNext() }.keyboardShortcut(.rightArrow)
                Button("Previous read") { model.playPrevious() }.keyboardShortcut(.leftArrow)
            }
            .disabled(model.searchFocused)
            Button("Search") {
                model.wantsSearch = true
                model.screen = .library
            }
            .keyboardShortcut("f")
            Button("Settings") { model.screen = .settings }.keyboardShortcut(",")
            Button("Quit") { NSApp.terminate(nil) }.keyboardShortcut("q")
        }
        .opacity(0)
        .accessibilityHidden(true)
    }

    private var backdrop: some View {
        let opacity = reduceTransparency ? 1 : Theme.canvasOpacity(glass: glass)
        return Theme.canvas.opacity(opacity)
            .overlay(alignment: .top) {
                LinearGradient(colors: [Theme.sheen, .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 90)
                    .opacity(reduceTransparency ? 0 : min(1, glass * 2))
            }
            .overlay(alignment: .top) {
                Theme.topEdge.frame(height: 1).opacity(reduceTransparency ? 0 : 1)
            }
    }
}
