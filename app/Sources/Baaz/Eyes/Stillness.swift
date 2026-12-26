// Whether the screen has changed since the last action, and whether it is still changing. With this the
// brain knows when to look, and the model does not spend turn after turn on waiting.

import CoreVideo

struct Stillness {
    private static let side = 40
    private var newest: [Int] = [], before: [Int] = []

    private(set) var isMoving = false
    var hasChanged: Bool { Self.differing(newest, before) > 0 }

    /// Everything from here on is compared with the picture before the action.
    mutating func acted() { before = newest }

    mutating func take(_ picture: CVPixelBuffer?) {
        guard let picture else { return }
        let now = Self.shades(of: picture)
        // A caret that blinks touches one or two of the 1600 parts.
        isMoving = Self.differing(now, newest) > 2
        newest = now
        if before.isEmpty { before = now }
    }

    private static func differing(_ one: [Int], _ other: [Int]) -> Int {
        guard one.count == other.count else { return one.isEmpty || other.isEmpty ? 0 : one.count }
        return zip(one, other).reduce(0) { $0 + (abs($1.0 - $1.1) > 3 ? 1 : 0) }
    }

    /// The mean green of each part of the picture, from every fourth point both ways.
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
                for line in stride(from: y * high, to: (y + 1) * high, by: 4) {
                    for point in stride(from: x * wide, to: (x + 1) * wide, by: 4) { sum += Int(base[line * row + point * 4 + 1]); count += 1 }
                }
                all.append(sum / count)
            }
        }
        return all
    }
}
