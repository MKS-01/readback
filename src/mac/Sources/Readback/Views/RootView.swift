import SwiftUI

struct RootView: View {
    let model: AppModel
    @AppStorage("glass") private var glass = 0.5
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        VStack(spacing: 0) {
            if showsIntake { intake }
            content.frame(maxWidth: .infinity, maxHeight: isCompact ? nil : .infinity)
                .overlay(alignment: .topTrailing) {
                    if isBare { ToolButtons(model: model).padding(Theme.inset) }
                }
        }
        .frame(width: Theme.windowSize.width, height: isCompact ? nil : Theme.windowSize.height)
        .fixedSize(horizontal: false, vertical: isCompact)
        .foregroundStyle(Theme.text)
        .font(Theme.mono(12))
        .background { backdrop }
        .background { shortcuts }
        .onAppear { model.reload() }
        .dropDestination(for: URL.self) { urls, _ in
            model.drop(urls)
            return true
        } isTargeted: { model.dragging = $0 }
    }

    /// Shown even with no library yet: the first read creates it.
    private var showsIntake: Bool {
        guard model.screen != .settings else { return false }
        return model.showsLinkRow || model.dragging || model.job.notice != nil || model.job.state != .idle
    }

    private var intake: some View {
        Group {
            if model.job.state == .idle || model.dragging {
                DropZone(model: model)
            } else {
                JobCard(model: model)
            }
        }
        .padding([.horizontal, .top], Theme.inset)
    }

    /// Now playing and settings fit their content; lists get the full window.
    private var isCompact: Bool {
        // Settings is as tall as its rows; a fixed height left a gap under them.
        model.screen == .settings || model.screen == .now && !model.showsTranscript && model.current != nil && !model.reads.isEmpty
    }

    /// Screens with no first line of their own get the buttons in a corner.
    private var isBare: Bool {
        guard model.screen != .settings, model.screen != .feed else { return false }
        if case .loaded(let reads) = model.library { return reads.isEmpty }
        return true
    }

    @ViewBuilder private var content: some View {
        if model.screen == .settings {
            SettingsView(model: model)
        } else if model.screen == .feed, case .loaded = model.library {
            FeedView(model: model)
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
                            detail: "Press + to make the first one.")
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
                Button("Paste a link") { model.paste() }.keyboardShortcut("v")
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
