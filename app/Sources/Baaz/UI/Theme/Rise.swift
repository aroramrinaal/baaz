// How a card arrives: it comes up from behind the bar and settles over it. It leaves faster,
// without a bounce.

import SwiftUI

extension AnyTransition {
    static let rise = AnyTransition.asymmetric(
        insertion: .opacity.animation(.easeOut(duration: 0.2))
            .combined(with: .scale(scale: 0.94, anchor: .bottom))
            .combined(with: .offset(y: 52)),
        removal: .opacity.combined(with: .scale(scale: 0.96, anchor: .bottom)).combined(with: .offset(y: 16))
            .animation(.smooth(duration: 0.26))
    )
}
