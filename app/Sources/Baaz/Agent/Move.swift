// One thing the agent did, in the words shown on the card.
// The same move twice in a row is counted, not repeated.

import Foundation

struct Move: Identifiable, Equatable {
    var id: Int
    let symbol: String
    var label: String
    var place = ""
    var count = 1

    func sameKind(as other: Move) -> Bool { label == other.label && place == other.place }
}
