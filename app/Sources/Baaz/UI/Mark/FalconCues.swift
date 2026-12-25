// What the falcon is told about Baaz, and which gestures a change in it calls for.

struct FalconCues: Equatable {
    enum Mood { case resting, watching, thinking, troubled }
    var mood = Mood.resting
    var open = false
    /// Whether it chases the pointer and glances about. The welcome screen turns this off
    /// after its greeting so the falcon settles in place.
    var curious = true
    var outcome: Run.Outcome?
    var steps = 0
    var letters = 0

    func gestures(since old: FalconCues) -> [Gesture] {
        var all: [Gesture] = []
        if open != old.open { all.append(open ? .perk : .tuck) }
        if outcome != old.outcome {
            if outcome == .done { all.append(.nod) }
            if outcome == .failed { all.append(.shake) }
        }
        if steps > old.steps { all.append(.strike) }
        if letters > old.letters { all.append(.peck) }
        return all
    }
}
