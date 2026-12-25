// What Baaz was started with: `Baaz [mode] [--name value] [--flag]`.
// A mode is the first argument unless it starts with `--`; value() reads the one after `--name`.

import Foundation

enum Arguments {
    static let all = Array(CommandLine.arguments.dropFirst())
    static var mode: String { all.first.flatMap { $0.hasPrefix("--") ? nil : $0 } ?? "app" }

    static func value(_ name: String) -> String? {
        guard let i = all.firstIndex(of: "--" + name), i + 1 < all.count else { return nil }
        return all[i + 1]
    }

    static func number(_ name: String, _ fallback: Double) -> Double {
        value(name).flatMap(Double.init) ?? fallback
    }

    static func has(_ name: String) -> Bool { all.contains("--" + name) }
}
