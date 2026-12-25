// Small things the falcon does once, as kicks to its springs. The springs do the rest, so a
// gesture runs into whatever the falcon was already doing.

import Foundation

enum Gesture {
    /// The bar opens: a crouch, then up on its toes.
    case perk
    /// The bar folds away: the head goes down between the shoulders.
    case tuck
    /// Done: two nods.
    case nod
    /// It did not work out: a shake of the head.
    case shake
    /// A letter was typed: the least movement you can see.
    case peck
    /// It just did something for you.
    case strike

    typealias Kick = (after: Double, kick: (inout FalconBody) -> Void)

    var kicks: [Kick] {
        switch self {
        case .perk: [(0, { $0.height.speed -= 2.2 }), (0.1, { $0.height.speed += 4.6; $0.pitch.speed -= 210 })]
        case .tuck: [(0, { $0.height.speed -= 3; $0.pitch.speed += 190 })]
        case .nod: [(0.15, { $0.pitch.speed += 300 }), (0.47, { $0.pitch.speed += 230 })]
        case .shake: [(0.1, { $0.facing.speed -= 13 }), (0.32, { $0.facing.speed -= 11 }), (0.54, { $0.facing.speed -= 7 })]
        case .peck: [(0, { $0.pitch.speed += 34 })]
        case .strike: [(0, { $0.pitch.speed += 120; $0.height.speed -= 1.2 })]
        }
    }
}
