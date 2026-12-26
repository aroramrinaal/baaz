// The three small jobs of the first scene, one in each language: what is asked, and in which app.

import CoreGraphics

enum AskJob: CaseIterable {
    case list, chai, music

    var request: String {
        switch self {
        case .list: "Add sunscreen to my list"
        case .chai: "कल 5 बजे Priya के साथ chai"
        case .music: "Kuch calm sa music chalao"
        }
    }

    var app: DemoApp {
        switch self {
        case .list: .notes
        case .chai: .calendar
        case .music: .music
        }
    }

    /// What ends up in the app.
    var result: String { self == .list ? "Sunscreen" : "Chai with Priya" }

    /// What the bar says while Baaz is at it.
    var doing: String {
        switch self {
        case .list: "Type “\(result)” in Notes"
        case .chai: "Add event “\(result)”"
        case .music: "Click “Play” in Music"
        }
    }

    /// Where the app's window is on the stage.
    var place: CGRect {
        switch self {
        case .list: CGRect(x: 0, y: 0, width: 212, height: 192)
        case .chai: CGRect(x: 218, y: 16, width: 214, height: 192)
        case .music: CGRect(x: 66, y: 222, width: 300, height: 94)
        }
    }

    /// Where Baaz's pointer clicks. An event is written straight into the calendar, without it.
    var spot: CGPoint? {
        switch self {
        case .list: CGPoint(x: 152, y: 156)
        case .chai: nil
        case .music: CGPoint(x: 341, y: 287)
        }
    }
}
