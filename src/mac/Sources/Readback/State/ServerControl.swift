import Foundation
import ReadbackKit

/// Stops readback servers, however they were started.
enum ServerControl {
    static var isRunning: Bool { !running().isEmpty }

    /// Blocks for up to a second, so it can finish while the app is quitting.
    static func stopAll() {
        let pids = running()
        // Uvicorn can hang on SIGTERM while a socket is open, hence the SIGKILL.
        pids.forEach { kill($0, SIGTERM) }
        var left = pids.isEmpty ? [] : running()
        var tries = 0
        while !left.isEmpty, tries < 10 {
            usleep(100_000)
            left = running()
            tries += 1
        }
        left.forEach { kill($0, SIGKILL) }
    }

    private static func running() -> [Int32] {
        let ps = Process()
        let output = Pipe()
        ps.executableURL = URL(filePath: "/bin/ps")
        ps.arguments = ["-axo", "pid=,command="]
        ps.standardOutput = output
        guard (try? ps.run()) != nil else { return [] }
        // Drain before waiting, or a long list fills the pipe and deadlocks.
        let data = output.fileHandleForReading.readDataToEndOfFile()
        ps.waitUntilExit()
        return serverPIDs(inProcessList: String(decoding: data, as: UTF8.self))
    }
}
