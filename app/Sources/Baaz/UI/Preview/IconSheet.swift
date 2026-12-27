// Draws the falcon of the menu bar in all its moods, each between its usual neighbours, on a dark and a light bar.

import AppKit
import SwiftUI

@MainActor enum IconSheet {
    private struct Row: Identifiable {
        let name: String, mood: IconMood
        var level = 0.0, isTight = false
        var id: String { name }
    }

    private static let rows = [
        Row(name: "Resting", mood: .resting),
        Row(name: "Microphone turning on", mood: .listening(isReady: false)),
        Row(name: "Listening, silence", mood: .listening(isReady: true)),
        Row(name: "Listening, soft", mood: .listening(isReady: true), level: 0.4),
        Row(name: "Listening, loud", mood: .listening(isReady: true), level: 0.95),
        Row(name: "Last words on their way", mood: .finishing),
        Row(name: "Nothing heard", mood: .unheard(IconWords.of(.nothingHeard))),
        Row(name: "Starting up", mood: .starting),
        Row(name: "In Safari", mood: .working(ShortName.of("Safari"))),
        Row(name: "In System Settings", mood: .working(ShortName.of("System Settings"))),
        Row(name: "In Affinity Designer 2 Trial", mood: .working(ShortName.of("Affinity Designer 2 Trial"))),
        Row(name: "In one very long word", mood: .working(ShortName.of("Superlongapplicationname"))),
        Row(name: "In a Hindi app", mood: .working(ShortName.of("कैलकुलेटर"))),
        Row(name: "In an app without a name", mood: .working("")),
        Row(name: "You use the Mac", mood: .paused),
        Row(name: "Waiting for your answer", mood: .asking),
        Row(name: "Done", mood: .done),
        Row(name: "Did not work", mood: .failed),
        Row(name: "Permission missing", mood: .trouble(IconWords.of(.permission(.control)))),
        Row(name: "No internet", mood: .trouble(IconWords.of(.voice(.offline)))),
        Row(name: "No room, working", mood: .working("Safari"), isTight: true),
        Row(name: "No room, trouble", mood: .trouble("Offline"), isTight: true),
    ]

    static func draw(to file: String) {
        _ = NSApplication.shared
        let renderer = ImageRenderer(content: sheet)
        renderer.scale = 2.5
        guard let image = renderer.cgImage, let picture = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { fail("The icons cannot be drawn") }
        do { try picture.write(to: URL(fileURLWithPath: file)) } catch { fail("Cannot write \(file)") }
    }

    private static var sheet: some View {
        VStack(spacing: 5) {
            ForEach(rows) { row in
                HStack(spacing: 8) {
                    Text(row.name).font(.system(size: 11)).foregroundStyle(.black).frame(width: 160, alignment: .trailing)
                    bar(row, .dark, on: Color(hex: 0x2A3046))
                    bar(row, .light, on: Color(hex: 0xDCE3EC))
                }
            }
        }
        .padding(12)
        .background(.white)
    }

    private static func bar(_ row: Row, _ look: ColorScheme, on ground: Color) -> some View {
        let meter = VoiceMeter()
        meter.show(row.level)
        return HStack(spacing: 14) {
            Spacer(minLength: 0)
            Image(systemName: "cube.fill")
            LivingIcon(mood: row.mood, meter: meter, isTight: row.isTight, isStill: true)
            Image(systemName: "speaker.wave.2.fill")
            Image(systemName: "wifi")
            Text("3:20 PM").font(.system(size: 13, weight: .medium))
        }
        .font(.system(size: 14))
        .foregroundStyle(.primary)
        .padding(.horizontal, 12)
        .frame(width: 370, height: 30)
        .background(ground)
        .environment(\.colorScheme, look)
    }
}
