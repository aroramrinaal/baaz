// Something on the screen that can be pressed or typed in, as accessibility describes it.
// What a text field holds is never part of it.

import ApplicationServices

struct Control {
    let element: AXUIElement
    let role: String
    let label: String
    let frame: CGRect
    var isSecure = false
    /// Whether a checkbox or a switch is on.
    var state = ""

    var center: CGPoint { CGPoint(x: frame.midX, y: frame.midY) }
    var isField: Bool { Self.fields.contains(role) || isSecure }

    static let fields: Set<String> = ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField", "AXSecureTextField"]
    static let toggles: Set<String> = ["AXCheckBox", "AXRadioButton", "AXSwitch"]

    /// The role in a word, for matching "… link" and for the brain.
    var kind: String { Self.kind(role: role, isSecure: isSecure) }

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
        case .option: ["option", "menu item", "menu button", "checkbox", "row"].contains(kind)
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
}
