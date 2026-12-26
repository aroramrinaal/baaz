// `Baaz rules "Safari kholo" …`: print how each sentence would be understood, and do nothing.
// `Baaz rules --check FILE` compares a list of "sentence => meaning" lines, using a fixed set of apps
// so that the result is the same on every Mac. "model" means the rules leave the sentence alone.

import Foundation

enum RulesCommand {
    static func run() {
        if let file = Arguments.value("check") { check(file); return }
        let sentences = Arguments.all.dropFirst().filter { !$0.hasPrefix("--") }
        guard !sentences.isEmpty else { fail("Baaz rules \"sentence\" … | Baaz rules --check FILE") }
        let reader = RuleReader(apps: AppScan.run())
        for sentence in sentences {
            let reading = reader.read(sentence)
            print("\(sentence)\n  → \(words(reading))" + (reading.map { "  [\($0.tongue.rawValue)]" } ?? ""))
        }
    }

    private static func check(_ file: String) {
        guard let text = try? String(contentsOfFile: file, encoding: .utf8) else { fail("Cannot read \(file)") }
        let reader = RuleReader(apps: SampleApps.index)
        var right = 0, wrong = 0
        for line in text.split(separator: "\n") where !line.hasPrefix("#") {
            guard let arrow = line.range(of: " => ", options: .backwards) else { fail("No “ => ” in: \(line)") }
            let sentence = String(line[..<arrow.lowerBound]), wanted = line[arrow.upperBound...].trimmingCharacters(in: .whitespaces)
            let got = words(reader.read(sentence))
            if got == wanted { right += 1; if Arguments.has("all") { print("ok     \(sentence)  →  \(got)") } } else {
                wrong += 1
                print("WRONG  \(sentence)\n         wanted \(wanted)\n         got    \(got)")
            }
        }
        print("\(right) right, \(wrong) wrong")
        if wrong > 0 { exit(1) }
    }

    private static func words(_ reading: Reading?) -> String {
        reading.map { $0.parts.map { "\($0.command)" }.joined(separator: "; ") } ?? "model"
    }
}
