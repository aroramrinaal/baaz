// The words the rules know, by idea and language. Spellings differ a lot in Hinglish, so each is listed;
// Devanagari may be written here with or without the nukta. Words not listed are unknown on purpose.

import Foundation

enum Lexicon {
    struct Entry { let idea: Idea, tongue: Tongue }

    static func look(up word: String) -> Entry? { entries[word] }

    /// karo, kar, करो: they make a verb of the word before them.
    static let doing = set("karo kar kare karen karein kariye karie kijiye kijie karna kardo krdo karde kardena kr kro krna करो कर करें करे करिए करिये कीजिए कीजिये करना करदो करदे")
    /// do, dena, दो: they follow a Hindi verb. Anywhere else "do" is the number two.
    static let giving = set("do de dena dijiye dijie dijiyega dein doge denge lo lena lijiye दो दे देना दीजिए दीजिये दें दोगे देंगे लो लेना लीजिए")
    static let joining = set("and then aur phir fir & और फिर एंड")
    static let negating = set("mat na nahi nahin nai not don't dont never without bina no मत न ना नहीं बिना")

    private static func set(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Spelling.plain(String($0)) }) }

    private static let entries: [String: Entry] = {
        var all: [String: Entry] = [:]
        for (idea, english, hinglish, hindi) in list {
            for (tongue, words) in [(Tongue.english, english), (.hinglish, hinglish), (.hindi, hindi)] {
                for word in set(words) { all[word] = Entry(idea: idea, tongue: tongue) }
            }
        }
        return all
    }()

    private static let list: [(Idea, String, String, String)] = [
        (.open, "open launch", "kholo khol kholna kholiye kholie kholiyega kholen kholein khole kholdo kholde", "खोलो खोल खोलना खोलिए खोलिये खोलें खोले खोलदो ओपन लॉन्च लांच"),
        (.run, "start", "chalu chaalu chalao chala chalaiye shuru", "चालू चलाओ चला चलाइए चलाएं शुरू स्टार्ट"),
        (.go, "go", "jao ja jaao jaiye jaana jana chalo badho", "जाओ जा जाइए जाइये जाएं जाना चलो बढ़ो"),
        (.change, "switch", "", "स्विच"),
        (.close, "close shut", "band bandh", "बंद बन्द क्लोज क्लोज़"),
        (.quit, "quit exit", "", "क्विट एग्जिट"),
        (.scroll, "scroll", "", "स्क्रॉल स्क्रोल"),
        (.zoom, "zoom", "", "ज़ूम"),
        (.click, "click tap", "", "क्लिक टैप"),
        (.press, "press hit push", "dabao daba dabaao dabaiye dabaen dabaye dabana", "दबाओ दबा दबाइए दबाइये दबाएं दबाएँ दबाये दबाना प्रेस"),
        (.type, "type", "", "टाइप"),
        (.write, "write", "likho likh likhna likhiye likhen", "लिखो लिख लिखना लिखिए लिखिये लिखें"),
        (.find, "find", "dhoondo dhundo dhoondho dhundho dhoondh dhund khojo khoj", "ढूंढो ढूँढो ढूंढ ढूंढें खोजो खोज खोजें फाइंड"),
        (.visit, "visit", "", "विज़िट"),
        (.reload, "reload refresh", "", "रीलोड रिलोड रिफ्रेश रीफ्रेश"),
        (.load, "load", "", "लोड"),
        (.minimise, "minimise minimize", "", "मिनिमाइज़ मिनिमाइस"),
        (.undo, "undo", "", "अनडू अनडु"),
        (.redo, "redo", "", "रीडू रीडु"),
        (.copy, "copy", "", "कॉपी कापी"),
        (.paste, "paste", "", "पेस्ट"),
        (.cut, "cut", "kaat kaato", "कट काट काटो"),
        (.select, "select", "", "सेलेक्ट सिलेक्ट"),
        (.save, "save", "", "सेव"),
        (.stop, "stop cancel", "ruko ruk rukiye rukna roko rok bas", "रुको रुक रुकिए रुकिये रोको रोक बस स्टॉप कैंसल कैंसिल"),
        (.make, "make create", "banao bana", "बनाओ बना"),

        (.tab, "tab", "", "टैब"),
        (.window, "window", "", "विंडो विन्डो"),
        (.app, "app application", "", "ऐप एप ऐप्लिकेशन एप्लिकेशन"),
        (.page, "page webpage", "", "पेज"),
        (.file, "file document", "", "फ़ाइल डॉक्यूमेंट"),
        (.selection, "selection selected text", "", "टेक्स्ट"),
        (.this, "the this that it current", "is iss ye yeh isko ise yahi", "इस यह ये इसको इसे"),
        (.one, "a an another one", "ek", "एक"),
        (.all, "all everything", "sab sabhi saara sara kuch", "सब सभी सारा कुछ ऑल"),
        (.here, "here", "yahan yahaan idhar", "यहाँ इधर"),

        (.up, "up", "upar oopar uper ooper", "ऊपर उपर अप"),
        (.down, "down", "neeche niche neechey nichey neche", "नीचे निचे डाउन"),
        (.top, "top", "", "टॉप"),
        (.bottom, "bottom end", "ant", "अंत बॉटम"),
        (.back, "back", "peeche piche pichhe peechhe", "पीछे पिछे बैक"),
        (.returning, "", "wapas vapas waapas wapis", "वापस वापिस"),
        (.forward, "forward", "aage", "आगे फॉरवर्ड"),
        (.next, "next", "agla agle agli", "अगला अगले अगली नेक्स्ट"),
        (.previous, "previous prev", "pichla pichle pichli pichhla pichhle pichhli", "पिछला पिछले पिछली"),
        (.new, "new", "naya nayi naye nya", "नया नई नयी नए नये न्यू"),
        (.again, "again", "dobara dubara", "दोबारा दुबारा"),
        (.inward, "in", "", "इन"),
        (.outward, "out", "", "आउट"),
        (.little, "little bit slightly", "thoda thora thodi thodaa", "थोड़ा थोड़ी"),
        (.lot, "lot far much", "zyada jyada zyaada jyaada bahut bohot kaafi kafi", "ज़्यादा ज्यादा बहुत काफ़ी"),
        (.more, "more", "aur", "और"),
        (.less, "", "kam", "कम"),
        (.most, "", "sabse ekdum bilkul", "सबसे एकदम बिल्कुल बिलकुल"),
        (.until, "", "tak", "तक"),
        (.particle, "to on of at", "par pe pr mein me main ko ka ke ki se sa", "पर पे में मे को का के की से सा"),
    ]
}
