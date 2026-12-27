// Something on the screen that can be pressed or typed in, as accessibility describes it.
// What a text field holds is part of it only in a detailed walk, for the live loop, which sees the
// screen anyway; what a password field holds never is.

import ApplicationServices

struct Control {
    let element: AXUIElement
    let role: String
    let label: String
    let frame: CGRect
    var isSecure = false
    /// Whether a checkbox or a switch is on.
    var state = ""
    /// It is there but may not be changed now, and what stands beside it about that.
    var isGreyed = false, note = ""
    /// Only from a detailed walk: what a field holds, the open menu or popover it is in, which way to
    /// scroll when it is out of view, and the part of the screen it can show in.
    var value = "", layer = "", away = "", clip = CGRect.infinite
    /// What else it could be called, when it has no name.
    var hint = ""
    /// What it is for, when its own name does not say so, and that it is a file rather than a button.
    var called = "", isFile = false
    /// In a web page, and which of several of its name it is, by what stands beside it.
    var isInPage = false, about = ""
    /// How the model and the user hear of it.
    var title: String { [called, label, hint].first { !$0.isEmpty } ?? "" }
    /// The app it belongs to, when that is not the one in front.
    var owner: pid_t?

    /// The middle of the part that shows: half a field below the edge is still a field.
    var visibleCenter: CGPoint? {
        let shown = frame.intersection(clip)
        return shown.isNull || shown.width < 2 || shown.height < 2 ? nil : CGPoint(x: shown.midX, y: shown.midY)
    }
    var center: CGPoint { CGPoint(x: frame.midX, y: frame.midY) }
    var isField: Bool { Self.fields.contains(role) || isSecure }

    static let fields: Set<String> = ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField", "AXSecureTextField"]
    static let toggles: Set<String> = ["AXCheckBox", "AXRadioButton", "AXSwitch"]

    /// The role in a word, for matching "… link" and for the brain.
    var kind: String { isFile ? "file" : Self.kind(role: role, isSecure: isSecure) }

    static func kind(role: String, isSecure: Bool) -> String {
        switch role {
        case "AXButton": "button"
        case "AXLink": "link"
        case "AXMenuButton", "AXPopUpButton": "menu button"
        case "AXCheckBox": "checkbox"
        case "AXSwitch": "switch"
        case "AXRadioButton": "option"
        case "AXTab", "AXTabButton": "tab"
        case "AXMenuItem", "AXMenuBarItem": "menu item"
        case "AXRow", "AXCell": "row"
        case "AXImage": "icon"
        case "AXStaticText", "AXHeading": "text"
        case "AXSlider": "slider"
        case "AXIncrementor": "stepper"
        case "AXDateTimeArea", "AXDateField", "AXTimeField": "date or time"
        case "AXDockItem": "app in the Dock"
        default: isSecure ? "password field" : fields.contains(role) ? "text field" : "item"
        }
    }

    func fits(_ wanted: Target.Kind) -> Bool {
        switch wanted {
        case .button: ["button", "menu button", "icon"].contains(kind)
        case .link: kind == "link"
        case .icon: ["icon", "button", "menu button", "link"].contains(kind)
        // Tabs are radio buttons to most apps.
        case .tab: ["tab", "option", "button", "link"].contains(kind)
        case .checkbox: ["checkbox", "switch"].contains(kind)
        case .menu: ["menu item", "menu button"].contains(kind)
        case .option: ["option", "menu item", "menu button", "checkbox", "switch", "row"].contains(kind)
        case .field: isField
        }
    }
}

/// What one look at the app in front found.
struct Scene {
    var controls: [Control] = []
    var window = CGRect.zero
    var title = ""
    /// What a dialog in front says; empty when there is none.
    var dialog = ""
    var hasPage = false
    /// What has the keyboard, and whether there was more than could be read; from a detailed walk.
    var focused: AXUIElement?
    /// Where the caret stands in it, which hardly shows in a picture.
    var caret = ""
    var isCut = false
    var scrolls: [ScrollState] = []
    /// About the page in it, when there is one.
    var page: PageNews?
}

struct PageNews {
    let address: String, headings: [String], isLoaded: Bool
    /// The words that show, so that a new total or an error message is noticed without looking at the picture.
    var texts: [String] = []
}
