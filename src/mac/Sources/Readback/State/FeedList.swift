import Foundation
import Observation
import ReadbackKit

/// The newest posts from `reader.feeds`. The server crawls them, so the list
/// needs one running; it is only started when asked for.
@Observable
final class FeedList {
    enum State: Equatable {
        case off
        case noSites
        case loading(String)
        case loaded([FeedPick])
        case failed(String)
    }

    private(set) var state = State.off

    var picks: [FeedPick] { if case .loaded(let picks) = state { picks } else { [] } }

    func load(refresh: Bool = false, startingServer: Bool = false) async {
        if case .loading = state { return }
        let before = state
        do {
            var config = await ServerControl.config()
            if config == nil, startingServer {
                state = .loading("Starting the server…")
                config = try await ServerControl.connect()
            }
            guard let config else { return state = .off }
            guard config.feed_picks != 0 else { return state = .noSites }
            if picks.isEmpty || refresh { state = .loading("Checking your sites…") }
            var request = URLRequest(url: ServerControl.url(refresh ? "/api/feed?refresh=1" : "/api/feed"))
            request.timeoutInterval = 60
            let (data, _) = try await URLSession.shared.data(for: request)
            state = .loaded(try JSONDecoder().decode(Feed.self, from: data).items)
        } catch {
            // Leaving the screen cancels the load, which is not a failure.
            guard !Task.isCancelled else { return state = before }
            state = .failed((error as? ServerControl.Failure)?.message ?? "Check your connection, then try again.")
        }
    }

    #if DEBUG
    func preview(_ state: State) { self.state = state }
    #endif
}
