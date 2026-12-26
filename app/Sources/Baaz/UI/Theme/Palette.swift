// Baaz's colours: white glass, black ink, greys between them, and a little amber.
// Amber means one thing, that Baaz is awake: the falcon's eye, the caret, the step under way.
// There is only a light look; the windows ask for it, whatever the Mac is set to.

import SwiftUI

enum Palette {
    /// The white over the frost: thick enough for ink to read, and thinner towards the bottom.
    static let film = LinearGradient(colors: [.white.opacity(0.68), .white.opacity(0.5)], startPoint: .top, endPoint: .bottom)
    static let ink = Color(hex: 0x1A1A1A)
    static let softInk = Color(hex: 0x505050)
    static let amber = Color(hex: 0xE58A3C)
    static let alarm = Color(hex: 0xB4442E)

    /// Behind chips, replies and step marks.
    static let well = Color.black.opacity(0.05)
    static let thread = Color.black.opacity(0.12)
    static let edge = Color.black.opacity(0.08)

    static let coal = LinearGradient(colors: [Color(hex: 0x3A3A3A), Color(hex: 0x161616)], startPoint: .top, endPoint: .bottom)
    static let paper = LinearGradient(colors: [.white, Color(hex: 0xF3F3F3)], startPoint: .top, endPoint: .bottom)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
