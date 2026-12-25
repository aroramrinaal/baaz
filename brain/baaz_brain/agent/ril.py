# pyright: basic, reportOptionalSubscript=false, reportOptionalMemberAccess=false, reportArgumentType=false
"""RIL, read while the model writes it (the Mac's Ril.swift, in Python): every event as soon as it is complete, at > or », and typed text as it
arrives. And what is wrong with a step, in words for the model (the Mac's Hands.problem): a step with a problem is not carried out at all.

A step is ("event", name, args, held keys), ("text", typed text) or ("bad", what was there)."""
import math

MODIFIERS = {"ctrl": "ctrl", "control": "ctrl", "control_l": "ctrl", "shift": "shift", "shift_l": "shift", "alt": "alt", "alt_l": "alt", "option": "alt",
             "cmd": "cmd", "command": "cmd", "super": "cmd", "super_l": "cmd", "win": "cmd", "meta": "cmd", "fn": "fn"}
KEYS = ["return", "enter", "kp_enter", "tab", "space", "backspace", "delete", "forwarddelete", "escape", "esc", "left", "right", "down", "up", "home", "end",
        "page_up", "pageup", "page_down", "pagedown", "insert"] + [f"f{i}" for i in range(1, 20)]
NAMES = {"minus": "-", "hyphen": "-", "plus": "+", "equal": "=", "equals": "=", "underscore": "_", "period": ".", "dot": ".", "comma": ",", "slash": "/", "backslash": "\\",
         "semicolon": ";", "colon": ":", "apostrophe": "'", "quote": "'", "quotedbl": '"', "grave": "`", "backtick": "`", "asciitilde": "~", "tilde": "~", "bracketleft": "[",
         "bracketright": "]", "braceleft": "{", "braceright": "}", "parenleft": "(", "parenright": ")", "asterisk": "*", "ampersand": "&", "percent": "%", "dollar": "$",
         "numbersign": "#", "at": "@", "exclam": "!", "question": "?", "less": "<", "greater": ">", "bar": "|", "pipe": "|", "asciicircum": "^"}


def character(key):
    """The one character a key name writes, or None."""
    s = NAMES.get(key.lower(), key)
    return s if len(s) == 1 else None


def is_key(k): return k.lower() in MODIFIERS or k.lower() in KEYS or character(k) is not None


class Reader:
    def __init__(self):
        self.at, self.name, self.args, self.word, self.keys, self.in_keys, self.escape, self.out, self.run = "outside", "", [], "", [], False, "", [], ""

    def feed(self, s):
        self.out = []
        for c in s: self._take(c)
        if self.run: self.out.append(("text", self.run)); self.run = ""
        return self.out

    def _end_word(self):
        w = self.word.strip(" \t"); self.word = ""
        if w: (self.keys if self.in_keys else self.args).append(w)

    def _end_event(self):
        self._end_word(); n = self.name.strip()
        if self.at != "after" and n: self.out.append(("event", n, self.args, self.keys))
        self.name, self.args, self.keys, self.in_keys = "", [], [], False

    def _in_string(self, c):
        """One character inside quotes, escapes resolved -> (the character or None while an escape is open, at the closing quote)"""
        if not self.escape:
            if c == "\\": self.escape = "\\"; return None, False
            return (None, True) if c == '"' else (c, False)
        self.escape += c
        if len(self.escape) == 2:
            if c in "ntr": self.escape = ""; return {"n": "\n", "t": "\t", "r": "\r"}[c], False
            if c == "u": return None, False
            self.escape = ""; return c, False
        if len(self.escape) == 6:
            try: v = chr(int(self.escape[2:], 16))
            except ValueError: v = ""
            self.escape = ""; return v, False
        return None, False

    def _take(self, c):
        at = self.at
        if at == "outside":
            if c == "«": self.at = "name"
        elif at == "name":
            if c == "!": self.at = "args"; self.name = self.name.strip()
            elif c == "»":
                if self.name.strip(): self.out.append(("bad", self.name))
                self.name = ""; self.at = "outside"
            elif c.isalpha() or c == "_" or c.isspace(): self.name += c
            else: self._fail(c)
        elif at == "args":
            if c == '"':
                if self.name == "type": self.at = "typed"
                else: self.at = "quoted"; self.word = ""
            elif c == ",": self._end_word()
            elif c == "(": self._end_word(); self.in_keys = True
            elif c == ")": self._end_word(); self.in_keys = False
            elif c == ">": self._end_event(); self.at = "name"
            elif c == "»": self._end_event(); self.at = "outside"
            else: self.word += c
        elif at == "quoted":
            s, done = self._in_string(c)
            if s: self.word += s
            if done: (self.keys if self.in_keys else self.args).append(self.word); self.word = ""; self.at = "args"
        elif at == "typed":
            s, done = self._in_string(c)
            if s: self.run += s
            if done:
                if self.run: self.out.append(("text", self.run)); self.run = ""
                self.at = "after"
        elif at == "after":
            if c == ">": self._end_event(); self.at = "name"
            elif c == "»": self._end_event(); self.at = "outside"
            elif not c.isspace(): self._fail(c)
        elif at == "broken":
            if c == "»": self.at = "outside"

    def _fail(self, c):
        self.out.append(("bad", self.name + c)); self.name, self.args, self.keys, self.word, self.in_keys = "", [], [], "", False
        self.at = "outside" if c == "»" else "broken"


def problem(step):
    """What is wrong with a step, in words for the model; None if it can be carried out."""
    if step[0] == "bad": return f"{step[1]} is not a RIL event"
    if step[0] != "event": return None
    _, n, a, held = step

    def num(x):
        try: v = float(x); return v if math.isfinite(v) and abs(v) < 1e5 else None
        except ValueError: return None

    def numbers(lo, hi, what):
        if lo <= len(a) <= hi and all(num(x) is not None for x in a): return None
        bad = next((x for x in a if num(x) is None), None)
        return f"{n}!{','.join(a)} is not valid" + (f': "{bad}" is not a number' if bad is not None else "") + f", {n} takes {what}"
    h = next((k for k in held if k.lower() not in MODIFIERS), None)
    if h is not None: return f"{h} is not a key that can be held"
    no_key = lambda: next((f"there is no key {k}" for k in a if not is_key(k)), None)
    if n in ("click", "right"): return None if not a else numbers(2, 2, "X,Y")
    if n in ("middle", "double", "triple", "move", "point"): return numbers(2, 2, "X,Y")
    if n in ("drag", "mark", "arrow"): return numbers(4, 4, "X1,Y1,X2,Y2")
    if n == "scroll": return numbers(1, 3, "N or N,X,Y") if len(a) in (1, 3) else "scroll takes N or N,X,Y"
    if n in ("key", "keydown"): return f"{n} needs the name of a key" if not a else no_key()
    if n == "keyup": return no_key()
    if n in ("mousedown", "mouseup"): return None if not a else numbers(2, 2, "X,Y")
    if n == "note": return None if len(a) == 3 and num(a[0]) is not None and num(a[1]) is not None else 'note takes X,Y,"text"'
    if n in ("type", "answer", "pause", "noop", "done", "fail", "clear"): return None
    return f"there is no event {n}"


# ---- from live/session.py: an answer as the model wrote it -> a program the reader can carry out
import re

NOTHING = " Your last answer had no program in « », so nothing was carried out. If you have finished: «done!\"what you did or found\"»."
OPEN, CLOSE = "「『《〈", "」』》〉"
EVENTS = ("click", "right", "middle", "double", "triple", "move", "drag", "scroll", "key", "keydown", "keyup", "mousedown", "mouseup", "type", "answer", "pause", "noop", "done", "fail", "point", "note", "mark", "arrow", "clear")
DRAW = ("point", "note", "mark", "arrow", "clear")             # on top of the screen, for the user (the Mac's overlay); not in the screenshots


LOOK = ("noop", "pause", "wait")


def closing(answer):
    """An answer in which no program was found: "done", if it says so at its end; "sentence", if it only speaks; "" if there is something like a command in it, or nothing at all."""
    if "«" in answer or not answer.strip(): return ""
    if re.search(r"\bdone!\W*$", answer): return "done"
    return "" if re.search(r"[A-Za-z_]{2,}![\w\"'(+-]|\b(" + "|".join(EVENTS + LOOK) + r")!", answer) else "sentence"


def program(answer, over, one=False):
    """-> the answer with its programs in « », and whether it ends here. The same program in other brackets is still one, and so is a line that begins with an event; what is inside
    strings stays as it is. One answer, one program: what follows the first is for the next screenshot. A program ends where it wants to wait or look, and after something that is no event: what follows was meant for a later screen, or builds on what was not done.
    Called again and again while the answer grows: what it has returned once never changes, so what cannot be judged yet is held back."""
    def event(rest):                                                                    # does an event begin here? None: cannot be told yet
        m = re.match(r"[ \t]*([a-z]*)(!?)", rest); name = m[1]
        if m[2]: return name in EVENTS
        return None if not over and m.end() == len(rest) and any(e.startswith(name) for e in EVENTS) else False
    out, inside, quoted, line, k, forgot, slashed, marks = [], "", False, True, 0, False, False, 0                               # inside: "" no, "«" in brackets, "-" a line without any
    begins = first = last = False                                                       # an event begins here; it is the program's first; it is the last one that counts
    while k < len(answer):
        ch = answer[k]
        if inside and not quoted and begins:
            m = re.match(r"\s*([A-Za-z_]*)(!?)", answer[k:]); whole = m[2] or k + m.end() < len(answer)
            if not whole and not over: break
            begins = False
            if inside == "<" and not first and not (m[2] and m[1] in EVENTS + LOOK): out.append("»"); return "".join(out), True      # (the > was its end)
            if m[1] in LOOK and whole: out.append("noop!»" if first else "»"); return "".join(out), True
            if not first: out.append(">")
            first, last = False, bool(m[1]) and whole and not (m[2] and m[1] in EVENTS)
            out.append(answer[k:k + m.end()]); k += m.end(); continue
        if not inside:
            if ch == "«": inside = "«"; begins = first = True
            elif ch in OPEN or (line and not ch.isspace()):
                mark = re.match(r"(?:[^\w\s\"«]{1,3}[ \t]*)?", answer[k:])[0] if line else ch; e = event(answer[k + len(mark):])      # any other mark in front of an event, at the beginning of a line, stands for «
                if e is None: break
                if e: inside = "«" if ch in OPEN else "<" if mark else "-"; begins = first = True; out.append("«"); k += len(mark); continue
            line = ch == "\n" or (line and ch.isspace())
        elif quoted:
            if ch == "\\":
                if k + 1 == len(answer) and not over: break
                if slashed and answer[k + 1:k + 2] == '"': out.append('"'); quoted = slashed = False; k += 2; continue
                out.append(answer[k:k + 2]); k += 2; continue
            if ch == "«": marks += 1; out.append("\\u00ab"); k += 1; continue               # quotation marks of the text itself, « so » or »so«: passed on in RIL's own way of writing them
            if ch == "»":
                if not marks and k + 1 == len(answer) and not over: break
                if marks or answer[k + 1:k + 2] not in ("", ">", "\n", "«", "<"): marks = max(0, marks - 1); out.append("\\u00bb"); k += 1; continue
                out.append('"»'); return "".join(out), True                               # else the closing quote was forgotten (one typed text in ten, once)
            if ch == ">":                                                               # the same before the next event: type!"text>key!return
                e = event(answer[k + 1:])
                if e is None: break
                if e: out.append('"'); quoted, forgot = False, True; continue
            quoted = ch != '"'
        elif ch == "\\" and (k + 1 == len(answer) or answer[k + 1] == '"'):                # type!\"text\" - quotes all the same
            if k + 1 == len(answer):
                if not over: break
                k += 1; continue
            out.append('"'); quoted = slashed = True; marks = 0; k += 2; continue
        elif ch == '"':
            if forgot and answer[k - 1] not in "!,": k += 1; continue                     # (there it is, too late)
            quoted = True; marks = 0
        elif ch == "!" and (answer[k - 1].isdigit() or answer[k - 1] in '")'): k += 1; continue        # click!10,20! - a stray one after the values; it never means anything there
        elif ch == ">":
            if last or one: out.append("»"); return "".join(out), True                  # one: only one event at a time (the user's rule, 2026-12-17)
            begins = True; k += 1; continue                                             # (the > is written once it is known that the next event counts)
        elif ch == "»" or ch in CLOSE:
            out.append("»"); return "".join(out), True
        elif inside in ("-", "<") and ch == "\n" or inside == "<" and ch in "<]}`›": out.append("»"); return "".join(out), True
        out.append(ch); k += 1
    return "".join(out) + (('"' if quoted else "") + "»" if over and inside and not first else ""), False      # (never left open: the app would wait for the rest and say nothing)

