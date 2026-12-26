// Commands without a name in them, such as "naya tab kholo" and "go back". Word order is free, since it
// differs between the languages, but every word must be needed or allowed: one word too many is no match.

import Foundation

struct ClosedRule {
    let needs: Set<Idea>
    var may: Set<Idea> = []
    /// "forward karo" may be about a mail, "aage jao" is not.
    var plainOnly = false
    let command: Command

    static func command(for ideas: [Idea], done: Bool) -> Command? {
        let said = ideas.filter { $0 != .particle }
        let once = said.filter { !repeatable.contains($0) }
        guard !said.isEmpty, Set(once).count == once.count else { return nil }
        let all = Set(said)
        if let scroll = scroll(all) { return .scroll(scroll) }
        return list.first { $0.needs.isSubset(of: all) && all.isSubset(of: $0.needs.union($0.may)) && !(done && $0.plainOnly) }?.command
    }

    /// "a little bit" and "sab kuch" say one thing in two words.
    private static let repeatable: Set<Idea> = [.little, .lot, .all, .selection]

    private static func scroll(_ all: Set<Idea>) -> Scroll? {
        let amount: Scroll.Amount
        switch (all.contains(.little), all.contains(.lot)) {
        case (true, true): return nil
        case (true, false): amount = .little
        case (false, true): amount = .lot
        default: amount = .some
        }
        let rest = all.subtracting([.scroll, .go, .page, .this, .one])
        let steps = rest.subtracting([.little, .lot, .more])
        // "Lot" and "more" alone are not about scrolling, and neither is "go to this page".
        switch steps {
        case [.down]: return Scroll(way: .down, amount: amount)
        case [.up]: return Scroll(way: .up, amount: amount)
        case [] where all.contains(.scroll): return Scroll(way: .down, amount: amount)
        default: break
        }
        switch rest {
        case [.top], [.most, .up], [.until, .up], [.most, .top], [.until, .top]: return Scroll(way: .top)
        case [.bottom], [.most, .down], [.until, .down], [.most, .bottom], [.until, .bottom]: return Scroll(way: .bottom)
        default: return nil
        }
    }

    private static func keys(_ shortcut: Shortcut, _ needs: Set<Idea>, may: Set<Idea> = [], plainOnly: Bool = false) -> ClosedRule {
        ClosedRule(needs: needs, may: may, plainOnly: plainOnly, command: .shortcut(shortcut))
    }

    private static let list: [ClosedRule] = [
        ClosedRule(needs: [.stop], may: [.go, .this], command: .stop),
        keys(.newTab, [.new, .tab], may: [.open, .make, .one]),
        keys(.newTab, [.tab, .open], may: [.one]),
        keys(.closeTab, [.tab, .close], may: [.this]),
        keys(.nextTab, [.next, .tab], may: [.go, .change, .open, .this]),
        keys(.previousTab, [.previous, .tab], may: [.go, .change, .open, .this]),
        keys(.newWindow, [.new, .window], may: [.open, .make, .one]),
        ClosedRule(needs: [.window, .close], may: [.this], command: .closeWindow),
        keys(.minimise, [.minimise], may: [.window, .this, .app]),
        keys(.back, [.back], may: [.go, .page, .one]),
        keys(.back, [.returning, .go], may: [.page]),
        keys(.back, [.previous, .page], may: [.go, .this]),
        keys(.forward, [.forward, .go], may: [.page, .one]),
        keys(.forward, [.forward], may: [.page], plainOnly: true),
        keys(.reload, [.reload], may: [.page, .this, .tab, .again]),
        keys(.reload, [.again, .load], may: [.page, .this]),
        keys(.undo, [.undo], may: [.this]),
        keys(.redo, [.redo], may: [.this]),
        keys(.copy, [.copy], may: [.this, .selection]),
        keys(.paste, [.paste], may: [.this, .here]),
        keys(.cut, [.cut], may: [.this, .selection]),
        keys(.selectAll, [.select, .all], may: [.this, .selection]),
        keys(.save, [.save], may: [.this, .file]),
        keys(.find, [.find], may: [.page, .this]),
        keys(.zoomIn, [.zoom, .inward], may: [.little, .more, .one]),
        keys(.zoomIn, [.zoom], may: [.little, .more]),
        keys(.zoomOut, [.zoom, .outward], may: [.little, .more, .one]),
        keys(.zoomOut, [.zoom, .less]),
        ClosedRule(needs: [.quit], may: [.app, .this], command: .quit(nil)),
        ClosedRule(needs: [.close, .app], may: [.this], command: .quit(nil)),
    ]
}
