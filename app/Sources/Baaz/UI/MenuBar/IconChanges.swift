// Watches Baaz and the app in front, and hands every change to the icon's pace.

import Combine
import Foundation

@MainActor final class IconChanges {
    let pace = IconPace()
    private let model: Model
    private var watching: Set<AnyCancellable> = []
    private var outcome: Run.Outcome?

    init(_ model: Model) {
        self.model = model
        // Both tell it just before they change.
        model.objectWillChange.merge(with: FrontApp.shared.objectWillChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.look() } }
            .store(in: &watching)
    }

    private func look() {
        let ended = model.run?.outcome
        defer { outcome = ended }
        pace.take(.of(model, in: FrontApp.shared.name), end: ended == outcome ? nil : Self.sign(of: ended))
    }

    /// Of what the user stopped nothing is said: they know.
    private static func sign(of outcome: Run.Outcome?) -> IconMood? {
        switch outcome {
        case .done: .done
        case .failed: .failed
        case .stopped, nil: nil
        }
    }
}
