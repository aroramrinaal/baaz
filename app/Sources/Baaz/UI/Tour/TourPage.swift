// The tour's pages: what each one says under its scene.

enum TourPage: Int, CaseIterable, Identifiable {
    case ask, act, talk

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .ask: "Welcome to Baaz"
        case .act: "It does the clicking"
        case .talk: "Or just say it"
        }
    }

    var words: String {
        switch self {
        case .ask: "A falcon that works your Mac for you. Press ⌥Space anywhere and ask, in English, हिन्दी or Hinglish."
        case .act: "Baaz looks at your screen, then clicks and types with a pointer of its own. Esc stops it at any time."
        case .talk: "Hold ⌥Space and talk. Baaz listens only while you hold the keys, and answers when it is done."
        }
    }

    var next: TourPage? { TourPage(rawValue: rawValue + 1) }

    /// Where the tour begins: on its first page, or on the one `--page 2` asks for, for pictures.
    static var opening: TourPage { TourPage(rawValue: Int(Arguments.number("page", 1)) - 1) ?? .ask }
}
