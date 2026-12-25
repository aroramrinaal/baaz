// Small things the falcon does once, as kicks to its springs. The springs do the rest, so a
// gesture runs into whatever the falcon was already doing.

import Foundation

enum Gesture {
    /// The bar opens: a crouch, then up on its toes.
    case perk
    /// The bar folds away: the head goes down between the shoulders.
    case tuck
    /// Done: one nod.
    case nod
    /// It did not work out: the head sinks, and comes back up.
    case sag
    /// Once in a while, for no reason: a small dip of the beak.
    case peck

    typealias Kick = (after: Double, kick: (inout FalconBody) -> Void)

    var kicks: [Kick] {
        switch self {
        case .perk: [(0, { $0.height.speed -= 2.2 }), (0.1, { $0.height.speed += 4.6 })]
        case .tuck: [(0, { $0.height.speed -= 3 })]
        case .nod: [(0.15, { $0.pitch.speed += 280 })]
        case .sag: [(0.1, { $0.pitch.speed += 260; $0.height.speed -= 2.4 })]
        case .peck: [(0, { $0.pitch.speed += 170 })]
        }
    }
}
