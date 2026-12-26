// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// Sends our events to the app Baaz is working on, stamped with Hands.mark so that UserWatch passes over them.
// The waits between events go through here too, so every pause is timed the same way.

import AppKit

final class EventPoster {
    private let pid: pid_t?
    let src = CGEventSource(stateID: .hidSystemState)

    init(pid: pid_t?) { self.pid = pid; src?.localEventsSuppressionInterval = 0 }

    func post(_ e: CGEvent?) { guard let e else { return }; e.setIntegerValueField(.eventSourceUserData, value: Hands.mark); if let pid { e.postToPid(pid) } else { e.post(tap: .cghidEventTap) } }
    func gap(_ ms: Double) { usleep(UInt32(ms * 1000)) }
}
