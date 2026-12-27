// `Baaz page --app "Google Chrome"`: what the model would be told by read!, or by read!"words" with --about.
// --out writes it to a file. Like `Baaz controls` it is best started with `open Baaz.app --args page …`.

import AppKit

enum PageCommand {
    static func run() {
        let name = Arguments.value("app")?.lowercased() ?? "google chrome", done = DispatchSemaphore(value: 0)
        guard let app = NSWorkspace.shared.runningApplications.first(where: { $0.localizedName?.lowercased() == name }) else { fail("\(name) is not running") }
        Task.detached {
            _ = await Reach.shared.look(at: app)
            let start = Clock.ms()
            let text = await Reach.shared.ask { WebPage.inFront(of: app.processIdentifier).map { PageText.of($0) } }
            let words = text.map { ($0.isCut ? "(cut off) " : "") + $0.about(Arguments.value("about") ?? "") } ?? "no page"
            let all = String(format: "%.0f ms, %d lines\n", Clock.ms() - start, text?.blocks.count ?? 0) + words
            if let out = Arguments.value("out") { try? all.write(toFile: out, atomically: true, encoding: .utf8) } else { print(all) }
            Reach.shared.restNow()
            done.signal()
        }
        done.wait()
    }
}
