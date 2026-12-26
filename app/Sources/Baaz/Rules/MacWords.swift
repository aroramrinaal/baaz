// The words for the Mac itself: volume, brightness, what is playing, a screenshot, full screen. They are
// kept apart from the Lexicon, because most of them ("sound", "play", "full") mean something else elsewhere;
// here every word of the request has to be one of them.

import Foundation

enum MacWord: Hashable {
    case volume, brightness, song, music, video, screenshot, screen, full, fullscreen, window
    case up, down, set, on, off, mute, unmute, play, resume, pause, next, previous, take, leave
    case little, lot, more, until
    case number(Int)
    case small

    static func read(_ words: [Word]) -> [MacWord]? {
        var all: [MacWord] = []
        for word in words {
            guard !word.quoted else { return nil }
            if let number = NumberWords.read(word.plain) {
                // "Sixty five" comes as two words.
                if case .number(let tens)? = all.last, tens >= 20, tens % 10 == 0, tens < 100, (1...9).contains(number) { all[all.count - 1] = .number(tens + number) } else { all.append(.number(number)) }
            } else if let known = list[word.plain] {
                all += known
            } else if Lexicon.doing.contains(word.plain) || Lexicon.giving.contains(word.plain), !all.isEmpty {
                continue
            } else { return nil }
        }
        return all
    }

    private static let list: [String: [MacWord]] = {
        var all: [String: [MacWord]] = [:]
        for (meaning, words) in table { for word in words.split(separator: " ") { all[Spelling.plain(String(word))] = meaning } }
        return all
    }()

    private static let table: [([MacWord], String)] = [
        ([.volume], "volume sound awaaz awaz awaaj aawaz aavaaz avaaz वॉल्यूम वाल्यूम आवाज़ साउंड"),
        ([.brightness], "brightness roshni ब्राइटनेस रोशनी"),
        ([.song], "song songs track gaana gana gaane gane playback गाना गाने सॉन्ग"),
        ([.music], "music म्यूज़िक संगीत"),
        ([.video], "video वीडियो विडियो"),
        ([.screenshot], "screenshot screenshots स्क्रीनशॉट"),
        ([.screen], "screen स्क्रीन"),
        ([.full], "full max maximum poora poori फुल पूरा पूरी"),
        ([.fullscreen], "fullscreen फुलस्क्रीन"),
        ([.window], "window app विंडो"),

        ([.volume, .up], "louder"),
        ([.volume, .down], "quieter softer"),
        ([.up], "up increase raise badhao badha badhaao badhaiye badhaen tez upar बढ़ाओ बढ़ा बढ़ाइए बढ़ाएं तेज़ ऊपर"),
        ([.down], "down decrease lower reduce kam ghatao ghata ghataiye dheere dheema dheemi neeche कम घटाओ घटा धीमा धीमी धीरे नीचे"),
        ([.set], "set turn make put change rakho rakh सेट रखो रख"),
        ([.on], "on chalu chaalu चालू ऑन"),
        ([.off], "off band bandh बंद बन्द ऑफ"),
        ([.mute], "mute म्यूट"),
        ([.unmute], "unmute अनम्यूट"),
        ([.play], "play chalao chala bajao baja lagao laga प्ले चलाओ चला बजाओ लगाओ"),
        ([.resume], "resume unpause रिज़्यूम"),
        ([.pause], "pause stop roko rok ruko पॉज़ रोको रोक स्टॉप"),
        ([.next], "next skip agla agle agli अगला अगले नेक्स्ट"),
        ([.previous], "previous pichla pichle pichhla पिछला पिछले"),
        ([.take], "take capture lelo kheencho kheench khicho khich lo le लो ले खींचो खींच"),
        ([.leave], "exit leave quit bahar niklo nikal hatao बाहर निकलो हटाओ"),

        ([.little], "little bit slightly thoda thodi thora थोड़ा थोड़ी"),
        ([.lot], "lot much bahut bohot kaafi zyada jyada बहुत काफ़ी ज़्यादा"),
        ([.more], "more aur और"),
        ([.until], "to tak at तक"),
        ([.small], "the a an this it my of in is iss yeh ko ka ki ke par pe se mein mac computer percent pratishat % go jao enter इस यह को का की के पर पे से में मैक प्रतिशत परसेंट जाओ"),
    ]
}
