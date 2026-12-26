// The places where one command may end and the next begin: "aur", "and then", "uske baad", a comma.

import Foundation

struct Joint {
    /// The first command's words end before `end`; the next command starts at `next`.
    let end: Int, next: Int

    static func all(in words: [Word]) -> [Joint] {
        var joints: [Joint] = []
        var at = 0
        while at < words.count {
            var next = at
            while next < words.count, let length = length(of: words, at: next) { next += length }
            if next > at || (at > 0 && words[at - 1].pause) {
                if at > 0, next < words.count { joints.append(Joint(end: at, next: next)) }
                at = max(next, at + 1)
            } else {
                at += 1
            }
        }
        return joints
    }

    private static func length(of words: [Word], at place: Int) -> Int? {
        guard !words[place].quoted else { return nil }
        if Lexicon.joining.contains(words[place].plain) { return 1 }
        guard place + 1 < words.count, !words[place + 1].quoted else { return nil }
        let two = words[place].plain + " " + words[place + 1].plain
        return ["uske baad", "iske baad", "after that", "उसके बाद", "इसके बाद"].contains(two) ? 2 : nil
    }
}
