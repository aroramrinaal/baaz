// The falcon in the menu bar with what stands beside it. At rest it is alone and of one colour, like every other icon
// there. While Baaz is awake its eye is amber and it sits in a small pill.

import SwiftUI

struct LivingIcon: View {
    let mood: IconMood, meter: VoiceMeter
    /// There is no room for words.
    var isTight = false
    /// The copy that is measured or drawn: nothing moves in it, and it is as wide as it needs.
    var isStill = false
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 5) {
            MenuFalcon(isAwake: mood.isAwake, breathes: isAtWork && !isStill)
                .frame(width: IconStyle.falcon, height: IconStyle.falcon)
            IconAside(mood: mood, meter: meter, isTight: isTight, isStill: isStill)
        }
        .padding(.leading, 5)
        .padding(.trailing, mood.canStop ? 2 : mood.isAwake ? 8 : 5)
        .frame(maxWidth: isStill || !mood.canStop ? nil : .infinity, alignment: .leading)
        .frame(height: IconStyle.height)
        .background { if mood.isAwake { Capsule().fill(.primary.opacity(IconStyle.pill(contrast))) } }
        .fixedSize(horizontal: isStill || !mood.canStop, vertical: true)
        .frame(maxWidth: isStill ? nil : .infinity, alignment: .leading)
        .animation(isStill || reduceMotion ? nil : .easeOut(duration: 0.18), value: mood)
        .accessibilityHidden(true)  // the button around it says it all
    }

    private var isAtWork: Bool {
        switch mood {
        case .starting, .working: true
        default: false
        }
    }
}
