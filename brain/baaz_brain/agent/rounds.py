# Notices going round in circles: the same step taken again and again while the screen offers the same
# as before, also when other steps come in between (press Search, click a field, press Search …).
# Repeats has an eye on the same step twice in a row; this looks further back.

from .repeats import PRESSES, parse, steps_along

LOOK_BACK = 12
MOST = 3


class Rounds:
    def __init__(self) -> None:
        self.forget()

    def forget(self) -> None:
        self._past: list[tuple[str, str]] = []

    def note(self, act: str, screen: str, *, moved_on: bool) -> bool:
        """`act` with names for numbers, `screen` what could be used when it was chosen. `moved_on`: the
        last step changed the screen, so taking it once more (the next month, one more) is progress.
        True when it is time for a second look."""
        event = parse(act)
        if event is None or event[0] not in PRESSES or (event[0] == "key" and steps_along(event[1])):
            return False
        step = ("!".join(event), screen)
        if moved_on and self._past and self._past[-1][0] == step[0]:
            self._past[-1] = step
            return False
        self._past = [*self._past[-(LOOK_BACK - 1) :], step]
        return self._past.count(step) >= MOST
