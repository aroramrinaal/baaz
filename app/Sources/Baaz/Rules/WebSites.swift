// Sites that people open by name. An installed app of that name comes first; see RuleReader+Web.

import Foundation

enum WebSites {
    static func find(_ words: [Word]) -> URL? {
        guard !words.isEmpty, words.count <= 3, !words.contains(where: \.quoted) else { return nil }
        return byName[words.map { Spelling.key($0.plain) }.joined()].flatMap { URL(string: "https://" + $0) }
    }

    private static let byName: [String: String] = {
        var all: [String: String] = [:]
        for (address, names) in list { for name in names { all[Spelling.key(name)] = address } }
        return all
    }()

    private static let list: [(String, [String])] = [
        ("www.youtube.com", ["youtube", "you tube", "यूट्यूब", "यूटूब"]), ("github.com", ["github", "git hub", "गिटहब"]),
        ("mail.google.com", ["gmail", "g mail", "जीमेल"]), ("www.google.com", ["google", "गूगल"]),
        ("docs.google.com", ["google docs"]), ("drive.google.com", ["google drive"]), ("calendar.google.com", ["google calendar"]),
        ("www.google.com/maps", ["google maps", "गूगल मैप्स"]), ("www.wikipedia.org", ["wikipedia", "विकिपीडिया"]),
        ("www.linkedin.com", ["linkedin", "linked in", "लिंक्डइन"]), ("www.instagram.com", ["instagram", "insta", "इंस्टाग्राम"]),
        ("www.facebook.com", ["facebook", "फेसबुक"]), ("x.com", ["twitter", "ट्विटर"]), ("www.reddit.com", ["reddit", "रेडिट"]),
        ("www.amazon.in", ["amazon", "अमेज़न"]), ("www.flipkart.com", ["flipkart", "फ्लिपकार्ट"]), ("www.netflix.com", ["netflix", "नेटफ्लिक्स"]),
        ("chatgpt.com", ["chatgpt", "chat gpt"]), ("web.whatsapp.com", ["whatsapp web"]),
    ]
}
