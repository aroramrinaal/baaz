// What the falcon notices at one moment.

import CoreGraphics

struct Senses {
    var mood = FalconCues.Mood.resting
    /// From the falcon to what caught its eye, in points with y down. Nil when nothing did.
    var quarry: CGVector?
    /// The bar is open and the falcon is part of a conversation, so it does not doze.
    var attending = false
}
