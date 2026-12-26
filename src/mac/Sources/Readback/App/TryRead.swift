#if DEBUG
import AppKit
import ReadbackKit

/// `Readback --try-read <link> [-mode full]` makes one read through the same
/// code as the UI, printing each state. Point it at a throwaway server with
/// `-serverPort` and `-serverConfig`.
enum TryRead {
    static func runIfRequested() {
        let arguments = CommandLine.arguments
        guard let flag = arguments.firstIndex(of: "--try-read"), flag + 1 < arguments.count else { return }
        let folder = UserDefaults.standard.string(forKey: "tryFolder").map { URL(filePath: $0) }
        let model = AppModel(folder: folder)
        model.job.offer(LinkInput.source(from: arguments[flag + 1]),
                        mode: UserDefaults.standard.string(forKey: "tryMode"))
        guard case .choosing(let draft) = model.job.state else {
            print("refused:", model.job.notice ?? "")
            exit(1)
        }
        model.job.start(draft)
        Task {
            var last = ""
            while true {
                let now = describe(model.job.state)
                if now != last { print(now); fflush(stdout) }
                last = now
                if case .ready = model.job.state { exit(0) }
                if case .failed = model.job.state { exit(2) }
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    private static func describe(_ state: ReadJob.State) -> String {
        switch state {
        case .idle: "idle"
        case .choosing: "choosing"
        case .making(_, let phase, let fraction): "making: \(phase) \(fraction.map { "\(Int($0 * 100))%" } ?? "")"
        case .ready(let read): "ready: \(read.title) · \(clock(read.duration))"
        case .failed(_, let message): "failed: \(message)"
        }
    }
}
#endif
