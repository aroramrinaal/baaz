// Where the brain is, and how to start it when nobody has.
// --brain ws://127.0.0.1:PORT with BAAZ_BRAIN_TOKEN joins a running brain; otherwise it starts one
// from the brain folder and stops it on quit; stdin closing means a crashed app leaves nothing.

import Foundation

final class Brain {
    struct Endpoint {
        let url: URL; let token: String

        /// The plain HTTP address of another part of the brain, next to the live one.
        func address(of name: String) -> URL? {
            var parts = URLComponents(url: url.deletingLastPathComponent().appending(path: name), resolvingAgainstBaseURL: false)
            parts?.scheme = url.scheme == "wss" ? "https" : "http"
            return parts?.url
        }

        /// The WebSocket address of another part of the brain.
        func socket(of name: String) -> URL { url.deletingLastPathComponent().appending(path: name) }
    }

    struct Problem: Error, CustomStringConvertible { let description: String }

    static let shared = Brain()
    private var process: Process?
    private var endpoint: Endpoint?
    private var input: Pipe?
    private let lock = NSLock()
    private var launching: Task<Endpoint, Error>?

    func find() async throws -> Endpoint {
        if let given = Arguments.value("brain") {
            guard let base = URL(string: given), let token = ProcessInfo.processInfo.environment["BAAZ_BRAIN_TOKEN"], !token.isEmpty else {
                throw Problem(description: "--brain needs a ws:// address and BAAZ_BRAIN_TOKEN")
            }
            return Endpoint(url: base.appending(path: "v1/live"), token: token)
        }
        return try await started().value
    }

    /// Whoever asks while the brain is starting waits for that same start.
    private func started() -> Task<Endpoint, Error> {
        lock.lock(); defer { lock.unlock() }
        if let launching { return launching }
        let running = process?.isRunning == true ? endpoint : nil
        let task = Task {
            defer { hasStarted() }
            if let running { return running }
            return try await launch()
        }
        launching = task
        return task
    }

    private func hasStarted() {
        lock.lock(); defer { lock.unlock() }
        launching = nil
    }

    func stop() {
        process?.terminate()
        process = nil
        endpoint = nil
    }

    private func launch() async throws -> Endpoint {
        var environment = ProcessInfo.processInfo.environment
        guard let key = await SarvamKey.find() else {
            throw Problem(description: "Cannot find \(SarvamKey.name). Add it in the welcome window.")
        }
        environment[SarvamKey.name] = key
        guard let folder = BrainLocation.folder() else {
            throw Problem(description: "Cannot find the brain folder. Pass --brain-dir or set BAAZ_BRAIN_DIR.")
        }
        guard let command = BrainLocation.python(in: folder) else {
            throw Problem(description: "Cannot find Python for the brain. Run \"uv sync\" in \(folder.path).")
        }
        let token = UUID().uuidString
        environment["BAAZ_BRAIN_TOKEN"] = token

        let process = Process(), output = Pipe(), input = Pipe()
        process.executableURL = command.0
        process.arguments = command.1 + ["-m", "baaz_brain", "--exit-with-parent"]
        process.currentDirectoryURL = folder
        process.environment = environment
        process.standardOutput = output
        process.standardInput = input
        try process.run()
        self.process = process
        self.input = input

        let port = try await ReadyLine.port(from: output.fileHandleForReading)
        let endpoint = Endpoint(url: URL(string: "ws://127.0.0.1:\(port)/v1/live")!, token: token)
        self.endpoint = endpoint
        return endpoint
    }
}
