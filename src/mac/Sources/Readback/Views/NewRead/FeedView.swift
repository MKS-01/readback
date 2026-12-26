import ReadbackKit
import SwiftUI

struct FeedView: View {
    let model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("New from your sites").font(Theme.mono(11)).foregroundStyle(Theme.dim)
                Spacer()
                if case .loaded = model.feed.state {
                    Button("Refresh") { Task { await model.feed.load(refresh: true) } }
                        .buttonStyle(.press).font(Theme.mono(11)).foregroundStyle(Theme.accent)
                }
                ToolButtons(model: model)
            }
            .padding(.horizontal, Theme.inset)
            .padding(.top, Theme.inset).padding(.bottom, 8)
            content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .task {
            if !CommandLine.arguments.contains("--snapshot") { await model.feed.load() }
        }
    }

    @ViewBuilder private var content: some View {
        switch model.feed.state {
        case .off:
            MessageView(icon: "power", title: "The server is off",
                        detail: "It checks your sites. Your library still plays.",
                        action: ("Start", { Task { await model.feed.load(startingServer: true) } }))
        case .noSites:
            MessageView(icon: "dot.radiowaves.up.forward", title: "No sites yet",
                        detail: "Add them under reader.feeds in config.yaml, then restart the server.")
        case .loading(let what):
            VStack(spacing: 10) {
                ProgressView().controlSize(.small)
                Text(what).font(Theme.mono(11)).foregroundStyle(Theme.dim)
            }
            .padding(.top, 40)
        case .loaded(let picks) where picks.isEmpty:
            MessageView(icon: "tray", title: "No new posts",
                        detail: "Nothing unread came back. If you are offline, try again later.",
                        action: ("Check again", { Task { await model.feed.load(refresh: true) } }))
        case .loaded(let picks):
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(picks.prefix(9).enumerated()), id: \.element.id) { index, pick in
                        row(pick, number: index + 1)
                    }
                }
            }
        case .failed(let message):
            MessageView(icon: "wifi.exclamationmark", title: "Could not get new posts", detail: message,
                        action: ("Try again", { Task { await model.feed.load(refresh: true, startingServer: true) } }))
        }
    }

    private func row(_ pick: FeedPick, number: Int) -> some View {
        Button { model.choose(pick) } label: {
            HStack(spacing: 10) {
                Text("\(number)").foregroundStyle(Theme.accent)
                VStack(alignment: .leading, spacing: 5) {
                    Text(pick.title).lineLimit(2).multilineTextAlignment(.leading)
                    Text(pick.source).font(Theme.mono(11)).foregroundStyle(Theme.dim)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Theme.inset)
            .padding(.vertical, 13)
            .overlay(alignment: .bottom) { Rectangle().fill(Theme.hairline).frame(height: 1) }
            .contentShape(.rect)
        }
        .buttonStyle(.press)
        .keyboardShortcut(KeyEquivalent(Character("\(number)")), modifiers: [])
    }
}
