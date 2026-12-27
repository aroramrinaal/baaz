// Which thing each of several buttons of one name belongs to. In a shop there are twelve times "Add to cart", and the
// model said "added the green mug" when it had pressed the button of the white one. What stands between one of them and the
// one before it, in the order of the page, is what it is about.

import Foundation

struct Twins {
    /// The texts and links met on the way, and how many of them there had been at each control.
    private(set) var texts: [String] = []
    private(set) var places: [Int] = []

    mutating func meet(_ text: String) { if texts.count < 1500 { texts.append(text) } }
    mutating func mark() { places.append(texts.count) }

    /// For each control that shares its name with another one in the page, what it is about.
    func abouts(for controls: [Control]) -> [Int: String] {
        guard controls.count == places.count else { return [:] }
        var alike: [String: [Int]] = [:]
        for (place, control) in controls.enumerated() where control.isInPage && !control.isField && !control.title.isEmpty { alike["\(control.role)|\(control.title)", default: []].append(place) }
        var found: [Int: String] = [:]
        for places in alike.values where places.count > 1 && places.count < 80 {
            let spans = places.indices.map { index -> ArraySlice<String> in
                let from = index == 0 ? 0 : self.places[places[index - 1]], to = self.places[places[index]]
                return texts[min(from, to)..<to]
            }
            // Before the first one stands the top of the page, and before others something that has no such button, so of
            // each only as much counts as there usually is.
            let counts = spans.dropFirst().map(\.count), usual = Dictionary(grouping: counts) { $0 }.max { ($0.value.count, -$0.key) < ($1.value.count, -$1.key) }!.key
            guard usual > 0, usual < 40 else { continue }
            for (index, place) in places.enumerated() {
                let own = spans[index].suffix(usual).filter { $0 != controls[place].title }
                if !own.isEmpty { found[place] = String(own.prefix(3).map { String($0.prefix(60)) }.joined(separator: ", ").prefix(120)) }
            }
        }
        return found
    }
}
