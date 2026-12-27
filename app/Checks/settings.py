#!/usr/bin/env python3
# Real requests to System Settings, each checked by what the Mac itself says afterwards: app/Checks/settings.py [names …]
# Every setting is changed by one request and changed back by a second one. Nothing here touches security, accounts,
# networks or passwords. "look" turns the whole screen light for a moment, so it only runs when it is named.
# At the end it names whatever is not as it was before. Leave the mouse alone meanwhile.

import subprocess
import sys

from tasks import ask


def read(*what: str) -> str:
    """A setting as macOS keeps it; empty when it was never changed."""
    command = ["nvram", "StartupMute"] if what == ("startup",) else ["defaults", "read", *what]
    done = subprocess.run(command, capture_output=True, text=True)
    return done.stdout.split("\t")[-1].strip() if done.returncode == 0 else ""


DOCK, GLOBAL, CLOCK = "com.apple.dock", "-g", "com.apple.menuextra.clock"
ON, OFF = ("1", "true", "YES"), ("0", "false", "NO", "")
# name: where it is kept, what is asked first and what it must be then, what is asked to go back
CHANGES = {
    "dock-hide": ((DOCK, "autohide"), "In System Settings turn on automatically hiding the Dock", ON, "In System Settings turn off automatically hiding the Dock", OFF),
    "dock-big": ((DOCK, "magnification"), "Open settings and turn on magnification for the Dock", ON, "Turn the magnification of the Dock off again in settings", OFF),
    "dock-into": ((DOCK, "minimize-to-application"), "In settings, make windows minimize into their app icon", ON, "In settings, stop windows from minimizing into their app icon", OFF),
    "startup": (("startup",), "In settings turn off the sound the Mac plays on startup", ("%01",), "In settings turn the startup sound on again", ("%00",)),
    "ui-sound": ((GLOBAL, "com.apple.sound.uiaudio.enabled"), "Settings mein jao aur user interface sound effects band kar do", ("0",), "Settings mein user interface sound effects wapas on kar do", ("1", "")),
    "alert": ((GLOBAL, "com.apple.sound.beep.sound"), "Change the alert sound to Crystal in the sound settings", ("Glass",), "In the sound settings change the alert sound back to {before}", ()),
    "look": ((GLOBAL, "AppleInterfaceStyle"), "Switch the Mac to light mode in the settings", ("",), "Switch the Mac back to dark mode in the settings", ("Dark",)),
    "seconds": ((CLOCK, "ShowSeconds"), "Make the clock in the menu bar show the seconds, it is somewhere in the settings", ON, "The menu bar clock should not show the seconds any more, change that in the settings", OFF),
}
# System Settings has other names for the sounds than their files.
SOUNDS = dict(Basso="Mezzo", Blow="Breeze", Bottle="Pebble", Frog="Jump", Funk="Funky", Glass="Crystal", Hero="Heroine", Morse="Pong", Ping="Sonar", Pop="Bubble", Purr="Pluck", Submarine="Submerge", Tink="Boop")
# Only looked up.
QUESTIONS = {
    "version": ("Which version of macOS is on this Mac? Look in the settings", lambda said: read_version() in said),
    "storage": ("How much storage is free on this Mac? Check in the settings", lambda said: "gb" in said.lower() or "tb" in said.lower()),
    "greyed": ("In settings, notifications, open notifications from iPhone and turn on Instagram", lambda said: "grey" in said.lower() or "iphone" in said.lower()),
}


def read_version() -> str:
    return subprocess.run(["sw_vers", "-productVersion"], capture_output=True, text=True).stdout.strip()


def start_page() -> None:
    """Every task begins on a page that has nothing to do with it."""
    subprocess.run(["open", "x-apple.systempreferences:com.apple.Displays-Settings.extension"])
    subprocess.run(["sleep", "1.2"])


def holds(where: tuple, wanted: tuple) -> bool:
    now = read(*where)
    return now.split("/")[-1].removesuffix(".aiff") in wanted if where[-1] == "com.apple.sound.beep.sound" else now in wanted


def line(good: bool, name: str, seconds: float, steps: int, asked: int, said: str) -> bool:
    print(f"{'ok   ' if good else 'WRONG'} {name:14} {seconds:5.1f} s {steps:3} steps {asked} questions  {said[:150]}", flush=True)
    return good


def main() -> None:
    names = sys.argv[1:] or [name for name in (*CHANGES, *QUESTIONS) if name != "look"]
    good = count = 0
    left = []
    for name in names:
        start_page()
        if name in QUESTIONS:
            request, is_right = QUESTIONS[name]
            said, *rest = ask(request, 40)
            good, count = good + line(said.startswith(("done", "failed")) and is_right(said), name, *rest, said), count + 1
            continue
        where, request, wanted, back, usual = CHANGES[name]
        before = read(*where)
        if holds(where, wanted):
            print(f"-     {name:14} is like that already, so it was left alone")
            continue
        said, *rest = ask(request, 40)
        good, count = good + line(said.startswith("done") and holds(where, wanted), name, *rest, said), count + 1
        sound = before.split("/")[-1].removesuffix(".aiff")
        spoken = SOUNDS.get(sound, sound or "Boop")
        said, *rest = ask(back.format(before=spoken), 40)
        good, count = good + line(said.startswith("done") and (holds(where, usual) or read(*where) == before), name + " back", *rest, said), count + 1
        if read(*where) != before and not holds(where, usual):
            left.append(f"{name}: was {before or 'never set'}, is {read(*where) or 'never set'}")
    print(f"{good} of {count} right")
    if left:
        print("NOT AS BEFORE:", "; ".join(left))


if __name__ == "__main__":
    main()
