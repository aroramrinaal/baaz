// Where a voice comes from: the microphone, or a recording when there is none to test with.
// Sound is 16 kHz mono 16-bit PCM, in pieces, on a queue of the source's own.

import Foundation

protocol SoundSource: AnyObject {
    func start(_ take: @escaping (Data) -> Void, trouble: @escaping (VoiceTrouble) -> Void)
    /// Once this returns, no more pieces are given.
    func stop()
}
