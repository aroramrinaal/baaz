// Names in a web page that hold a risky word without doing anything risky: "Order history", "Clear filters", the task
// "Book the projector" beside a box to tick, a headline about a post. The words are those that are nouns as often as
// they are verbs; "Delete", "Pay" and "Sign out" are never excused. After the exceptions in Opensky (saadkamal, MIT)
// and Freefall (MIT).

import Foundation

enum PageNames {
    static func isInnocent(_ place: Place) -> Bool {
        let spot = place.spot
        guard spot.inPage, spot.sort == .control, !spot.isSecure, !Risky.isRisky(dialog: place.dialog) else { return false }
        let words = Spelling.words(spot.label), line = " " + words.joined(separator: " ") + " "
        if harmless.contains(where: { line.contains(" \($0) ") }) { return !Risky.names(harmless.reduce(line) { $0.replacingOccurrences(of: " \($1) ", with: " ") }) }
        // Ticking a box sends nothing, whatever stands beside it.
        if Control.toggles.contains(spot.role), spot.subrole != "AXToggleButton" { return true }
        let risky = words.filter(Risky.names)
        guard !risky.isEmpty, risky.allSatisfy(double.contains) else { return false }
        switch spot.role {
        // "Post" and "Book now" are buttons, whatever they are made of; a title is longer.
        case "AXLink", "AXRow", "AXCell", "AXStaticText", "AXHeading", "AXImage", "AXGroup", "AXTab", "AXTabButton", "AXMenuButton", "AXPopUpButton": return words.count >= 4 || words.count > 1 && !double.contains(words[0])
        default: return words.count >= 7
        }
    }

    private static func plain(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Spelling.plain(String($0)) }) }
    private static let double = plain("book post order share clear reset reply submit forward trash empty transfer install merge deploy send")
    private static let harmless = [
        "order history", "order details", "order status", "my orders", "your orders", "your order", "track order", "track your order", "track my order", "order by", "sort order", "order summary",
        "clear search", "clear filter", "clear filters", "clear all filters", "clear selection", "clear dates", "clear date", "clear field", "clear text", "clear input", "clear location",
        "reset filters", "reset filter", "reset search", "reset zoom", "reset map", "reset view", "remove filter", "remove filters", "remove date", "payment methods", "payment options", "pay later options",
        "view post", "read post", "blog post", "previous post", "next post", "post details", "see post", "all posts", "new post", "book details", "about this book", "look inside", "submit an issue", "new issue",
        "share options", "show replies", "view replies", "hide replies", "see all replies", "shipping and returns", "delivery and returns", "return policy", "refund policy", "delete history help",
    ].map(Spelling.plain)
}
