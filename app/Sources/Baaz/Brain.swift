import Foundation

/// Where the brain is, and how to start it when nobody has.
///
/// With `--brain ws://127.0.0.1:PORT` (and BAAZ_BRAIN_TOKEN set) Baaz joins a brain that is already
/// running. Otherwise it starts one from the brain folder and stops it when Baaz quits.
final class Brain {
    struct Endpoint { let url: URL; let token: String }

    struct Problem: Error, CustomStringConvertible { let description: String }

    static let shared = Brain()
    private var process: Process?
    private var endpoint: Endpoint?
    private var input: Pipe?   // the brain stops when this closes, so a crashed app leaves nothing running

    func find() async throws -> Endpoint {
        if let given = Arguments.value("brain") {
            guard let base = URL(string: given), let token = ProcessInfo.processInfo.environment["BAAZ_BRAIN_TOKEN"], !token.isEmpty else {
                throw Problem(description: "--brain needs a ws:// address and BAAZ_BRAIN_TOKEN")
            }
            return Endpoint(url: base.appending(path: "v1/live"), token: token)
        }
        if let endpoint, process?.isRunning == true { return endpoint }
        return try await launch()
    }

    func stop() {
        process?.terminate()
        process = nil
        endpoint = nil
    }

    private func launch() async throws -> Endpoint {
        var environment = ProcessInfo.processInfo.environment
        guard environment["SARVAM_API_KEY"]?.isEmpty == false else {
            throw Problem(description: "SARVAM_API_KEY is not set. Start Baaz from a terminal that has it.")
        }
        guard let folder = Brain.folder() else {
            throw Problem(description: "Cannot find the brain folder. Pass --brain-dir or set BAAZ_BRAIN_DIR.")
        }
        guard let command = Brain.python(in: folder) else {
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

        let port = try await Brain.readyPort(from: output.fileHandleForReading)
        let endpoint = Endpoint(url: URL(string: "ws://127.0.0.1:\(port)/v1/live")!, token: token)
        self.endpoint = endpoint
        return endpoint
    }

    /// The brain prints one line on stdout when it listens: {"type": "ready", "port": N}.
    private static func readyPort(from handle: FileHandle) async throws -> Int {
        try await withCheckedThrowingContinuation { continuation in
            let line = ReadyLine { result in
                handle.readabilityHandler = nil
                continuation.resume(with: result)
            }
            handle.readabilityHandler = { line.take($0.availableData) }
            DispatchQueue.global().asyncAfter(deadline: .now() + 20) {
                line.answer(.failure(Problem(description: "The brain took too long to start")))
            }
        }
    }

    /// Collects the brain's output up to its first line, and answers once.
    private final class ReadyLine: @unchecked Sendable {
        private let lock = NSLock()
        private var buffer = Data(), answered = false
        private let done: (Result<Int, Error>) -> Void
        init(done: @escaping (Result<Int, Error>) -> Void) { self.done = done }

        func take(_ data: Data) {
            if data.isEmpty {
                answer(.failure(Problem(description: "The brain stopped before it was ready. Run it by hand to see why.")))
                return
            }
            lock.lock()
            buffer.append(data)
            let line = buffer.firstIndex(of: 10).map { buffer[..<$0] }
            lock.unlock()
            guard let line else { return }
            if let ready = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any], let port = ready["port"] as? Int {
                answer(.success(port))
            } else {
                answer(.failure(Problem(description: "The brain did not say which port it uses")))
            }
        }

        func answer(_ result: Result<Int, Error>) {
            lock.lock()
            let first = !answered
            answered = true
            lock.unlock()
            if first { done(result) }
        }
    }

    /// --brain-dir, BAAZ_BRAIN_DIR, or the "brain" folder beside "app" in the checkout this binary was built in.
    private static func folder() -> URL? {
        let files = FileManager.default
        func usable(_ url: URL) -> Bool { files.fileExists(atPath: url.appending(path: "baaz_brain/__main__.py").path) }
        for given in [Arguments.value("brain-dir"), ProcessInfo.processInfo.environment["BAAZ_BRAIN_DIR"]] {
            if let given { let url = URL(fileURLWithPath: given); return usable(url) ? url : nil }
        }
        var at = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath().deletingLastPathComponent()
        for _ in 0..<8 {
            let candidate = at.appending(path: "brain")
            if usable(candidate) { return candidate }
            at = at.deletingLastPathComponent()
        }
        return nil
    }

    /// The brain's own virtual environment if it has one, else uv, which makes it.
    private static func python(in folder: URL) -> (URL, [String])? {
        let files = FileManager.default
        let own = folder.appending(path: ".venv/bin/python")
        if files.isExecutableFile(atPath: own.path) { return (own, []) }
        let home = files.homeDirectoryForCurrentUser.path
        for path in ["\(home)/.local/bin/uv", "/opt/homebrew/bin/uv", "/usr/local/bin/uv"] where files.isExecutableFile(atPath: path) {
            return (URL(fileURLWithPath: path), ["run", "python"])
        }
        return nil
    }
}
