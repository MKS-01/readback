import Foundation
import ReadbackKit

/// Finds, starts and stops the readback server.
enum ServerControl {
    struct Failure: Error {
        let message: String
    }

    static var isRunning: Bool { !running().isEmpty }

    private static var port: Int {
        let saved = UserDefaults.standard.integer(forKey: "serverPort")
        return saved > 0 ? saved : 8000
    }

    static func url(_ path: String, scheme: String = "http") -> URL {
        URL(string: "\(scheme)://127.0.0.1:\(port)\(path)")!
    }

    /// The running server's settings, or nil when none answers.
    static func config() async -> ServerConfig? {
        var request = URLRequest(url: url("/api/config"))
        request.timeoutInterval = 1.5
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        guard let config = try? JSONDecoder().decode(ServerConfig.self, from: data) else { return nil }
        // Kept so the voices can be offered while the server is off.
        UserDefaults.standard.set(try? JSONEncoder().encode(config.voices_available), forKey: "voices")
        return config
    }

    static var knownVoices: [ServerConfig.Voice] {
        let data = UserDefaults.standard.data(forKey: "voices") ?? Data()
        return (try? JSONDecoder().decode([ServerConfig.Voice].self, from: data)) ?? []
    }

    private static var process: Process?
    private static let log = FileManager.default.temporaryDirectory.appending(path: "readback-server.log")

    /// Uses the server that is up, or starts one and waits for it.
    static func connect() async throws -> ServerConfig {
        if let config = await config() { return config }
        try Task.checkCancellation()
        var started: Process?
        if process?.isRunning != true {
            do {
                started = try launch()
                process = started
            } catch let failure as Failure {
                throw failure
            } catch {
                throw Failure(message: "Could not start the server. \(error.localizedDescription)")
            }
        }
        // Bounded by the clock: a server that hangs makes each poll slow.
        let deadline = ContinuousClock.now + .seconds(90)
        while ContinuousClock.now < deadline {
            do {
                try await Task.sleep(for: .milliseconds(500))
            } catch {
                started?.terminate()
                throw error
            }
            if let config = await config() { return config }
            if process?.isRunning != true {
                let text = (try? String(contentsOf: log, encoding: .utf8)) ?? ""
                throw Failure(message: "The server stopped while starting.\n\(startupError(inLog: text))")
            }
        }
        throw Failure(message: "The server did not answer within 90 seconds.")
    }

    private static func launch() throws -> Process {
        let defaults = UserDefaults.standard
        let repo = URL(filePath: Bundle.main.object(forInfoDictionaryKey: "RBRepoDir") as? String ?? "")
        let python = repo.appending(path: ".venv/bin/python3")
        guard FileManager.default.isExecutableFile(atPath: python.path(percentEncoded: false)) else {
            throw Failure(message: "Can’t find the readback server. Run scripts/setup.sh in the repo.")
        }
        let server = Process()
        server.executableURL = python
        server.arguments = ["-m", "readback", "--host", "127.0.0.1", "--port", String(port)]
        if let config = defaults.string(forKey: "serverConfig") { server.arguments? += ["--config", config] }
        server.currentDirectoryURL = repo
        // A file, not a pipe: nobody drains a pipe and the server would block.
        FileManager.default.createFile(atPath: log.path(percentEncoded: false), contents: nil)
        let output = try FileHandle(forWritingTo: log)
        server.standardOutput = output
        server.standardError = output
        try server.run()
        return server
    }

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
