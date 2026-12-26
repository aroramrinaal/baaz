// Adapted from FlashCUA (Apache-2.0); changed for Baaz.
// The monotonic clock in milliseconds, for the pauses between events and the times sent up.
// mach_absolute_time only ever rises, so a step's timing never goes backwards when the wall clock moves.

import Foundation

enum Clock {
    private static let base: Double = { var t = mach_timebase_info(); mach_timebase_info(&t); return Double(t.numer) / Double(t.denom) / 1e6 }()
    static func ms() -> Double { Double(mach_absolute_time()) * base }
    static func ms(_ t: UInt64) -> Double { Double(t) * base }
}
