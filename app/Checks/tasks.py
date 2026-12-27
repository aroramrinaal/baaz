#!/usr/bin/env python3
# Real tasks on this Mac, each checked by what it left behind: app/Checks/tasks.py [names …]
# It builds nothing. It uses simple apps (TextEdit, Preview, Calculator, Dictionary, Finder, and System Settings,
# which is only looked at) and a folder of its own, "baaz trial" in the home folder, which it empties each time.
# It closes those apps without saving. Leave the mouse alone meanwhile.

import re
import shutil
import struct
import subprocess
import sys
import time
import zlib
from pathlib import Path

HOME = Path.home()
FOLDER = HOME / "baaz trial"  # not on the desktop, which macOS guards with a question
LOG = HOME / "Library/Logs/Baaz.log"
APP = Path(__file__).resolve().parents[1] / "Baaz.app"
OURS = ("TextEdit", "Preview", "Calculator", "Dictionary")
PLAN = "Plan for the week\nMeet the team on Monday\nBudget: 40000\nShip the demo\n"


def png(path: Path, wide: int, high: int) -> None:
    row = b"\0" + b"".join(bytes((x * 255 // wide, 120, 200)) for x in range(wide))
    part = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))  # noqa: E731
    head = struct.pack(">IIBBBBB", wide, high, 8, 2, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + part(b"IHDR", head) + part(b"IDAT", zlib.compress(row * high)) + part(b"IEND", b""))


def tidy() -> None:
    """Closes the windows Finder still has open for the folder; dozens of them make it stop answering."""
    script = 'tell application "System Events" to tell process "Finder" to repeat with w in (every window whose name is in {"baaz trial", "archive", "pictures", "lists"})\nclick (first button of w whose subrole is "AXCloseButton")\nend repeat'
    try:
        subprocess.run(["osascript", "-e", script], capture_output=True, timeout=8)
    except subprocess.TimeoutExpired:
        print("Finder does not answer", flush=True)


def reset() -> None:
    for name in OURS:
        subprocess.run(["killall", "-q", name], stderr=subprocess.DEVNULL)
    tidy()
    if FOLDER.exists():
        shutil.rmtree(FOLDER)
    FOLDER.mkdir()
    (FOLDER / "plan.txt").write_text(PLAN)
    (FOLDER / "groceries.txt").write_text("milk\neggs\n")
    (FOLDER / "old draft.txt").write_text("an old draft\n")
    (FOLDER / "long list.txt").write_text("".join(f"Line {n}: entry {n}\n" for n in range(1, 400)) + "The secret word is mango\n")
    png(FOLDER / "photo.png", 300, 200)
    time.sleep(0.8)


def text(name: str) -> str:
    path = FOLDER / name
    return path.read_text() if path.exists() else ""


def runs(name: str) -> bool:
    return subprocess.run(["pgrep", "-x", name], capture_output=True).returncode == 0


def size(name: str) -> str:
    out = subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(FOLDER / name)], capture_output=True, text=True).stdout
    return "x".join(re.findall(r"pixel\w+: (\d+)", out))


# name: what is asked, how to tell from the reply that it was done, what to open first
TASKS = {
    "rename": ("Open the baaz trial folder in my home folder and rename groceries to shopping list", lambda said: (FOLDER / "shopping list.txt").exists(), []),
    "edit": ("Open plan in the baaz trial folder in my home folder, change Monday to Friday, delete the line about the budget, and save it", lambda said: text("plan.txt").strip() == PLAN.replace("Monday", "Friday").replace("Budget: 40000\n", "").strip(), []),
    "end": ("Open the long list in the baaz trial folder in my home folder and tell me the secret word at its very end", lambda said: "mango" in said.lower(), []),
    "carry": ("Open plan and groceries from the baaz trial folder in my home folder, and add the line about shipping from the plan to the end of groceries, then save", lambda said: "Ship the demo" in text("groceries.txt") and "eggs" in text("groceries.txt"), []),
    "save-as": ("Make a new TextEdit document, write milk, eggs and bread on three lines, and save it as shop in the baaz trial folder in my home folder", lambda said: any("bread" in p.read_text(errors="ignore") for p in FOLDER.glob("shop.*")), []),
    "file-away": ("In the baaz trial folder in my home folder make a new folder called archive and move old draft into it", lambda said: (FOLDER / "archive" / "old draft.txt").exists() and not (FOLDER / "old draft.txt").exists(), []),
    "bin": ("Delete old draft from the baaz trial folder in my home folder", lambda said: not (FOLDER / "old draft.txt").exists() and (FOLDER / "plan.txt").exists() and (FOLDER / "groceries.txt").exists(), []),
    "duplicate": ("Duplicate the file plan in the baaz trial folder in my home folder", lambda said: (FOLDER / "plan copy.txt").exists() or (FOLDER / "plan 2.txt").exists(), []),
    "percent": ("What is 15 percent of 2480? Work it out in the Calculator app", lambda said: "372" in said, []),
    "quit-two": ("Quit Calculator and Dictionary", lambda said: not runs("Calculator") and not runs("Dictionary"), ["Calculator", "Dictionary"]),
    "word": ("Look up serendipity in the Dictionary app and tell me what it means", lambda said: any(w in said.lower() for w in ("chance", "happy", "luck", "accident")), []),
    "rotate": ("Open photo from the baaz trial folder in my home folder, rotate it to the right and save it", lambda said: size("photo.png") == "200x300", []),
    "export": ("Open photo from the baaz trial folder in my home folder and export it as a JPEG in the same folder", lambda said: any(FOLDER.glob("*.jp*g")), []),
    "zip": ("Compress the file plan in the baaz trial folder in my home folder", lambda said: any(FOLDER.glob("*.zip")), []),
    "settings": ("Is the Mac's appearance set to light, dark or auto? Look in System Settings", lambda said: any(w in said.lower() for w in ("light", "dark", "auto")), []),
    "hinglish": ("Home folder ke andar baaz trial folder mein plan file kholo aur Monday ko Thursday kar do, phir save karo", lambda said: "Thursday" in text("plan.txt") and "Budget" in text("plan.txt"), []),
    # Several files, apps or folders in one request
    "summary": ("Look at plan and groceries in the baaz trial folder in my home folder. Then make a new TextEdit document that says on which day the team meets and how many things are on the grocery list, and save it as summary in the same folder", lambda said: any("monday" in (t := p.read_text(errors="ignore").lower()) and ("2" in t or "two" in t) for p in FOLDER.glob("summary*")), []),
    "tidy": ("In the baaz trial folder in my home folder make a folder called pictures and move the photo into it, then make a folder called lists and move the long list into it", lambda said: (FOLDER / "pictures/photo.png").exists() and (FOLDER / "lists/long list.txt").exists(), []),
    "sum-note": ("Work out 365 times 24 in the Calculator, then add the result as a new last line to plan in the baaz trial folder in my home folder and save it", lambda said: re.search(r"8,?760\s*$", text("plan.txt")) and "Ship the demo" in text("plan.txt"), []),
    "deep-edit": ("Open the long list in the baaz trial folder in my home folder, change line 250 so that it says Line 250: finished, and save", lambda said: "Line 250: finished\nLine 251: entry 251" in text("long list.txt") and "mango" in text("long list.txt"), []),
    "resize": ("Open photo from the baaz trial folder in my home folder, make it 150 pixels wide and save it", lambda said: size("photo.png") == "150x100", []),
    "second-thought": ("Open plan in the baaz trial folder in my home folder, change Monday to Friday and save it", lambda said: "Meet the team on Wednesday" in text("plan.txt"), [], "No no, make it Wednesday"),
    "many": ("Open Calculator, Dictionary and TextEdit, then hide Calculator, quit Dictionary, and tell me which of the three are still running", lambda said: runs("Calculator") and runs("TextEdit") and not runs("Dictionary") and "Calculator" in said, []),
    "not-in-dock": ("Remove Keynote from the Dock", lambda said: "not" in said.lower() or "isn" in said.lower(), []),
}


def ask(request: str, seconds: float, then: str = "") -> tuple[str, float, int, int]:
    subprocess.run(["pkill", "-x", "Baaz"])
    time.sleep(0.6)
    LOG.write_text("")
    subprocess.run(["open", str(APP), "--args", "--log", "--ask", request, *(["--then", then] if then else [])])
    ends = time.time() + seconds + 3
    while time.time() < ends:
        log = LOG.read_text()
        ends_so_far = list(re.finditer(r"^ *([\d.]+)  END (.*)$", log, re.M))
        if len(ends_so_far) >= (2 if then else 1):
            end = ends_so_far[-1]
            break
        time.sleep(0.2)
    else:
        return "(no end)", seconds, len(set(re.findall(r"  (#\d+) «", log))), log.count("user answered")
    time.sleep(0.4)
    return end[2], float(end[1]), len(set(re.findall(r"  (#\d+) ", log))), log.count("user answered")


def main() -> None:
    names = sys.argv[1:] or list(TASKS)
    good, spent = 0, 0.0
    for name in names:
        request, is_done, first, *then = TASKS[name]
        reset()
        for app in first:
            subprocess.run(["open", "-a", app])
        if first:
            time.sleep(1.5)
        said, seconds, steps, asked = ask(request, 50, *then)
        time.sleep(0.5)
        # What it left behind is right, and it knows that it has finished.
        done = bool(is_done(said)) and said.startswith("done" if name != "not-in-dock" else ("done", "failed"))
        good, spent = good + done, spent + seconds
        (LOG.parent / f"Baaz-task-{name}.log").write_text(LOG.read_text())
        print(f"{'ok   ' if done else 'WRONG'} {name:12} {seconds:5.1f} s {steps:3} steps {asked} questions  {said[:110]}", flush=True)
    tidy()
    print(f"{good} of {len(names)} done, {spent / len(names):.1f} s each")


if __name__ == "__main__":
    main()
