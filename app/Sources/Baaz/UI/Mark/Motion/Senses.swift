// What the falcon notices at one moment.

struct Senses {
    var mood = FalconCues.Mood.resting
    /// The bar is open and the falcon is part of a conversation, so it does not doze.
    var attending = false
}
