// The questions of the gate, next to the ones the local steps ask.

import Foundation

extension Replies {
    /// `mayGo` only names what the screen says; the model's own words are never in a question.
    func mayGo(_ deed: Deed, at place: Place, sendsLines: Bool = false) -> String {
        let app = place.about.isEmpty ? place.appName : "\(pick("the Dock, for", "Dock, yaani", "डॉक, यानी")) \(place.about)", spot = place.spot
        switch deed {
        case .press:
            return spot.label.isEmpty || spot.sort != .control ? mayPressUnknown(in: app) : mayPress(Self.short(spot.label), in: app)
        case .drop(let from):
            return mayDrop(Self.short(from.spot.label), on: Self.short(place.spot.label), in: app)
        case .key(let chord):
            if chord.key == "return", sendsLines || spot.isField { return mayReturn(Narrator.keys(chord.keys), in: app) }
            if ["return", "space"].contains(chord.key), !spot.label.isEmpty, spot.sort == .control { return mayPress(Self.short(spot.label), in: app) }
            return mayPressKeys(Narrator.keys(chord.keys), in: app)
        case .write:
            return spot.isSecure ? mayTypeSecret(in: app) : mayType(in: app)
        }
    }

    private static func short(_ label: String) -> String { label.count > 80 ? label.prefix(79) + "…" : label }

    private func pick(_ english: String, _ hinglish: String, _ hindi: String) -> String {
        switch tongue {
        case .english: english
        case .hinglish: hinglish
        case .hindi: hindi
        }
    }

    private func mayPressUnknown(in app: String) -> String {
        pick("Click where I’m pointing in \(app)? I can’t tell what it does.", "\(app) mein jahan ishara hai, wahan click karoon? Samajh nahi aa raha ki yeh kya karega.", "\(app) में जहाँ इशारा है, वहाँ क्लिक करूँ? समझ नहीं आ रहा कि यह क्या करेगा।")
    }
    private func mayReturn(_ keys: String, in app: String) -> String {
        pick("Press \(keys) in \(app)? It may send what is written.", "\(app) mein \(keys) dabaa doon? Jo likha hai, woh chala ja sakta hai.", "\(app) में \(keys) दबा दूँ? जो लिखा है, वह चला जा सकता है।")
    }
    private func mayDrop(_ what: String, on target: String, in app: String) -> String {
        if what.isEmpty || target.isEmpty { return pick("Drag this to where I’m pointing in \(app)?", "Ise \(app) mein wahan le jaoon jahan ishara hai?", "इसे \(app) में वहाँ ले जाऊँ जहाँ इशारा है?") }
        return pick("Drag “\(what)” to “\(target)”?", "“\(what)” ko “\(target)” par le jaoon?", "“\(what)” को “\(target)” पर ले जाऊँ?")
    }
    private func mayType(in app: String) -> String {
        pick("Type here in \(app)? I can’t see a text field.", "\(app) mein yahan type karoon? Likhne ki jagah dikh nahi rahi.", "\(app) में यहाँ टाइप करूँ? लिखने की जगह दिख नहीं रही।")
    }
    private func mayTypeSecret(in app: String) -> String {
        pick("Type into the password field in \(app)?", "\(app) mein password ki jagah type karoon?", "\(app) में पासवर्ड की जगह टाइप करूँ?")
    }
}
