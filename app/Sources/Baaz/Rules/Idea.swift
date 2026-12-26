// What a word means to the rules, whichever language it is said in: kholo, खोलो and open are one idea.
// A word with no idea is one the rules do not know, and a command with such a word is left to the model.

import Foundation

enum Idea: Hashable {
    // What to do.
    case open, run, go, change, close, quit, scroll, zoom, click, press, type, write, find, visit
    case reload, load, minimise, undo, redo, copy, paste, cut, select, save, stop, make
    // What to do it to.
    case tab, window, app, page, file, selection, this, one, all, here
    // Which way, which one and how much.
    case up, down, top, bottom, back, returning, forward, next, previous, new, again
    case inward, outward, little, lot, more, less, most, until
    // Small words that change nothing: par, ko, to, of.
    case particle

    static let verbs: Set<Idea> = [
        .open, .run, .go, .change, .close, .quit, .scroll, .zoom, .click, .press, .type, .write, .find, .visit, .select, .make,
    ]
}
