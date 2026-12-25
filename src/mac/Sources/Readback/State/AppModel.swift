import AppKit
import Observation
import ReadbackKit

@Observable
final class AppModel {
    enum Library: Equatable {
        case loaded([Read])
        case missing
        case unreadable(String)
    }

    enum Screen { case now, library, feed, settings }

    private(set) var library = Library.loaded([])
    private(set) var current: Read?
    private(set) var peaks: [Float] = []
    private(set) var playbackError: String?
    private(set) var folder: URL
    var screen = Screen.now
    var showsTranscript = false
    var query = ""
    /// While true, the keys belong to the search field.
    var searchFocused = false
    /// Set by ⌘F.
    var wantsSearch = false
    /// True while a link is being dragged over the window.
    var dragging = false
    /// The link row stays out of the way until + is pressed.
    var showsLinkRow = false
    let player = Player()
    let job = ReadJob()
    let feed = FeedList()
    let preview = VoicePreview()
    private let mediaKeys = MediaKeys()
    @ObservationIgnored private var peaksTask: Task<Void, Never>?

    /// The read before the current one, so newer.
    var previous: Read? {
        guard let current, let index = reads.firstIndex(of: current), index > 0 else { return nil }
        return reads[index - 1]
    }

    func playNext() { if let next { play(next) } }
    func playPrevious() { if let previous { play(previous) } }

    /// Call once, on the model the app shows.
    func connectMediaKeys() {
        mediaKeys.connect(to: self)
        player.onChange = { [weak self] in
            guard let self else { return }
            mediaKeys.show(current, player: player)
        }
    }

    func delete(_ read: Read) {
        if read == current { player.unload() }
        do {
            try LibraryStore(folder: folder).delete(read)
            deleteError = nil
        } catch {
            deleteError = "Could not delete all of it. Check the library folder."
        }
        reload()
    }

    private(set) var deleteError: String?

    var reads: [Read] {
        if case .loaded(let reads) = library { reads } else { [] }
    }

    /// The read after the current one, newest first.
    var next: Read? {
        guard let current, let index = reads.firstIndex(of: current),
              index + 1 < reads.count else { return nil }
        return reads[index + 1]
    }

    init(folder: URL? = nil) {
        let saved = UserDefaults.standard.string(forKey: "libraryFolder")
        let bundled = Bundle.main.object(forInfoDictionaryKey: "RBLibraryDir") as? String
        self.folder = folder ?? URL(filePath: saved ?? bundled ?? "")
        reload()
        job.offered = { [weak self] in self?.showsLinkRow = false }
        job.finished = { [weak self] file in
            guard let self else { return nil }
            reload()
            // A finished pick retires from the list.
            Task { await feed.load() }
            return reads.first { $0.audioURL.lastPathComponent == file }
        }
    }

    func paste() {
        let board = NSPasteboard.general
        if let url = (board.readObjects(forClasses: [NSURL.self]) as? [URL])?.first, url.isFileURL {
            offer(LinkInput.source(from: url))
        } else {
            offer(board.string(forType: .string).flatMap { LinkInput.source(from: $0) })
        }
    }

    func drop(_ urls: [URL]) {
        offer(urls.first.flatMap { LinkInput.source(from: $0) })
    }

    private func offer(_ source: String?) {
        job.offer(source)
        // Settings has no room for the card.
        if screen == .settings { screen = .now }
    }

    /// Picks are a briefing list, so they read as summaries, like the CLI's.
    func choose(_ pick: FeedPick) {
        job.offer(pick.url, title: pick.title, mode: "summary")
    }

    func reload() {
        do {
            library = .loaded(try LibraryStore(folder: folder).reads())
        } catch {
            switch error {
            case .missing: library = .missing
            case .unreadable(let reason): library = .unreadable(reason)
            }
        }
        let kept = reads.selection(keeping: current?.id)
        if let kept {
            if kept != current || playbackError != nil {
                select(kept)
            }
        } else {
            // Nothing left to show, so nothing should keep playing.
            player.unload()
            current = nil
            peaks = []
            playbackError = nil
            mediaKeys.show(nil, player: player)
        }
    }

    func select(_ read: Read) {
        current = read
        peaks = []
        let loaded = player.load(read.audioURL)
        playbackError = loaded ? nil : "Audio file missing. Make this read again."
        peaksTask?.cancel()
        peaksTask = Task {
            let bars = await Self.loadPeaks(read.audioURL)
            if current == read, !Task.isCancelled { peaks = bars }
        }
    }

    func play(_ read: Read) {
        if current != read || playbackError != nil { select(read) }
        player.play()
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.message = "Choose the readback-audio-db folder."
        NSApp.activate()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        UserDefaults.standard.set(url.path(percentEncoded: false), forKey: "libraryFolder")
        folder = url
        player.unload()
        current = nil
        reload()
    }

    @concurrent nonisolated private static func loadPeaks(_ url: URL) async -> [Float] {
        waveform(of: url, bars: 60)
    }
}
