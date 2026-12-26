// A scene is a short play: moments in order, each held for a while, and then from the top again.
// What is on the stage follows from the moment alone, so a scene can be held on any one of them.

import SwiftUI

protocol SceneBeat: CaseIterable, Comparable {
    /// Seconds until the next one.
    var lasts: Double { get }
    /// The one that is held when less motion is asked for.
    static var still: Self { get }
}

extension View {
    /// Plays the beats over and over for as long as the view is there. `--beat 3` holds the third, for pictures.
    func plays<Beat: SceneBeat>(_ beat: Binding<Beat>) -> some View { modifier(Playing(beat: beat)) }
}

private struct Playing<Beat: SceneBeat>: ViewModifier {
    @Binding var beat: Beat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.environment(\.isHeldStill, held != nil).task(id: reduceMotion) {
            if let held { beat = held; return }
            while !Task.isCancelled {
                for next in Beat.allCases {
                    beat = next
                    guard (try? await Task.sleep(for: .seconds(next.lasts))) != nil else { return }
                }
            }
        }
    }

    private var held: Beat? {
        let asked = Arguments.value("beat").flatMap(Int.init).flatMap { Array(Beat.allCases).dropFirst($0 - 1).first }
        return asked ?? (reduceMotion ? .still : nil)
    }
}

extension EnvironmentValues {
    /// Whether the scene around is held on one beat. What would type itself out is then there at once.
    var isHeldStill: Bool {
        get { self[HeldStill.self] }
        set { self[HeldStill.self] = newValue }
    }
}

private struct HeldStill: EnvironmentKey {
    static let defaultValue = false
}
