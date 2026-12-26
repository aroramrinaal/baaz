// `Baaz voice --times`: how long the microphone takes to give its first sound, over a few holds. It counts
// milliseconds and keeps nothing of what it hears. --out FILE writes them down, since an app opened with
// `open` (which it has to be, to have its own permission) has no terminal.

import AVFoundation

enum MicrophoneTimes {
    static func run() async {
        let microphone = Microphone()
        var times: [Int] = [], pieces: [Int] = [], problems: [String] = []
        for _ in 0..<8 {
            let began = Clock.ms(), once = Once<Double>(), count = Count()
            microphone.start({ _ in count.add(); once.give(Clock.ms()) }, trouble: { problems.append("\($0)") })
            times.append(Int(await once.wait(atMost: 4, otherwise: began - 1) - began))
            try? await Task.sleep(for: .milliseconds(500))
            microphone.stop()
            pieces.append(count.now)
            try? await Task.sleep(for: .milliseconds(1500))
        }
        // Let go and pressed again at once: it must go on giving sound.
        let count = Count()
        microphone.start({ _ in }, trouble: { problems.append("\($0)") })
        try? await Task.sleep(for: .milliseconds(400))
        for _ in 0..<20 { microphone.stop(); microphone.start({ _ in count.add() }, trouble: { problems.append("\($0)") }) }
        try? await Task.sleep(for: .milliseconds(1000))
        microphone.stop()
        let text = """
        \(AVCaptureDevice.default(for: .audio)?.localizedName ?? "no microphone")
        first sound after \(times) ms
        pieces of 20 ms in the half second after that: \(pieces)
        pieces in a second after pressing 20 times in a row: \(count.now)
        trouble: \(problems)
        """
        if let file = Arguments.value("out") { try? text.write(toFile: file, atomically: true, encoding: .utf8) }
        print(text)
    }

    private final class Count: @unchecked Sendable {
        private let lock = NSLock()
        private var number = 0
        var now: Int { lock.lock(); defer { lock.unlock() }; return number }
        func add() { lock.lock(); number += 1; lock.unlock() }
    }
}
