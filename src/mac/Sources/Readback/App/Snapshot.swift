#if DEBUG
import SwiftUI

/// `Readback --snapshot <dir>` renders each screen to PNG and quits, so the
/// layout can be checked without clicking the menu bar.
enum Snapshot {
    static func runIfRequested() {
        let arguments = CommandLine.arguments
        guard let flag = arguments.firstIndex(of: "--snapshot"), flag + 1 < arguments.count else { return }
        let out = URL(filePath: arguments[flag + 1])
        Task {
            let empty = out.appending(path: "no-library")
            for (name, screen, folder) in [("now", AppModel.Screen.now, nil), ("library", .library, nil),
                                           ("settings", .settings, nil),
                                           ("now-late", .now, nil),
                                           ("transcript", .now, nil), ("missing", .now, empty)] {
                let model = AppModel(folder: folder)
                model.screen = screen
                model.showsTranscript = name == "transcript" || name == "now-late"
                await render(model, at: name == "now-late" ? 0.9 : 0.4, to: out.appending(path: "\(name).png"))
            }
            NSApp.terminate(nil)
        }
    }

    private static func render(_ model: AppModel, at position: Double, to url: URL) async {
        let size = Theme.windowSize
        let view = NSHostingView(rootView: RootView(model: model))
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size),
                              styleMask: .borderless, backing: .buffered, defer: false)
        // Glass is translucent; a black desktop stands behind it.
        window.backgroundColor = .black
        window.contentView = view
        // Part way in, so the transcript highlight and waveform show.
        model.player.seek(to: model.player.duration * position)
        try? await Task.sleep(for: .seconds(1))
        window.setContentSize(view.fittingSize)
        try? await Task.sleep(for: .milliseconds(300))
        guard let image = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
        NSColor.black.setFill()
        view.bounds.fill()
        NSGraphicsContext.current = nil
        view.cacheDisplay(in: view.bounds, to: image)
        try? image.representation(using: .png, properties: [:])?.write(to: url)
    }
}
#endif
