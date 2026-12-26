// What people call apps besides the name on the icon, in Latin letters and in Devanagari.
// Kept by bundle identifier, so a name leads to an app only where that very app is installed.

import Foundation

enum SpokenNames {
    static func of(_ id: String) -> [String] { byID[id.lowercased()] ?? [] }

    /// Every app has settings, and "store" or "browser" can be several things.
    static let vague: Set<String> = Set(["settings", "setting", "preferences", "store", "browser", "app", "apps", "सेटिंग", "सेटिंग्स", "ऐप", "स्टोर", "ब्राउज़र"].map(Spelling.key))

    /// Names that are also things inside other apps: "go to messages", "music chalao".
    static let everyday: Set<String> = Set([
        "music", "photos", "maps", "messages", "mail", "calendar", "notes", "clock", "weather", "reminders", "news", "stocks", "books", "tv", "podcasts",
        "contacts", "home", "games", "email", "phone", "tips", "shortcuts", "calculator", "camera",
        "म्यूज़िक", "फोटो", "फोटोज", "मैप्स", "मैसेज", "मैसेजेस", "मेल", "ईमेल", "कैलेंडर", "नोट्स", "घड़ी", "रिमाइंडर", "किताबें", "कॉन्टैक्ट्स",
    ].map(Spelling.key))

    private static let byID: [String: [String]] = [
        "com.apple.safari": ["safri", "सफ़ारी", "सफारी", "साफारी"],
        "com.google.chrome": ["chrome", "crome", "chrome browser", "क्रोम", "गूगल क्रोम"],
        "org.mozilla.firefox": ["फायरफॉक्स", "फ़ायरफ़ॉक्स"],
        "com.microsoft.edgemac": ["edge", "एज", "माइक्रोसॉफ्ट एज"],
        "com.brave.browser": ["brave", "ब्रेव"],
        "company.thebrowser.browser": ["arc browser", "आर्क"],
        "net.whatsapp.whatsapp": ["watsapp", "whatsap", "watsap", "व्हाट्सऐप", "व्हाट्सएप", "व्हाट्सप्प", "वॉट्सऐप", "वाट्सएप", "व्हाट्सअप"],
        "ru.keepcoder.telegram": ["टेलीग्राम"],
        "org.telegram.desktop": ["telegram", "टेलीग्राम"],
        "com.tinyspeck.slackmacgap": ["स्लैक"],
        "com.hnc.discord": ["डिस्कॉर्ड"],
        "us.zoom.xos": ["zoom", "ज़ूम"],
        "com.microsoft.teams2": ["teams", "टीम्स"],
        "com.spotify.client": ["spotify", "स्पॉटिफाई", "स्पॉटीफाई", "स्पोटिफाई"],
        "com.microsoft.vscode": ["vs code", "vscode", "वीएस कोड"],
        "com.todesktop.230313mzl4w4u92": ["कर्सर"],
        "com.googlecode.iterm2": ["iterm", "i term"],
        "notion.id": ["नोशन"],
        "com.figma.desktop": ["फिग्मा"],
        "com.microsoft.word": ["ms word", "वर्ड"],
        "com.microsoft.excel": ["ms excel", "एक्सेल"],
        "com.microsoft.powerpoint": ["ms powerpoint", "power point", "पावरपॉइंट", "पावरप्वाइंट"],
        "org.videolan.vlc": ["vlc player", "वीएलसी"],
        "com.openai.chat": ["chat gpt", "चैटजीपीटी"],
        "com.apple.finder": ["फाइंडर", "फ़ाइंडर"],
        "com.apple.notes": ["apple notes", "note", "नोट्स", "नोट"],
        "com.apple.mail": ["apple mail", "email", "e-mail", "मेल", "ईमेल"],
        "com.apple.mobilesms": ["imessage", "i message", "मैसेज", "मैसेजेस", "आईमैसेज"],
        "com.apple.photos": ["photo", "फोटो", "फोटोज", "फ़ोटोज़", "फ़ोटो"],
        "com.apple.music": ["apple music", "म्यूज़िक", "एप्पल म्यूजिक"],
        "com.apple.ical": ["calender", "कैलेंडर", "कैलेन्डर"],
        "com.apple.calculator": ["calc", "कैलकुलेटर", "कैल्कुलेटर"],
        "com.apple.reminders": ["reminder", "रिमाइंडर", "रिमाइंडर्स"],
        "com.apple.maps": ["apple maps", "मैप्स", "मैप"],
        "com.apple.clock": ["घड़ी", "क्लॉक"],
        "com.apple.weather": ["वेदर"],
        "com.apple.facetime": ["face time", "फेसटाइम"],
        "com.apple.systempreferences": ["system preferences", "mac settings", "सिस्टम सेटिंग्स", "सिस्टम सेटिंग"],
        "com.apple.appstore": ["appstore", "ऐप स्टोर", "एप स्टोर"],
        "com.apple.terminal": ["टर्मिनल"],
        "com.apple.preview": ["प्रीव्यू"],
        "com.apple.textedit": ["text editor", "टेक्स्टएडिट", "टेक्स्ट एडिट"],
        "com.apple.activitymonitor": ["एक्टिविटी मॉनिटर"],
        "com.apple.dt.xcode": ["x code", "एक्सकोड"],
        "com.apple.iwork.pages": ["पेजेस"],
        "com.apple.iwork.numbers": ["नंबर्स"],
        "com.apple.iwork.keynote": ["कीनोट"],
        "com.apple.voicememos": ["voice memo", "वॉइस मेमो"],
        "com.apple.freeform": ["फ्रीफॉर्म"],
    ]
}
