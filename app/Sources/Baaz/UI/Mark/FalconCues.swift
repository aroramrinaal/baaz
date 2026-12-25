// What the falcon is told about Baaz, and which gestures a change in it calls for.

struct FalconCues: Equatable {
    enum Mood { case resting, watching, thinking, troubled }
    var mood = Mood.resting
    var open = false
    /// Whether it follows the pointer and glances about. Only the welcome screen's greeting
    /// asks for this; in the bar the falcon always faces right.
    var curious = false
    var outcome: Run.Outcome?
    var steps = 0
    var letters = 0

    func gestures(since old: FalconCues) -> [Gesture] {
        var all: [Gesture] = []
        if open != old.open { all.append(open ? .perk : .tuck) }
        if outcome != old.outcome {
            if outcome == .done { all.append(.nod) }
            if outcome == .failed { all.append(.sag) }
        }
        if steps > old.steps { all.append(.strike) }
        if letters > old.letters { all.append(.peck) }
        return all
    }
}
