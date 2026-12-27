// What a page says, all of it, without scrolling: read!, or read!"ticket price" for the parts about something.
// Read off a picture, 60 rupees had become 50; here the words are the page's own.

import ApplicationServices
import Foundation

struct PageText {
    /// A line of the page, the heading it stands under, and which table it is a row of.
    struct Block { var heading: String, text: String, table = 0 }
    static let most = 8000
    private(set) var blocks: [Block] = []
    private var line = "", heading = ""
    private let deadline = Clock.ms() + 900
    private var places = 0, table = 0, tables = 0, isInCell = false
    private(set) var isCut = false

    /// Only on Reach's queue.
    static func of(_ page: WebPage) -> PageText {
        var text = PageText()
        text.visit(page.area, depth: 0)
        text.end()
        return text
    }

    /// Parts that begin a line of their own; what is in a link or bold goes on in the same one.
    private static let inline: Set<String> = ["AXLink", "AXStaticText", "AXImage"]

    private mutating func visit(_ element: AXUIElement, depth: Int) {
        guard places < 9000, depth < 90, Clock.ms() < deadline else { isCut = true; return }
        places += 1
        let values = AXRead.values(element, ["AXRole", "AXSubrole", "AXTitle", "AXDescription", "AXValue", "AXChildren"])
        let role = AXRead.text(values["AXRole"]) ?? ""
        switch role {
        case "AXStaticText":
            if let words = AXRead.text(values["AXValue"]) { line += (line.isEmpty || line.hasSuffix(" ") ? "" : " ") + words }
            return
        case "AXImage":
            // Stars are often a picture that says "4.7 stars, 527 reviews".
            if let name = AXRead.text(values["AXDescription"]) ?? AXRead.text(values["AXTitle"]), name.count > 2, !name.contains("/") { line += " (\(ControlWalk.short(name).prefix(80)))" }
            return
        case "AXHeading":
            if isInCell { line += " " + (AXRead.text(values["AXTitle"]) ?? ""); return }
            end()
            heading = AXRead.text(values["AXTitle"]) ?? ControlWalk.innerText(AXRead.elements(values["AXChildren"])) ?? ""
            blocks.append(Block(heading: heading, text: ""))
            return
        case "AXButton", "AXPopUpButton", "AXMenuButton", "AXCheckBox", "AXRadioButton":
            guard let name = AXRead.text(values["AXTitle"]) ?? AXRead.text(values["AXDescription"]) else { return }
            let shown = AXRead.text(values["AXValue"]) ?? ControlWalk.innerText(AXRead.elements(values["AXChildren"])) ?? ""
            line += shown.isEmpty || shown == name ? " [\(name)]" : " [\(name): \(shown)]"
            return
        case _ where Control.fields.contains(role):
            // A password is not read; other fields hold what the user can see.
            guard !AXRead.isSecure(role: role, subrole: AXRead.text(values["AXSubrole"])) else { return }
            line += " [\(AXRead.text(values["AXTitle"]) ?? AXRead.text(values["AXDescription"]) ?? "field"): \(AXRead.text(values["AXValue"]) ?? "")]"
            return
        default: break
        }
        // A table also has its columns among its children, where every cell comes once more.
        if role == "AXColumn" || role == "AXTableHeaderContainer" { return }
        let children = AXRead.elements(values["AXChildren"])
        if children.isEmpty { return }
        if role == "AXTable", table == 0 {
            end()
            tables += 1
            table = tables
            for child in children { visit(child, depth: depth + 1) }
            end()
            table = 0
            return
        }
        // A part in the middle of a line, such as "27.8 percent" with its unit apart, and all that is in one cell, stays in it.
        let isCell = role == "AXCell", isInline = Self.inline.contains(role) || isInCell || role == "AXGroup" && !line.isEmpty
        if !isInline, !isCell { end() }
        let wasInCell = isInCell
        isInCell = isInCell || isCell
        for child in children { visit(child, depth: depth + 1) }
        isInCell = wasInCell
        if isCell { line += " |" } else if !isInline { end() }
    }

    private mutating func end() {
        let words = line.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        if words.count > 1 { blocks.append(Block(heading: heading, text: words, table: table)) }
        line = ""
    }

    /// The whole page if it is short enough, else its beginning; with words, the parts that speak of them.
    func about(_ words: String) -> String {
        let wanted = Set(Spelling.words(words)).subtracting(Self.small)
        guard !wanted.isEmpty else {
            let whole = written(blocks)
            guard whole.count > Self.most || isCut else { return whole }
            return String(whole.prefix(Self.most)) + "\n… The page goes on. For a part of it: read!\"words that stand there\"."
        }
        let scored = blocks.enumerated().map { place, block -> (place: Int, score: Double) in
            let own = Spelling.words(block.text), head = Spelling.words(block.heading)
            func hits(_ all: [String]) -> Int { wanted.filter { word in all.contains { Self.fits($0, word) } }.count }
            guard !block.text.isEmpty else { return (place, 0) }
            return (place, Double(hits(own)) + 0.6 * Double(hits(head)))
        }
        let best = scored.filter { $0.score > 0 }.sorted { ($1.score, $0.place) < ($0.score, $1.place) }.prefix(14).map(\.place)
        guard !best.isEmpty else { return "" }
        var kept: Set<Int> = [], length = 0
        func keep(_ place: Int) { if kept.insert(place).inserted { length += min(blocks[place].text.count, 1500) } }
        for place in best where length < Self.most * 2 / 3 {
            keep(place)
            // A row says little without the head of its table, and the head nothing without the rows.
            guard blocks[place].table > 0 else { continue }
            let rows = blocks.indices.filter { blocks[$0].table == blocks[place].table }
            keep(rows[0])
            if place == rows[0] || place == rows.dropFirst().first { for row in rows.prefix(40) where length < Self.most * 2 / 3 { keep(row) } }
        }
        return written(kept.sorted().map { blocks[$0] })
    }

    private func written(_ blocks: [Block]) -> String {
        var lines: [String] = [], last = ""
        for block in blocks {
            if !block.heading.isEmpty, block.heading != last { lines.append("## " + block.heading); last = block.heading }
            if !block.text.isEmpty { lines.append(String(block.text.prefix(1500))) }
        }
        return lines.joined(separator: "\n")
    }

    /// "Tickets" is about "ticket", "closed" about "closes".
    private static func fits(_ word: String, _ wanted: String) -> Bool {
        word == wanted || word.count > 3 && wanted.count > 3 && (word.hasPrefix(wanted.prefix(max(4, wanted.count - 2))) || wanted.hasPrefix(word.prefix(max(4, word.count - 2))))
    }

    private static let small = Set("the a an of on in is are was what which who when where how does do it to for and or at this that page site".split(separator: " ").map(String.init))
}
