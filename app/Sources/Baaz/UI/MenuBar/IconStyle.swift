// Sizes and colours of the falcon in the menu bar and of what stands beside it.

import AppKit
import SwiftUI

enum IconStyle {
    static let height: CGFloat = 22, falcon: CGFloat = 18
    /// The longest a name may be. Room in the menu bar is short, and on a notched Mac shorter still.
    static let nameWidth: CGFloat = 100
    /// Where a click means the square: more than it looks, since it is small.
    static let stopReach: CGFloat = 26
    static let letters = NSFont.systemFont(ofSize: 12.5, weight: .medium)

    private static let deepAmber = Color(hex: 0xC4681A)
    /// For what lies on the menu bar: Baaz's amber is too pale for a light one.
    static func amber(_ look: ColorScheme) -> Color { look == .dark ? Palette.amber : deepAmber }
    /// The eye lies on the hood, which is light on a dark menu bar and dark on a light one.
    static func eye(_ look: ColorScheme) -> Color { look == .dark ? deepAmber : Color(hex: 0xF39A45) }

    static func pill(_ contrast: ColorSchemeContrast) -> Double { contrast == .increased ? 0.32 : 0.14 }
}
