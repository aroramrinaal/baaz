// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// What the RIL reader hands out: an event's name with its arguments and held keys,
// typed text as it arrives, and the name of an event that was broken off.

import Foundation

enum Step: Equatable {
    case event(String, [String], [String])
    case text(String)
    case bad(String)
}
