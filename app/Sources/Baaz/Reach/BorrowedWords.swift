// English words on buttons as they are spelled in Devanagari. Only the same word in other letters:
// भेजो means "send" but is not that word, so it is left to the brain.

import Foundation

enum BorrowedWords {
    static let latin: [String: String] = {
        var all: [String: String] = [:]
        for (word, spellings) in list { for spelling in spellings.split(separator: " ") { all[Spelling.plain(String(spelling))] = word } }
        return all
    }()

    private static let list: [String: String] = [
        "download": "डाउनलोड", "downloads": "डाउनलोड्स", "upload": "अपलोड", "send": "सेंड सेन्ड", "submit": "सबमिट", "save": "सेव", "cancel": "कैंसल कैंसिल",
        "ok": "ओके", "sign": "साइन", "log": "लॉग", "login": "लॉगिन लॉगइन", "logout": "लॉगआउट", "in": "इन", "out": "आउट", "up": "अप", "next": "नेक्स्ट", "back": "बैक",
        "close": "क्लोज", "open": "ओपन", "delete": "डिलीट", "edit": "एडिट", "share": "शेयर", "search": "सर्च", "play": "प्ले", "pause": "पॉज़ पॉज", "stop": "स्टॉप",
        "home": "होम", "settings": "सेटिंग्स सेटिंग", "profile": "प्रोफ़ाइल", "reply": "रिप्लाई", "post": "पोस्ट", "like": "लाइक", "comment": "कमेंट", "follow": "फॉलो",
        "subscribe": "सब्सक्राइब", "buy": "बाय", "pay": "पे", "now": "नाउ", "add": "ऐड एड", "cart": "कार्ट", "to": "टू", "new": "न्यू", "file": "फ़ाइल", "print": "प्रिंट",
        "copy": "कॉपी", "paste": "पेस्ट", "continue": "कंटिन्यू", "done": "डन", "yes": "यस", "no": "नो", "accept": "एक्सेप्ट", "allow": "अलाउ", "apply": "अप्लाई",
        "help": "हेल्प", "menu": "मेनू मेन्यू", "video": "वीडियो", "photo": "फ़ोटो", "photos": "फ़ोटोज़", "account": "अकाउंट", "checkout": "चेकआउट", "book": "बुक",
        "compose": "कंपोज़ कम्पोज़", "inbox": "इनबॉक्स", "refresh": "रिफ्रेश", "view": "व्यू", "skip": "स्किप", "start": "स्टार्ट", "install": "इंस्टॉल", "update": "अपडेट",
    ]
}
