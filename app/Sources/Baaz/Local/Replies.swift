// What Baaz says about a local step, in the language of the request.

import Foundation

struct Replies {
    let tongue: Tongue

    private func say(_ english: String, _ hinglish: String, _ hindi: String) -> String {
        switch tongue {
        case .english: english
        case .hinglish: hinglish
        case .hindi: hindi
        }
    }

    // Apps
    func opened(_ app: String) -> String { say("\(app) is open.", "\(app) khul gaya.", "\(app) खुल गया।") }
    func didNotOpen(_ app: String) -> String { say("\(app) did not open.", "\(app) nahi khula.", "\(app) नहीं खुला।") }
    func didNotComeUp(_ app: String) -> String { say("I asked for \(app), but it has not come to the front.", "\(app) kholne ko kaha, par woh saamne nahi aaya.", "\(app) खोलने को कहा, पर वह सामने नहीं आया।") }
    func searched(_ what: String) -> String { say("Here are the results for “\(what)”.", "“\(what)” ke results saamne hain.", "“\(what)” के नतीजे सामने हैं।") }
    func hasQuit(_ app: String) -> String { say("\(app) is closed.", "\(app) band ho gaya.", "\(app) बंद हो गया।") }
    func wasNotOpen(_ app: String) -> String { say("\(app) was not open.", "\(app) khula hi nahi tha.", "\(app) खुला ही नहीं था।") }
    func stillOpen(_ app: String) -> String { say("I asked \(app) to quit, but it is still open. It may be asking you something.", "\(app) ko band hone ko kaha, par woh abhi bhi khula hai. Shayad kuch pooch raha hai.", "\(app) को बंद होने को कहा, पर वह अभी भी खुला है। शायद कुछ पूछ रहा है।") }

    // Buttons, keys and text
    func pressed(_ label: String) -> String { say("Clicked “\(label)”.", "“\(label)” daba diya.", "“\(label)” दबा दिया।") }
    func pressedNothing(_ label: String) -> String { say("I clicked “\(label)”, but nothing seems to have changed.", "“\(label)” dabaya, par kuch badla hua nahi dikh raha.", "“\(label)” दबाया, पर कुछ बदला हुआ नहीं दिख रहा।") }
    var typed: String { say("Typed it.", "Type kar diya.", "टाइप कर दिया।") }
    var typedNothing: String { say("I typed it, but it does not seem to have arrived.", "Type kiya, par likha hua dikh nahi raha.", "टाइप किया, पर लिखा हुआ दिख नहीं रहा।") }
    var typedPartly: String { say("I stopped typing when you took over, so part of it is missing.", "Aapne beech mein kaam sambhala, isliye type karna rok diya. Kuch hissa baaki hai.", "आपने बीच में काम सँभाला, इसलिए टाइप करना रोक दिया। कुछ हिस्सा बाक़ी है।") }
    var secure: String { say("That is a password field. Please type there yourself.", "Yeh password ki jagah hai. Yahan aap khud type kijiye.", "यह पासवर्ड की जगह है। यहाँ आप ख़ुद टाइप कीजिए।") }
    var done: String { say("Done.", "Ho gaya.", "हो गया।") }
    func sent(_ keys: String) -> String { say("Pressed \(keys). I can’t see whether it changed anything.", "\(keys) daba diya. Kuch badla ya nahi, yeh dikh nahi raha.", "\(keys) दबा दिया। कुछ बदला या नहीं, यह दिख नहीं रहा।") }
    func nothing(_ keys: String) -> String { say("I pressed \(keys), but nothing seems to have changed.", "\(keys) dabaya, par kuch badla hua nahi dikh raha.", "\(keys) दबाया, पर कुछ बदला हुआ नहीं दिख रहा।") }
    var notCopied: String { say("Nothing was copied. Is something selected?", "Kuch copy nahi hua. Kya kuch select kiya hua hai?", "कुछ कॉपी नहीं हुआ। क्या कुछ सेलेक्ट किया हुआ है?") }
    var didNotScroll: String { say("It did not move. This may be the end.", "Page hila nahi. Shayad yahin tak hai.", "पेज हिला नहीं। शायद यहीं तक है।") }
    var scrolled: String { say("Scrolled.", "Scroll kar diya.", "स्क्रॉल कर दिया।") }
    func tabClosed(_ title: String) -> String { say("Closed the tab “\(title)”.", "“\(title)” tab band kar diya.", "“\(title)” टैब बंद कर दिया।") }
    func tabShown(_ title: String) -> String { say("“\(title)” is in front.", "“\(title)” saamne hai.", "“\(title)” सामने है।") }
    var windowClosed: String { say("The window is closed.", "Window band ho gayi.", "विंडो बंद हो गई।") }
    var windowStays: String { say("I pressed the close button, but the window is still there. It may be asking you something.", "Close button dabaya, par window abhi bhi hai. Shayad kuch pooch rahi hai.", "क्लोज़ बटन दबाया, पर विंडो अभी भी है। शायद कुछ पूछ रही है।") }

    // The Mac itself
    func volume(_ level: Int) -> String { say("Volume is at \(level)%.", "Volume ab \(level)% hai.", "वॉल्यूम अब \(level)% है।") }
    var muted: String { say("Muted.", "Mute kar diya.", "म्यूट कर दिया।") }
    var unmuted: String { say("Sound is on again.", "Awaaz wapas aa gayi.", "आवाज़ वापस आ गई।") }
    var noVolume: String { say("Your Mac can’t set the volume of this speaker or screen. Use its own buttons.", "Is speaker ya screen ka volume Mac se nahi badalta. Uske apne button se kijiye.", "इस स्पीकर या स्क्रीन का वॉल्यूम मैक से नहीं बदलता। उसके अपने बटन से कीजिए।") }
    func brightness(up: Bool) -> String { up ? say("Turned it brighter.", "Brightness badha di.", "ब्राइटनेस बढ़ा दी।") : say("Turned it darker.", "Brightness kam kar di.", "ब्राइटनेस कम कर दी।") }
    var nothingPlays: String { say("Nothing is playing.", "Kuch chal nahi raha.", "कुछ चल नहीं रहा।") }
    var screenshot: String { say("Took a screenshot. It is where your screenshots go.", "Screenshot le liya. Wahin hai jahan aapke screenshot jaate hain.", "स्क्रीनशॉट ले लिया। वहीं है जहाँ आपके स्क्रीनशॉट जाते हैं।") }

    // Asking first
    func mayPress(_ label: String, in app: String) -> String { say("Click “\(label)” in \(app)?", "\(app) mein “\(label)” dabaa doon?", "\(app) में “\(label)” दबा दूँ?") }
    func mayPressKeys(_ keys: String, in app: String) -> String { say("Press \(keys) in \(app)?", "\(app) mein \(keys) dabaa doon?", "\(app) में \(keys) दबा दूँ?") }
    func mayDelete(_ title: String) -> String { say("Delete “\(title)”?", "“\(title)” delete kar doon?", "“\(title)” मिटा दूँ?") }
    func mayQuit(_ app: String) -> String { say("Quit \(app)?", "\(app) band kar doon?", "\(app) बंद कर दूँ?") }
    var yes: String { say("Yes", "Haan", "हाँ") }
    var no: String { say("No", "Nahi", "नहीं") }
    var left: String { say("All right, I left it.", "Theek hai, nahi kiya.", "ठीक है, नहीं किया।") }
    var noAnswer: String { say("No answer, so I left it.", "Jawab nahi mila, isliye nahi kiya.", "जवाब नहीं मिला, इसलिए नहीं किया।") }
}
