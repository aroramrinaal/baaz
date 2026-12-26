// What a request comes down to once the rules have understood all of it.

import Foundation

enum Command: Equatable {
    case open(MacApp)
    /// Without an app: the one in front.
    case quit(MacApp?)
    case scroll(Scroll)
    case shortcut(Shortcut)
    case closeWindow
    case findText(String)
    case key([String])
    case type(String)
    case visit(URL, browser: MacApp?)
    case press(Target)
    case stop
}

struct Scroll: Equatable {
    enum Way: String { case up, down, top, bottom }
    enum Amount: String { case little, some, lot }
    var way: Way
    var amount = Amount.some
}

/// Something on the screen, as the request names it.
struct Target: Equatable {
    /// "Send" in "Send button dabao".
    let name: String
    /// The name together with the word for its kind: a label may well be "Send button".
    let full: String
    var kind: Kind?
    /// The name holds words that may mean something else, so only a label just like it will do.
    var exactOnly = false

    enum Kind: String { case button, link, icon, tab, checkbox, menu, option, field }
}

/// Commands that are a key combination, which differs between apps: see AppHabits.
enum Shortcut: String {
    case back, forward, reload, newTab, closeTab, nextTab, previousTab, newWindow, minimise
    case undo, redo, copy, paste, cut, selectAll, save, find, zoomIn, zoomOut
}
