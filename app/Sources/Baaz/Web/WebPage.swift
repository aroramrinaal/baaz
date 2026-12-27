// The page in a browser's window: where it is, what its headings are, and whether it is still on its way.
// Chrome answers all of this in a millisecond or two, also about what is far out of view.

import ApplicationServices
import Foundation

struct WebPage {
    let area: AXUIElement
    let url: URL?
    let isLoaded: Bool

    /// The biggest one, since a side panel is a page too. Only on Reach's queue, like all of this.
    static func of(_ window: AXUIElement) -> WebPage? {
        var waiting = [window], reads = 0, best: (page: WebPage, size: CGFloat)?
        while !waiting.isEmpty, reads < 500 {
            let element = waiting.removeFirst(), values = AXRead.values(element, ["AXRole", "AXChildren"])
            reads += 1
            guard AXRead.text(values["AXRole"]) == "AXWebArea" else { waiting += AXRead.elements(values["AXChildren"]); continue }
            let about = AXRead.values(element, ["AXURL", "AXLoaded", "AXLoadingProgress", "AXPosition", "AXSize"])
            let frame = AXRead.frame(about) ?? .zero, size = frame.width * frame.height
            guard size > best?.size ?? -1 else { continue }
            let progress = (about["AXLoadingProgress"] as? NSNumber)?.doubleValue ?? 1
            best = (WebPage(area: element, url: about["AXURL"] as? URL ?? (about["AXURL"] as? String).flatMap(URL.init(string:)), isLoaded: about["AXLoaded"] as? Bool != false && progress > 0.99), size)
        }
        return best?.page
    }

    static func inFront(of pid: pid_t) -> WebPage? { AXRead.window(of: AXRead.app(pid)).flatMap(of) }

    /// The site and the path. What comes after "?" may be long, and may hold a key.
    var address: String {
        guard let url, let host = url.host(), ["http", "https"].contains(url.scheme) else { return "" }
        return String((host + url.path()).prefix(160))
    }

    /// Everything of a kind on the whole page, in its order.
    func all(_ kind: String, saying words: String = "", most: Int = 200) -> [AXUIElement] {
        var asked: [String: Any] = ["AXSearchKey": kind, "AXDirection": "AXDirectionNext", "AXResultsLimit": most, "AXVisibleOnly": false]
        if !words.isEmpty { asked["AXSearchText"] = words }
        var found: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(area, "AXUIElementsForSearchPredicate" as CFString, asked as CFDictionary, &found) == .success else { return [] }
        return AXRead.elements(found)
    }

    /// A page of a hundred headings is told apart by its first ones.
    func headings(_ most: Int = 24) -> [String] {
        all("AXHeadingSearchKey", most: most).compactMap { AXRead.text(AXRead.value($0, "AXTitle")).map { String(ControlWalk.short($0).prefix(70)) } }
    }
}
