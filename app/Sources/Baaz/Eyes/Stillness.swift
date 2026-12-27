// Whether the screen has changed since the last action, and whether it is still changing. With this the
// brain knows when to look, and the model does not spend turn after turn on waiting.

import CoreVideo

struct Stillness {
    private static let side = 64
    /// The clock and the icons at the right end of the menu bar move by themselves, Baaz's own among them.
    private static func isOfItself(_ part: Int) -> Bool { part / side < 2 && part % side >= side / 2 }
    private var newest: [Int] = [], before: [Int] = []

    private(set) var isMoving = false
    var hasChanged: Bool { Self.differing(newest, before) > 0 }
    /// When something last moved, when anything at all last changed, and since when it has not come to rest.
    private(set) var movedAt = 0.0, changedAt = 0.0, restlessSince = 0.0

    /// Everything from here on is compared with the picture before the action.
    mutating func acted() { before = newest }

    mutating func take(_ picture: CVPixelBuffer?) {
        guard let picture else { return }
        let now = Self.shades(of: picture)
        // A caret that blinks touches one to three of the 4096 parts.
        let differing = Self.differing(now, newest), time = Clock.ms()
        isMoving = differing > 4
        if differing > 0 { changedAt = time }
        if isMoving {
            if time - movedAt > 300 { restlessSince = time }
            movedAt = time
        }
        newest = now
        if before.isEmpty { before = now }
    }

    private static func differing(_ one: [Int], _ other: [Int]) -> Int {
        guard one.count == other.count else { return one.isEmpty || other.isEmpty ? 0 : one.count }
        return one.indices.reduce(0) { $0 + (abs(one[$1] - other[$1]) > 3 && !isOfItself($1) ? 1 : 0) }
    }

    /// The mean green of each part of the picture, from every second point both ways.
    private static func shades(of picture: CVPixelBuffer) -> [Int] {
        CVPixelBufferLockBaseAddress(picture, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(picture, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(picture)?.assumingMemoryBound(to: UInt8.self) else { return [] }
        let row = CVPixelBufferGetBytesPerRow(picture), wide = CVPixelBufferGetWidth(picture) / side, high = CVPixelBufferGetHeight(picture) / side
        guard wide > 3, high > 3 else { return [] }
        var all: [Int] = []
        all.reserveCapacity(side * side)
        for y in 0..<side {
            for x in 0..<side {
                var sum = 0, count = 0
                for line in stride(from: y * high, to: (y + 1) * high, by: 2) {
                    for point in stride(from: x * wide, to: (x + 1) * wide, by: 2) { sum += Int(base[line * row + point * 4 + 1]); count += 1 }
                }
                all.append(sum / count)
            }
        }
        return all
    }
}
