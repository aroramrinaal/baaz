#!/usr/bin/env python3
# Real tasks on this Mac, each checked by what it left behind: app/Checks/tasks.py [names …]
# It builds nothing and uses only a folder of its own on the desktop, and simple apps: TextEdit, Preview,
# Calculator, Dictionary, Finder and System Settings (which is only looked at). Leave the mouse alone meanwhile.

import re
import shutil
import struct
import subprocess
import sys
import time
import zlib
from pathlib import Path

HOME = Path.home()
FOLDER = HOME / "Desktop" / "baaz demo"
LOG = HOME / "Library/Logs/Baaz.log"
APP = Path(__file__).resolve().parents[1] / "Baaz.app"
OURS = ("TextEdit", "Preview", "Calculator", "Dictionary")
PLAN = "Plan for the week\nMeet the team on Monday\nBudget: 40000\nShip the demo\n"


def png(path: Path, wide: int, high: int) -> None:
    row = b"\0" + b"".join(bytes((x * 255 // wide, 120, 200)) for x in range(wide))
    part = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))  # noqa: E731
    head = struct.pack(">IIBBBBB", wide, high, 8, 2, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + part(b"IHDR", head) + part(b"IDAT", zlib.compress(row * high)) + part(b"IEND", b""))


def reset() -> None:
    for name in OURS:
        subprocess.run(["killall", "-q", name], stderr=subprocess.DEVNULL)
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
    "rename": ("Open the baaz demo folder on the desktop and rename groceries to shopping list", lambda said: (FOLDER / "shopping list.txt").exists(), []),
    "edit": ("Open plan in the baaz demo folder on the desktop, change Monday to Friday, delete the line about the budget, and save it", lambda said: text("plan.txt").strip() == PLAN.replace("Monday", "Friday").replace("Budget: 40000\n", "").strip(), []),
    "end": ("Open the long list in the baaz demo folder on the desktop and tell me the secret word at its very end", lambda said: "mango" in said.lower(), []),
    "carry": ("Open plan and groceries from the baaz demo folder on the desktop, and add the line about shipping from the plan to the end of groceries, then save", lambda said: "Ship the demo" in text("groceries.txt") and "eggs" in text("groceries.txt"), []),
    "save-as": ("Make a new TextEdit document, write milk, eggs and bread on three lines, and save it as shop in the baaz demo folder on the desktop", lambda said: any("bread" in p.read_text(errors="ignore") for p in FOLDER.glob("shop.*")), []),
    "file-away": ("In the baaz demo folder on the desktop make a new folder called archive and move old draft into it", lambda said: (FOLDER / "archive" / "old draft.txt").exists() and not (FOLDER / "old draft.txt").exists(), []),
    "duplicate": ("Duplicate the file plan in the baaz demo folder on the desktop", lambda said: (FOLDER / "plan copy.txt").exists() or (FOLDER / "plan 2.txt").exists(), []),
    "percent": ("What is 15 percent of 2480? Work it out in the Calculator app", lambda said: "372" in said, []),
    "quit-two": ("Quit Calculator and Dictionary", lambda said: not runs("Calculator") and not runs("Dictionary"), ["Calculator", "Dictionary"]),
    "word": ("Look up serendipity in the Dictionary app and tell me what it means", lambda said: any(w in said.lower() for w in ("chance", "happy", "luck", "accident")), []),
    "rotate": ("Open photo from the baaz demo folder on the desktop, rotate it to the right and save it", lambda said: size("photo.png") == "200x300", []),
    "export": ("Open photo from the baaz demo folder on the desktop and export it as a JPEG in the same folder", lambda said: any(FOLDER.glob("*.jp*g")), []),
    "zip": ("Compress the file plan in the baaz demo folder on the desktop", lambda said: any(FOLDER.glob("*.zip")), []),
    "settings": ("Is the Mac's appearance set to light, dark or auto? Look in System Settings", lambda said: any(w in said.lower() for w in ("light", "dark", "auto")), []),
    "hinglish": ("Desktop par baaz demo folder mein plan file kholo aur Monday ko Thursday kar do, phir save karo", lambda said: "Thursday" in text("plan.txt") and "Budget" in text("plan.txt"), []),
    "not-in-dock": ("Remove Preview from the Dock", lambda said: "not" in said.lower() or "isn" in said.lower(), []),
}


def ask(request: str, seconds: float) -> tuple[str, float, int, int]:
    subprocess.run(["pkill", "-x", "Baaz"])
    time.sleep(0.6)
    LOG.write_text("")
    subprocess.run(["open", str(APP), "--args", "--log", "--ask", request])
    ends = time.time() + seconds + 3
    while time.time() < ends:
        log = LOG.read_text()
        if end := re.search(r"^ *([\d.]+)  END (.*)$", log, re.M):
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
        request, is_done, first = TASKS[name]
        reset()
        for app in first:
            subprocess.run(["open", "-a", app])
        if first:
            time.sleep(1.5)
        said, seconds, steps, asked = ask(request, 40)
        time.sleep(0.5)
        done = is_done(said)
        good, spent = good + done, spent + seconds
        (LOG.parent / f"Baaz-task-{name}.log").write_text(LOG.read_text())
        print(f"{'ok   ' if done else 'WRONG'} {name:12} {seconds:5.1f} s {steps:3} steps {asked} questions  {said[:110]}", flush=True)
    print(f"{good} of {len(names)} done, {spent / len(names):.1f} s each")


if __name__ == "__main__":
    main()
