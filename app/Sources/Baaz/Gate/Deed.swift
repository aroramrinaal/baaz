// What a step of the model comes to, once it is known where it lands. Its words go to the brain, so
// typed text is never in them.

import Foundation

enum Deed: Equatable {
    /// Any press of a mouse button, by the name of its event.
    case press(String)
    /// Letting go over a place of what was picked up at another.
    case drop(from: Place)
    case key(Chord)
    /// Letters without a Return among them.
    case write

    var isReturn: Bool { if case .key(let chord) = self { chord.key == "return" } else { false } }

    func words(at place: Place) -> String {
        switch self {
        case .press(let name): (Self.presses[name] ?? "left click") + " on it"
        case .drop(let from): "drag \(Self.name(from.spot)) and drop it on \(Self.name(place.spot))"
        case .key(let chord): "press \(Narrator.keys(chord.keys))" + Self.focus(place.spot)
        case .write: "type letters" + Self.focus(place.spot)
        }
    }

    private static let presses = ["double": "double click", "triple": "triple click", "middle": "middle click", "mousedown": "press the mouse button"]

    private static func name(_ spot: Spot) -> String { spot.label.isEmpty ? "the \(spot.kind)" : "the \(spot.kind) “\(String(spot.label.prefix(80)))”" }

    private static func focus(_ spot: Spot) -> String {
        spot.isField ? " in this field" : spot.sort == .control ? " while it has the keyboard" : " with no text field in focus"
    }
}
