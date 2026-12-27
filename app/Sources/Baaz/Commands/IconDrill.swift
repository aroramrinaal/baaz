// Stories for the falcon in the menu bar: what is going on and for how long, and all that it may show of it. They run
// ten times as fast as life. The names of apps are checked here too.

import Foundation

@MainActor enum IconDrill {
    private typealias Beat = (mood: IconMood, end: IconMood?, seconds: Double)
    private static let speed = 10.0

    private static func at(_ mood: IconMood, _ seconds: Double, end: IconMood? = nil) -> Beat { (mood, end, seconds) }

    private static let stories: [(name: String, beats: [Beat], shows: [IconMood])] = [
        ("a task shows its app, then how it ended", [at(.working("Notes"), 2), at(.resting, 2.5, end: .done)], [.working("Notes"), .done, .resting]),
        ("a task that fails", [at(.working("Notes"), 2), at(.resting, 2.5, end: .failed)], [.working("Notes"), .failed, .resting]),
        ("a task that is over at once does not show", [at(.working("Notes"), 0.1), at(.resting, 1, end: .done)], []),
        ("an app only passed through is not named", [at(.working("Notes"), 1), at(.working("Finder"), 0.1), at(.working("Safari"), 1)], [.working("Notes"), .working("Safari")]),
        ("back in the same app at once: nothing changes", [at(.working("Notes"), 1), at(.working("Finder"), 0.1), at(.working("Notes"), 1)], [.working("Notes")]),
        ("what the user stops just goes", [at(.working("Notes"), 1), at(.resting, 1)], [.working("Notes"), .resting]),
        ("from the voice to the task", [at(.listening(isReady: false), 0.3), at(.listening(isReady: true), 1), at(.finishing, 0.5), at(.resting, 0.05), at(.working("Notes"), 1)],
         [.listening(isReady: false), .listening(isReady: true), .finishing, .working("Notes")]),
        ("nothing was said", [at(.listening(isReady: true), 1), at(.unheard("Didn’t hear you"), 2.6), at(.resting, 0.5)], [.listening(isReady: true), .unheard("Didn’t hear you"), .resting]),
        ("the brain has to start first", [at(.starting, 2), at(.working("Notes"), 1)], [.starting, .working("Notes")]),
        ("a short touch of the mouse is no pause", [at(.working("Notes"), 1), at(.paused, 0.1), at(.working("Notes"), 1)], [.working("Notes")]),
        ("the user takes over for a while", [at(.working("Notes"), 1), at(.paused, 1), at(.working("Notes"), 1)], [.working("Notes"), .paused, .working("Notes")]),
        ("a question is there at once", [at(.working("Mail"), 1), at(.asking, 0.1)], [.working("Mail"), .asking]),
        ("a second task while the first one's sign is up", [at(.working("Notes"), 1), at(.resting, 0.3, end: .done), at(.working("Safari"), 1)], [.working("Notes"), .done, .working("Safari")]),
        ("a second task over at once does not get stuck", [at(.working("Notes"), 1), at(.resting, 0.3, end: .done), at(.working("Safari"), 0.1), at(.resting, 2, end: .done)], [.working("Notes"), .done, .resting]),
        ("trouble stays until it is gone", [at(.trouble("Offline"), 5), at(.resting, 0.5)], [.trouble("Offline"), .resting]),
        ("trouble in the middle of a task", [at(.working("Notes"), 1), at(.trouble("Can’t start"), 3)], [.working("Notes"), .trouble("Can’t start")]),
    ]

    private static let names = [
        ("Safari", "Safari"), ("Google Chrome", "Chrome"), ("System Settings", "Settings"), ("Visual Studio Code", "VS Code"), ("Microsoft Teams (work or school)", "Teams"),
        ("zoom.us", "Zoom"), ("Preview.app", "Preview"), ("Grammarly Desktop", "Grammarly"), ("Affinity Designer 2 Trial Version", "Affinity"), ("Notes\nand  more", "Notes and more"),
        ("Superlongapplicationname", "Superlongapplicationname"), ("कैलकुलेटर", "कैलकुलेटर"), ("Google", "Google"), ("", ""), ("  ", ""),
    ]

    /// How many went wrong.
    static func play() async -> Int {
        var wrong = 0
        for story in stories {
            let pace = IconPace(speed: speed)
            var shown: [IconMood] = []
            pace.onChange = { shown.append($0) }
            for beat in story.beats {
                pace.take(beat.mood, end: beat.end)
                try? await Task.sleep(for: .seconds(beat.seconds / speed))
            }
            if shown != story.shows { wrong += 1; print("WRONG  \(story.name)\n         showed \(shown)\n         not    \(story.shows)") }
        }
        for (name, short) in names where ShortName.of(name) != short { wrong += 1; print("WRONG  \(name) became “\(ShortName.of(name))”, not “\(short)”") }
        print("\(stories.count + names.count - wrong) right, \(wrong) wrong")
        return wrong
    }
}
