// Entry point for Baaz: the app, its preview, the RIL reader, the rules, the gate, the overlay preview and the capture check.
// NSApplication.shared is needed for the window server connection capture needs.
// Baaz ril prints each parser step; Baaz rules prints how a sentence is understood; Baaz gate checks what is asked first;
// Baaz overlay runs with dry hands; Baaz look captures.

import AppKit

setvbuf(stdout, nil, _IOLBF, 0)
_ = NSApplication.shared
MainActor.assumeIsolated { KeyMap.readLayout() }
Session.every = Arguments.number("tick", 100)

switch Arguments.mode {
case "app":
    MainActor.assumeIsolated { Panel.run() }

case "preview":
    MainActor.assumeIsolated { Rehearsal.run() }

case "ril":
    RilCommand.run()

case "rules":
    RulesCommand.run()

case "gate":
    GateCommand.run()

case "overlay":
    MainActor.assumeIsolated { OverlayCommand.run() }

case "look":
    LookCommand.run()

default:
    fail("Baaz [app | preview | ril | rules | gate | overlay | look]")
}
