// What turns sound into words, as the voice sees it. The real one is Ear; the drill has a made-up one.

import Foundation

enum HearingEvent: Equatable {
    /// The words so far. They may be wrong, so they are shown, and only what is harmless is begun on them.
    case words(String)
    case final(String)
    case trouble(VoiceTrouble)
}

protocol Hearing: AnyObject {
    var onEvent: ((HearingEvent) -> Void)? { get set }
    /// Sound that comes before this, or before there is a connection, is kept and sent once there is one.
    func hear(_ pcm: Data)
    func open()
    /// That was all; the final words may come.
    func release()
    func close()
}
