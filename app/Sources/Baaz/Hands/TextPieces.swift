// Text cut into what one key event can carry. Joined letters, accents and emoji are never cut, so that
// "क्षि" arrives as one. Sums go sign by sign, since apps without a text box, such as Calculator, read
// only the first sign of an event. Words do not: a terminal in a web view mixes up letters that come so fast.

enum TextPieces {
    /// macOS takes no more UTF-16 units than this in one event.
    private static let most = 20
    private static let sums = Set("0123456789+-*/=.,()% ")

    static func of(_ line: some StringProtocol) -> [[UInt16]] {
        let alone = line.count <= 40 && line.allSatisfy(sums.contains)
        var pieces: [[UInt16]] = []
        for letter in line {
            var units = Array(String(letter).utf16)
            // An emoji of many parts may be longer than an event.
            while units.count > most {
                let cut = UTF16.isLeadSurrogate(units[most - 1]) ? most - 1 : most
                pieces.append(Array(units.prefix(cut)))
                units.removeFirst(cut)
            }
            // macOS turns two quick spaces into a full stop, so a space never goes alone.
            let joins = !alone || letter == " "
            if joins, let last = pieces.last, last.count + units.count <= most { pieces[pieces.count - 1] = last + units } else { pieces.append(units) }
        }
        return pieces
    }
}
