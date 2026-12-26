// Whether the tour has been shown on this Mac. It plays once, the first time Baaz is opened;
// `--tour` plays it again.

import Foundation

enum TourMemory {
    private static let key = "sawTour"

    /// True once, and whenever Baaz is started with `--tour`.
    static func isDue() -> Bool {
        let saw = UserDefaults.standard.bool(forKey: key)
        UserDefaults.standard.set(true, forKey: key)
        return !saw || Arguments.has("tour")
    }
}
