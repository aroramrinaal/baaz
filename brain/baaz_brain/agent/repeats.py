# Notices the model doing the same thing over and over. A click into a text field changes hardly
# anything in a screenshot, so the model takes it for a miss and clicks again, for ever.
# A repeat right after the first is held back, the model is told why, and after a few the task ends.

import re

from .ril import EVENTS

# Whole or nothing: they are carried out only once they are complete, so holding them back until then costs no time.
AGENDA = ("remind", "event", "agenda", "change", "remove")
WHOLE = ("quit", "hide", "close", "minimize", "window", "copy", "rename", "jump", "select", "replace", "save", "pick", "choose", "folder", "into", "read", "find")
PRESSES = ("click", "right", "middle", "double", "triple", "drag", "key", "open", "fill", "menu", *WHOLE, *AGENDA)
# Their words may hold quotes, and only the whole answer shows where they end.
ENDINGS = ("done", "fail", "answer")
WATCHED = (*PRESSES, "type")
NEAR = 12
SOON_MS = 1000
SOON_IN_FIELD_MS = 3000
MOST = 5
MOST_MOVING = 15  # when the screen changes each time, as with "+" or the next month
MOST_SCROLLS = 10  # the same way, one after the other
STUCK = "Stopped: the same step did nothing several times"

_EVENT = re.compile(r"\s*(" + "|".join(EVENTS) + r")!(.*)", re.S)
# These are often meant several times in a row.
_STEPPING = {"tab", "up", "down", "left", "right", "backspace", "delete", "page_up", "page_down", "pageup", "pagedown", "space"}


def parse(act: str) -> tuple[str, str] | None:
    """The one event of an action and what it is about."""
    match = _EVENT.match(act.partition("«")[2])
    return (match[1], match[2].rstrip("»").strip()) if match else None


class Repeats:
    def __init__(self) -> None:
        self.forget()

    def forget(self) -> None:
        self.last: tuple[str, str] | None = None
        self.done = 0
        self.idle = 0
        self.held = 0
        self.scrolls = 0
        self.in_field = False  # the app says that the last click went into a text field

    @property
    def soon_ms(self) -> float:
        """How long a repeat is held back; clicking again into a field that has the keyboard is of no use."""
        return SOON_IN_FIELD_MS if self.in_field else SOON_MS

    def holds_back(self, act: str) -> bool:
        """Whether an unfinished action should not go out yet, because it may turn out to be a repeat."""
        event = parse(act)
        if event is None:
            return "«" in act
        name, about = event
        return name in (*PRESSES, *ENDINGS) or (name == "type" and self._is_again((name, about), whole=False))

    def is_again(self, act: str) -> bool:
        event = parse(act)
        return event is not None and event[0] in WATCHED and self._is_again(event)

    def _is_again(self, event: tuple[str, str], whole: bool = True) -> bool:
        if self.last is None or self.last[0] != event[0]:
            return False
        name, about = event
        if name == "key" and steps_along(about):
            return False
        old = self.last[1]
        if name in ("key", "type") or "#" in about or "#" in old:
            return old == about if whole else old.startswith(about)
        here, there = _numbers(about), _numbers(old)
        return len(here) == len(there) and all(
            abs(a - b) <= NEAR for a, b in zip(here, there, strict=True)
        )

    def hold(self) -> None:
        self.held += 1

    def is_enough(self, *, moved_on: bool) -> bool:
        """Whether doing it once more is one time too many."""
        idle = 0 if moved_on and not self.in_field else self.idle
        return idle + 1 >= MOST or self.done + 1 >= MOST_MOVING

    def scrolls_on(self, act: str) -> bool:
        """Whether this is one scroll too many of the same kind; then jump! or another way is better."""
        event = parse(act)
        if event is None or event[0] != "scroll" or self.last is None or self.last[0] != "scroll":
            return False
        here, there = _numbers(event[1]), _numbers(self.last[1])
        return bool(here and there) and (here[0] < 0) == (there[0] < 0) and self.scrolls >= MOST_SCROLLS

    def note(self, act: str, *, moved_on: bool = False) -> None:
        """An action that was let through; looking and drawing do not count."""
        event = parse(act)
        if event is None or event[0] in ("noop", "pause", "point", "note", "mark", "arrow", "clear"):
            return
        again = self.is_again(act)
        self.done = self.done + 1 if again else 1
        self.idle = self.idle + 1 if again and (self.in_field or not moved_on) else 1
        self.held = 0
        self.scrolls = self.scrolls + 1 if event[0] == "scroll" else 0
        self.in_field = False
        self.last = event

    @property
    def advice(self) -> str:
        """What to tell the model with the next screenshot."""
        if self.last is None:
            return ""
        if self.in_field:
            return (
                "Your click went into a text field, which has the keyboard now: go on with type!, "
                "or with key!cmd,a first to replace what is in it. Do not click it again."
            )
        if not self.held and self.idle < 2:
            return ""
        name, about = self.last
        if name == "scroll":
            return "The last scrolls moved nothing: this is the end of it, or the pointer is over something else."
        done = f"You already did «{name}!{about}» and it was carried out; do not do it again."
        if name in ("click", "double", "triple"):
            return (
                f"{done} A click in a text field or an address bar shows no more than a thin caret: "
                "if that is what you clicked, it has the keyboard now, so go on with type!. "
                "If it was something else, wait with «noop!» or try another way."
            )
        if name == "type":
            return f"{done} If the text is there, go on, for example with key!return."
        return f"{done} Wait with «noop!», or try another way."


def steps_along(about: str) -> bool:
    *held, key = [part.strip().strip('"').lower() for part in about.split(",")]
    # With cmd a key goes all the way, so once is enough, and cmd+space opens Spotlight and closes it.
    return key in _STEPPING and "cmd" not in held and not (held and key == "space")


def _numbers(about: str) -> list[float]:
    return [float(n) for n in re.findall(r"-?\d+(?:\.\d+)?", about.partition("(")[0])]
