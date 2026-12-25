// The press animation shared by Baaz's buttons.

import SwiftUI

struct Pressable: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.settle, value: configuration.isPressed)
    }
}
