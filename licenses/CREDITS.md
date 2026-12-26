# What Baaz owes to other projects

The FlashCUA parts are copied or adapted from its code and have been changed for Baaz. The rest are ideas
that were read in the other project's code and written anew, not copied files.

| From | Licence | What | Where in Baaz |
| --- | --- | --- | --- |
| [FlashCUA](https://github.com/Pranjal2041/flashcua) | Apache-2.0 | The RIL action language, the live loop, the prompt's rules, acting while the answer is still being written, mouse and keyboard control, the on-screen cursor and drawings, screen capture | `Ril/`, `Hands/`, `Overlay/`, `UI/Note/NoteView.swift`, `Eyes/`, `Agent/Session.swift`, `Agent/Model.swift`, `Agent/Model+Ending.swift`, `Agent/Sight.swift`, `Support/Clock.swift`, `Commands/OverlayCommand.swift`, `Commands/LookCommand.swift`, `agent/ril.py`, `agent/live.py`, `agent/live_prompt.py` |
| [Skyfall](https://github.com/PycKamil/skyfall) | MIT or Apache-2.0 | Rules before models, pressing controls through accessibility, the cursor that says what it presses | `Rules/`, `Reach/Presser.swift`, `Gate/Gate+Direct.swift`, `Overlay/` |
| [Freefall](https://github.com/walidboulanouar/freefall) | MIT | Numbered controls beside the screenshot, open menus and popovers first, a second look at each control before the press, asking whether "done" is true | `Reach/Listing.swift`, `Reach/Lister.swift`, `agent/controls.py`, `agent/checker.py` |
| [Open Skydive (Valen-Team)](https://github.com/Valen-Team/open-skydive) | Apache-2.0 | Reminders and events through EventKit with a check for doubles, menus by path, filling a field as one step, several prompt rules | `Agenda/`, `Reach/MenuPath.swift`, `Session.fill`, `agent/live_prompt.py` |
| [MiniSkydive](https://github.com/MiG-NJU/MiniSkydive) | Apache-2.0 | A thinking model that looks over the quick one at the end and when it goes round in circles; opening apps and pages by name | `agent/checker.py`, `agent/rounds.py`, `Agent/Opener.swift` |
| [OpenSky (Abhishek764)](https://github.com/Abhishek764/opensky) | MIT | Holding still while the user uses the Mac and going on after a quiet moment; "again" for the last command | `Agent/Model+Pause.swift`, `Local/Lately.swift` |
| [OpenSkydive (Approximate Labs)](https://github.com/approximatelabs/OpenSkydive) | Apache-2.0 | Telling the user's hand from the agent's by marked events and by how far it travels | `Hands/UserWatch.swift` |
| [OpenSky (saadkamal)](https://github.com/saadkamal/opensky) | MIT | Cutting typed text between letters, never inside one | `Hands/TextPieces.swift` |

Swift folders are in `app/Sources/Baaz/`, `agent/` is in `brain/baaz_brain/`. The licence texts are in this
folder, with the notice that comes with FlashCUA in `FlashCUA-NOTICE.txt`.
