import ReadbackKit
import SwiftUI

struct LibraryView: View {
    @Bindable var model: AppModel
    @FocusState private var searching: Bool

    var body: some View {
        let matches = model.reads.matching(model.query)
        VStack(spacing: 0) {
            search
            if let error = model.deleteError {
                Text(error).font(Theme.mono(11)).foregroundStyle(Theme.error).padding(.bottom, 8)
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(matches) { read in
                        LibraryRow(read: read, isCurrent: read == model.current,
                                   isPlaying: model.player.isPlaying,
                                   play: { model.play(read) }, delete: { model.delete(read) })
                    }
                }
                if matches.isEmpty {
                    Text("Nothing matches “\(model.query)”.").foregroundStyle(Theme.dim).padding(24)
                }
            }
            .frame(maxHeight: .infinity)
            if let current = model.current { MiniPlayer(model: model, read: current) }
        }
        .onChange(of: searching) { _, focused in model.searchFocused = focused }
        .onChange(of: model.wantsSearch, initial: true) { _, wanted in
            // macOS focuses the first field by itself; only ⌘F should.
            Task {
                if wanted { searching = true } else if !model.searchFocused { searching = false }
                model.wantsSearch = false
            }
        }
        .onDisappear { model.searchFocused = false }
    }

    private var search: some View {
        HStack(spacing: 8) {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.dim)
            TextField("Search \(model.reads.count) reads", text: $model.query).textFieldStyle(.plain).focused($searching)
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(Theme.raised, in: .rect(cornerRadius: Theme.radius))
        .overlay { RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.hairline) }
        ToolButtons(model: model)
        }
        .padding([.horizontal, .top], Theme.inset).padding(.bottom, 12)
    }
}
