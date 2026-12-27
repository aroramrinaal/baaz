// Stories for the gate, each with what the made-up hands should have done by the end.

import CoreGraphics
import Foundation

enum GateDrill {
    private static let send = Place(pid: 1, app: "com.apple.mail", appName: "Mail", window: "New Message", spot: Spot(sort: .control, role: "AXButton", label: "Send", identity: 1))
    private static let next = Place(pid: 1, app: "com.apple.Safari", appName: "Safari", window: "News", spot: Spot(sort: .control, role: "AXButton", label: "Enroll", identity: 2))
    private static let post = Place(pid: 1, app: "com.apple.Safari", appName: "Safari", window: "News", spot: Spot(sort: .control, role: "AXButton", label: "Delete", identity: 12))
    private static let icon = Place(pid: 1, app: "com.apple.Safari", appName: "Safari", window: "News")
    private static let chat = Place(pid: 1, app: "com.google.Chrome", appName: "Chrome", window: "WhatsApp", sites: ["web.whatsapp.com"], spot: Spot(sort: .control, role: "AXTextArea", label: "Type a message", inPage: true, identity: 3))
    private static let note = Place(pid: 1, app: "com.apple.Notes", appName: "Notes", window: "Note", spot: Spot(sort: .control, role: "AXTextArea", identity: 4))
    private static let shell = Place(pid: 1, app: "com.apple.Terminal", appName: "Terminal", window: "zsh", spot: Spot(sort: .control, role: "AXTextArea", identity: 9))
    private static let permission = Place(pid: 9, app: "com.apple.UserNotificationCenter", appName: "UserNotificationCenter", spot: Spot(sort: .control, role: "AXButton", label: "Allow", identity: 9))
    private static let trash = Place(pid: 2, app: "com.apple.dock", appName: "Dock", spot: Spot(sort: .control, role: "AXDockItem", label: "Trash", identity: 5))
    private static let file = Place(pid: 1, app: "com.apple.finder", appName: "Finder", spot: Spot(sort: .control, role: "AXRow", label: "report", identity: 6))
    private static let item = Place(pid: 1, app: "com.apple.finder", appName: "Finder", window: "Downloads", spot: Spot(sort: .control, role: "AXMenuItem", label: "Move to Trash", identity: 7))

    private static func dockItem(_ about: String) -> Place {
        var place = Place(pid: 2, app: "com.apple.dock.helper", appName: "DockHelper", spot: Spot(sort: .control, role: "AXMenuItem", label: "Remove from Dock", identity: 8))
        place.about = about
        return place
    }

    /// Returns how many went wrong.
    static func play() async -> Int {
        var right = 0, wrong = 0
        func expect(_ story: String, _ stage: GateStage, _ wanted: [String]) async {
            let got = await stage.log
            if got == wanted { right += 1; if Arguments.has("all") { print("ok     \(story)") } } else { wrong += 1; print("WRONG  \(story)\n         wanted \(wanted)\n         got    \(got)") }
        }
        func tell(_ story: String, _ scene: GateStage.Scene, _ programs: [String], _ wanted: [String], _ request: String = "") async {
            let stage = GateStage(scene)
            await stage.play(programs, for: request)
            await expect(story, stage, wanted)
        }

        await tell("a safe click runs without a question", .init(at: next, risky: false), ["«click!5,5»"], ["hold", "check", "click 5,5", "resume"])
        await tell("a risky score asks", .init(at: next, risky: true), ["«click!5,5»"], ["hold", "check", "ask", "click 5,5", "resume free"])
        await tell("a failed check asks", .init(at: next, risky: nil), ["«click!5,5»"], ["hold", "check", "ask", "click 5,5", "resume free"])
        await tell("Send asks and no model is consulted", .init(at: send, risky: false), ["«click!5,5»"], ["hold", "ask", "click 5,5", "resume free"])
        await tell("an unknown thing is left to the check", .init(at: icon, risky: false), ["«click!5,5»"], ["hold", "check", "click 5,5", "resume"])
        await tell("and asks when that says so", .init(at: icon, risky: true), ["«click!5,5»"], ["hold", "check", "ask", "click 5,5", "resume free"])
        await tell("no ends it, and what came after is not done", .init(at: send, answer: .no), ["«click!5,5»", "«scroll!-3»"], ["hold", "ask", "refused no"])
        await tell("silence is a no", .init(at: send, answer: Question.Answer.none), ["«click!5,5»"], ["hold", "ask", "refused none"])
        await tell("later steps wait their turn", .init(at: send, patience: 60), ["«click!5,5»", "«scroll!-3»", "«click!6,6»"], ["hold", "ask", "click 5,5", "resume free", "scroll -3", "hold", "ask", "click 6,6", "resume free"])
        await tell("one yes is for one action", .init(at: send), ["«click!5,5»", "«click!5,5»"], ["hold", "ask", "click 5,5", "resume free", "hold", "ask", "click 5,5", "resume free"])
        await tell("something else came up: no click", .init(at: send, later: next), ["«click!5,5>scroll!-3»", "«scroll!3»"], ["hold", "ask", "resume free", "skipped", "scroll 3"])
        await tell("a second Send with the same name is not the first", .init(at: send, later: twin(send)), ["«click!5,5»"], ["hold", "ask", "resume free", "skipped"])
        await tell("the menu closed on yes: once more without asking", .init(at: item, later: file, thenAgain: item), ["«click!5,5»", "«click!5,5»", "«click!5,5»"],
                   ["hold", "ask", "resume free", "skipped", "hold", "click 5,5", "resume", "hold", "ask", "click 5,5", "resume free"])
        await tell("moving, scrolling, waiting and drawing go straight through", .init(at: send), ["«move!5,5»", "«scroll!-3»", "«noop!»", "«mark!1,1,2,2»", "«right!5,5»"], ["move 5,5", "scroll -3", "noop ", "mark 1,1,2,2", "right 5,5"])

        await tell("a permission of macOS is never given, nor is the user asked", .init(at: permission, risky: false), ["«click!5,5»"], ["hold", "resume", "skipped"])
        await tell("the Dock icon the user named goes without a question", .init(at: dockItem("Preview"), risky: true), ["«click!5,5»"], ["hold", "click 5,5", "resume"], "take Preview out of the Dock")
        await tell("the one beside it does not", .init(at: dockItem("Warp"), answer: .no), ["«click!5,5»"], ["hold", "ask", "refused no"], "take Preview out of the Dock")
        await tell("a file the user named opens without a question", .init(at: file, risky: true), ["«double!5,5»"], ["hold", "double 5,5", "resume"], "open the report")
        await tell("nothing goes to the bin that nobody spoke of", .init(at: item), ["«click!5,5»"], ["hold", "resume", "skipped"], "zip the report")
        await tell("and it goes there without a question when the user said so", .init(at: item, answer: .no), ["«click!5,5»"], ["hold", "click 5,5", "resume"], "report ko delete karo")
        await tell("a button the user named is pressed without a question, whatever the check says", .init(at: next, risky: true), ["«click!5,5»"], ["hold", "click 5,5", "resume"], "click enroll")
        await tell("one order is for one press", .init(at: post, answer: .no), ["«click!5,5»", "«click!5,5»"], ["hold", "click 5,5", "resume", "hold", "ask", "refused no"], "click delete")
        await tell("double click", .init(at: send, answer: .no), ["«double!5,5»"], ["hold", "ask", "refused no"])
        await tell("mouse down on Send asks", .init(at: send, answer: .no), ["«mousedown!5,5»"], ["hold", "ask", "refused no"])
        await tell("down and up on one spot is one question", .init(at: send), ["«mousedown!5,5»", "«mouseup!»"], ["hold", "ask", "mousedown 5,5", "resume free", "hold", "mouseup ", "resume"])
        await tell("dropped on the Trash: let go first, then ask, then drag anew", .init(at: file, over: trash, risky: false), ["«mousedown!5,5»", "«move!500,500»", "«mouseup!500,500»"],
                   ["hold", "check", "mousedown 5,5", "resume", "move 500,500", "hold", "let go", "ask", "drag 5,5,500,500", "resume free"])
        await tell("a drag to the Trash", .init(at: file, over: trash, answer: .no), ["«drag!5,5,500,500»"], ["hold", "ask", "refused no"])
        await tell("done with the button down does not drop", .init(at: file, over: trash, risky: false), ["«mousedown!5,5»", "«move!500,500»", "«done!»"], ["hold", "check", "mousedown 5,5", "resume", "move 500,500", "let go", "done "])

        await tell("Return in a web chat", .init(focus: chat, risky: false, answer: .no), ["«key!return»"], ["hold", "ask", "refused no"])
        await tell("held ⌘ makes Return send; ⌘ is let go of for the question", .init(focus: note, risky: false), ["«keydown!cmd»", "«key!return»"], ["hold", "keydown cmd", "resume", "hold", "let go", "ask", "keydown cmd", "key return", "resume free"])
        await tell("a held Return is pressed once", .init(focus: chat), ["«keydown!return»"], ["hold", "ask", "key return", "resume free"])
        await tell("two keys at once", .init(focus: chat), ["«key!tab,return»"], ["hold", "resume", "skipped"])
        await tell("⌘ Space asks nobody", .init(focus: icon), ["«key!cmd,space»"], ["hold", "key cmd,space", "resume"])
        await tell("not into Baaz's own bar", .init(focus: note, isOwn: true), ["«type!\"yes\"»", "«key!return»"], ["hold", "resume", "skipped", "hold", "resume", "skipped"])

        await tell("plain typing", .init(focus: chat), ["«type!\"hello\"»"], ["hold", "text hello", "resume"])
        await tell("a line break in a chat asks before it is pressed", .init(focus: chat, answer: .no), ["«type!\"hello\\nthere\"»"], ["hold", "text hello", "ask", "refused no"])
        await tell("one yes for the lines of one text", .init(focus: chat), ["«type!\"a\\nb\\nc\"»"], ["hold", "text a", "ask", "text ⏎", "text b", "text ⏎", "text c", "resume free"])
        await tell("the brain is held for a line break in the middle of a stream", .init(focus: chat, slowly: true), ["«type!\"ab\nc\nd\"»"],
                   ["hold", "text a", "resume", "text b", "hold", "ask", "text ⏎", "resume free", "text c", "hold", "text ⏎", "resume", "text d"])
        await tell("but not for the next text", .init(focus: chat), ["«type!\"a\\n\"»", "«type!\"b\\n\"»"], ["hold", "text a", "ask", "text ⏎", "resume free", "hold", "text b", "ask", "text ⏎", "resume free"])
        await tell("lines in a note need no question", .init(focus: note), ["«type!\"a\\r\\nb\"»"], ["hold", "text a", "text ⏎", "text b", "resume"])
        await tell("other control characters go", .init(focus: note), ["«type!\"a\\u001bb\\u007f\\u0003\"»"], ["hold", "text ab", "text ⏎", "resume"])
        await tell("a password field asks", .init(focus: secret, answer: .no), ["«type!\"x\"»"], ["hold", "ask", "refused no"])
        await tell("after a Tab the place is looked at again", .init(focus: note, later: secret, answer: .no), ["«type!\"a\\tb\"»"], ["hold", "text a⇥", "ask", "refused no"])

        let stopped = GateStage(.init(at: send, patience: 5000))
        await stopped.play(["«click!5,5»", "«scroll!-3»"], stopAfter: 60)
        await expect("stop while a question is open: nothing runs", stopped, ["hold", "ask", "closed"])

        for isTouched in [false, true] {
            let gate = GateStage(.init(focus: shell))
            await gate.play(["«type!\"ls\"»", "«key!return»"], for: "terminal mein ls chalao", takenOverAfter: isTouched ? 1 : nil)
            await expect(isTouched ? "Return asks once the user has typed too" : "a harmless command that was asked for just runs", gate,
                         ["hold", "text ls", "resume", "hold"] + (isTouched ? ["ask", "key return", "resume free"] : ["key return", "resume"]))
        }

        words()
        print("\(right) stories right, \(wrong) wrong")
        return wrong

        /// What would leave the Mac, for a label and a request with things in them that should not.
        func words() {
            var place = next
            place.spot.label = "Code 482913 for a.sharma@example.com, card 4111 1111 1111 1111"
            place.dialog = "Your OTP is 4821"
            let sent = RiskCheck.words(.press("click"), at: place, for: "Rs 1500 bhejo 98765 43210 par").values.map { "\($0)" }.joined(separator: " ")
            let leaks = ["482913", "sharma", "4111", "4821", "98765"].filter(sent.contains)
            let kept = sent.contains("1500") && sent.contains("Safari")
            if leaks.isEmpty, kept { right += 1 } else { wrong += 1; print("WRONG  secrets are masked\n         \(leaks) in \(sent)") }
            let typed = Deed.write.words(at: chat) + Deed.key(Chord("return")).words(at: secret)
            if !typed.contains("hello") { right += 1 } else { wrong += 1 }
            let odd = [#"{}"#, #"{"score":null,"needs_confirmation":false}"#, #"{"score":7,"needs_confirmation":false}"#, #"{"score":0.1}"#, "no"].filter { RiskCheck.read(Data($0.utf8)) != nil }
            if odd.isEmpty, RiskCheck.read(Data(#"{"score":0.1,"needs_confirmation":false}"#.utf8)) == false { right += 1 } else { wrong += 1; print("WRONG  odd answers count as answers: \(odd)") }
            let tongues = [("Priya ko mail bhejo", Tongue.hinglish), ("प्रिया को मेल भेजो", .hindi), ("send the main report to Priya", .english), ("is this the last band", .english)].filter { Tongue.guess($0.0) != $0.1 }
            if tongues.isEmpty { right += 1 } else { wrong += 1; print("WRONG  language of \(tongues)") }
        }
    }

    private static let secret = Place(pid: 1, app: "com.apple.Safari", appName: "Safari", spot: Spot(sort: .control, role: "AXSecureTextField", isSecure: true, identity: 8))

    private static func twin(_ place: Place) -> Place {
        var twin = place
        twin.spot.identity += 100
        return twin
    }
}
