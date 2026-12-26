// "Volume pachaas kar do", "awaaz thodi kam karo", "gaana roko", "next song", "screenshot lo", "full screen
// karo", and "again" or "keep scrolling", which mean whatever was done last.

import Foundation

extension RuleReader {
    func adjusting(_ words: [Word]) -> Command? {
        let words = Politeness.strip(words)
        guard !words.isEmpty, let all = MacWord.read(words) else { return nil }
        let numbers = all.compactMap { if case .number(let number) = $0 { number } else { nil as Int? } }
        let said = Set(all.filter { if case .number = $0 { false } else { $0 != .small } })
        guard numbers.isEmpty || (numbers.count == 1 && said.contains(.volume)) else { return nil }
        if said.contains(.volume) { return volume(said.subtracting([.volume, .set]), numbers.first).map(Command.sound) }
        if said.contains(.brightness) {
            return slide(said.subtracting([.brightness, .set])).map { Command.brightness(up: $0.up, $0.amount) }
        }
        let rest = said.subtracting([.set, .until])
        switch rest {
        // Without "the sound" it may be about the microphone in a call, so whoever carries it out looks first.
        case [.mute]: return .sound(.mute(sure: false))
        case [.unmute]: return .sound(.unmute(sure: false))
        case [.screenshot], [.screenshot, .take]: return .screenshot
        default: break
        }
        if let full = fullScreen(rest) { return .fullScreen(full) }
        return playing(rest).map(Command.media)
    }

    private func volume(_ rest: Set<MacWord>, _ number: Int?) -> Sound? {
        if let number {
            // "Up to 80" says where to; "10 up" would say how far, which is not known here.
            let turns = rest.intersection([.up, .down])
            return rest.subtracting([.up, .down, .until]).isEmpty && (turns.isEmpty || rest.contains(.until)) ? .level(number) : nil
        }
        switch rest.subtracting([.until]) {
        case [.mute], [.off]: return .mute(sure: true)
        case [.unmute], [.on]: return .unmute(sure: true)
        case [.full]: return .level(100)
        default: return slide(rest).map { $0.up ? .up($0.amount) : .down($0.amount) }
        }
    }

    private func slide(_ rest: Set<MacWord>) -> (up: Bool, amount: Scroll.Amount)? {
        let way = rest.subtracting([.little, .lot, .more])
        guard !rest.isSuperset(of: [.little, .lot]) else { return nil }
        let amount: Scroll.Amount = rest.contains(.little) ? .little : rest.contains(.lot) ? .lot : .some
        switch way {
        case [.up], [.full]: return (true, way == [.full] ? .lot : amount)
        case [.down]: return (false, amount)
        // "Awaaz zyada karo", "volume aur"
        case [] where rest.contains(.lot) || rest.contains(.more): return (true, .some)
        default: return nil
        }
    }

    private func fullScreen(_ rest: Set<MacWord>) -> Bool? {
        guard rest.contains(.fullscreen) || rest.isSuperset(of: [.full, .screen]) else { return nil }
        switch rest.subtracting([.fullscreen, .full, .screen, .window]) {
        case [], [.on]: return true
        case [.leave], [.off]: return false
        default: return nil
        }
    }

    private func playing(_ rest: Set<MacWord>) -> Media? {
        let things: Set<MacWord> = [.song, .music, .video]
        let thing = rest.intersection(things)
        guard thing.count <= 1 else { return nil }
        switch rest.subtracting(things) {
        case [.pause]: return .pause
        case [.off] where !thing.isEmpty: return .pause
        case [.resume]: return .play
        // "Play music" may ask for something to be found first.
        case [.play] where thing.isEmpty: return .play
        case [.next] where thing == [.song], [.next, .play] where thing == [.song]: return .next
        case [.previous] where thing == [.song], [.previous, .play] where thing == [.song]: return .previous
        default: return nil
        }
    }

    // MARK: - Once more

    func repeating(_ words: [Word]) -> Command? {
        let words = Politeness.strip(words)
        guard !words.contains(where: \.quoted) else { return nil }
        var said = words.map(\.plain)
        while said.count > 1, let last = said.last, Lexicon.doing.contains(last) { said.removeLast() }
        let line = said.joined(separator: " ")
        if Self.again.contains(line) { return .again }
        return Self.scrollOn.contains(line) ? .keepScrolling : nil
    }

    private static func lines(_ text: String) -> Set<String> {
        Set(text.split(separator: ",").map { $0.split(separator: " ").map { Spelling.plain(String($0)) }.joined(separator: " ") })
    }
    private static let again = lines("again, once more, one more time, more, a little more, a bit more, keep going, do it again, do that again, phir se, fir se, dobara, ek baar aur, ek baar phir, aur, thoda aur, thodi aur, phir se wahi, फिर से, दोबारा, एक बार और, और, थोड़ा और")
    private static let scrollOn = lines("keep scrolling, keep on scrolling, continue scrolling, scroll karte raho, scroll karte rehna, aur scroll, स्क्रॉल करते रहो, और स्क्रॉल")
}
