// Volume, brightness, what is playing, screenshots, full screen, and doing the last thing once more.

import AppKit

extension LocalRun {
    func change(_ sound: Sound) async -> StepEnd {
        func to(_ level: Float) -> StepEnd {
            note("speaker.wave.2", "Volume \(Int((min(1, max(0, level)) * 100).rounded()))%")
            guard Speakers.set(level: level) else { return .failed(say.noVolume) }
            if level > 0, Speakers.isMuted == true { _ = Speakers.set(muted: false) }
            return .done(say.volume(Int(((Speakers.level ?? level) * 100).rounded())))
        }
        func muted(_ on: Bool, sure: Bool) async -> StepEnd {
            // Baaz's own microphone has only just been let go of.
            for _ in 0..<5 where !sure && Speakers.isMicrophoneInUse { await pause(100) }
            if !sure, Speakers.isMicrophoneInUse { return .unsure }
            note(on ? "speaker.slash" : "speaker.wave.2", on ? "Mute" : "Unmute")
            return Speakers.set(muted: on) ? .done(on ? say.muted : say.unmuted) : .failed(say.noVolume)
        }
        switch sound {
        case .level(let level): return to(Float(level) / 100)
        case .up(let amount): return Speakers.level.map { to($0 + Self.much(amount)) } ?? .failed(say.noVolume)
        case .down(let amount): return Speakers.level.map { to($0 - Self.much(amount)) } ?? .failed(say.noVolume)
        case .mute(let sure): return await muted(true, sure: sure)
        case .unmute(let sure): return await muted(false, sure: sure)
        }
    }

    private static func much(_ amount: Scroll.Amount) -> Float {
        switch amount { case .little: 0.07; case .some: 0.15; case .lot: 0.35 }
    }

    func brightness(up: Bool, _ amount: Scroll.Amount) async -> StepEnd {
        note(up ? "sun.max" : "sun.min", up ? "Brighter" : "Darker")
        let times = switch amount { case .little: 1; case .some: 3; case .lot: 8 }
        for _ in 0..<times where !Task.isCancelled {
            (up ? SpecialKey.brighter : .darker).press()
            await pause(30)
        }
        return .done(say.brightness(up: up))
    }

    func play(_ media: Media) async -> StepEnd {
        // There is one key for both, so pausing silence would start something.
        if media == .pause, Speakers.arePlaying == false { return .done(say.nothingPlays) }
        if media == .play, Speakers.arePlaying == true { return .unsure }
        let (key, symbol, label): (SpecialKey, String, String) = switch media {
        case .play: (.play, "play", "Play")
        case .pause: (.play, "pause", "Pause")
        case .next: (.next, "forward.end", "Next")
        case .previous: (.previous, "backward.end", "Previous")
        }
        note(symbol, label)
        key.press()
        return .done(say.done)
    }

    func screenshot() async -> StepEnd {
        note("camera.viewfinder", "Take a screenshot")
        return await hands.carry(.event("key", ["cmd", "shift", "3"], [])) ? .done(say.screenshot) : .unsure
    }

    func fullScreen(_ on: Bool) async -> StepEnd {
        guard let app = front else { return .unsure }
        let pid = app.processIdentifier
        note(on ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.and.arrow.up.left", on ? "Full screen" : "Leave full screen", in: app.localizedName ?? "")
        guard await Reach.shared.setFullScreen(on, pid) else { return .unsure }
        for _ in 0..<15 where !Task.isCancelled {
            await pause(100)
            if await Reach.shared.isFullScreen(pid) == on { return .done(say.done) }
        }
        return .unsure
    }

    /// Unsure when there is nothing to repeat; the model may see what is meant.
    func onceMore(onlyScrolling: Bool) async -> StepEnd {
        switch Lately.shared.recall(onlyScrolling: onlyScrolling) {
        case .command(let command): return await carryOut(command, last: true)
        case .scroll(let step):
            guard let app = front, case .event(_, let arguments, _) = step else { return .unsure }
            let up = (arguments.first.flatMap(Double.init) ?? 0) > 0
            note(up ? "arrow.up" : "arrow.down", "Scroll \(up ? "up" : "down")", in: app.localizedName ?? "")
            return await hands.carry(step) ? .done(say.scrolled) : .unsure
        case nil: return onlyScrolling ? await scroll(Scroll(way: .down)) : .unsure
        }
    }
}

extension Reach {
    func setFullScreen(_ on: Bool, _ pid: pid_t) async -> Bool {
        await ask { AXRead.window(of: AXRead.app(pid)).map { AXUIElementSetAttributeValue($0, "AXFullScreen" as CFString, on as CFBoolean) == .success } ?? false }
    }

    func isFullScreen(_ pid: pid_t) async -> Bool? {
        await ask { AXRead.window(of: AXRead.app(pid)).flatMap { AXRead.value($0, "AXFullScreen") as? Bool } }
    }
}
