// Hello, and the things Baaz needs. Each row is ticked by itself once it is allowed.

import SwiftUI

struct WelcomeView: View {
    var start: () -> Void
    @State private var granted = Self.allowed

    private static var allowed: Set<Permission> { Set(Permission.allCases.filter(\.isGranted)) }
    private var ready: Bool { Permission.allCases.allSatisfy { granted.contains($0) || $0.isOptional } }

    var body: some View {
        VStack(spacing: 0) {
            hello
            VStack(spacing: 10) {
                ForEach(Permission.allCases) { PermissionRow(permission: $0, granted: granted.contains($0)) { granted = Self.allowed } }
            }
            .padding(.horizontal, 24).padding(.top, 22)
            footer
        }
        .frame(width: 480)
        .task {
            repeat {
                granted = Self.allowed
            } while (try? await Task.sleep(for: .seconds(1))) != nil
        }
        .animation(.settle, value: granted)
    }

    private var hello: some View {
        VStack(spacing: 12) {
            LivingFalcon(cues: FalconCues(open: true, outcome: ready ? .done : nil), size: 72)
            Text("Namaste, I’m Baaz")
                .font(.system(size: 31, weight: .regular, design: .serif))
            Text("Tell me what to do on your Mac, in English, हिन्दी or Hinglish.")
                .font(.system(size: 13.5))
        }
        .foregroundStyle(Palette.ink)
        .padding(.top, 44).padding(.bottom, 20)
        .frame(maxWidth: .infinity)
        .background {
            LinearGradient(colors: [Palette.amber.opacity(0.16), Palette.amber.opacity(0)], startPoint: .top, endPoint: .bottom)
        }
    }

    private var footer: some View {
        HStack {
            Text(ready ? granted.contains(.microphone) ? "All set. Hold ⌥Space and talk, or tap it and type." : "All set. ⌥Space calls me from anywhere." : "macOS may ask you to reopen Baaz after you allow something.")
                .font(.system(size: 11.5))
                .foregroundStyle(Palette.softInk)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            PillButton(title: ready ? "Start" : "Later", look: ready ? .coal : .paper, action: start)
        }
        .padding(24)
    }
}
