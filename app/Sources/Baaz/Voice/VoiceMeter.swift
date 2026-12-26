// How loud the voice is now, from 0 to 1. By itself, so that only the wing is drawn again for it.

import Foundation

@MainActor final class VoiceMeter: ObservableObject {
    @Published private(set) var level = 0.0

    func show(_ new: Double) { if abs(new - level) > 0.015 || (new == 0 && level != 0) { level = new } }
}
