// Print a fatal message to stderr and stop, for bad arguments and failed capture.
// For the command line modes only; the app shows its problems as Trouble.

import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write((message + "\n").data(using: .utf8)!)
    exit(1)
}
