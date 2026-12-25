import SwiftUI

@main
struct ReadbackApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model: AppModel

    init() {
        let model = AppModel()
        model.connectMediaKeys()
        _model = State(initialValue: model)
    }

    var body: some Scene {
        MenuBarExtra {
            RootView(model: model)
        } label: {
            MenuBarLabel(model: model)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .darkAqua)
        #if DEBUG
        Snapshot.runIfRequested()
        #endif
    }

    func applicationWillTerminate(_ notification: Notification) {
        // A snapshot run must not end a server someone is using.
        if !CommandLine.arguments.contains("--snapshot") { ServerControl.stopAll() }
    }
}
