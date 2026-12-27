# Two traps of web pages that the quick model walks into although the prompt warns of them: it takes the dearest thing
# on the first page for the dearest of all, and answers from a line that is cut off ("Your visit is on 7 Jan…").
# So it is reminded of the first when the user asks for the most of something, and held up once at the second.

import re

from .controls import ControlList, quoted

_MOST = re.compile(
    r"\b(cheapest|dearest|priciest|(?:most|least) \w+|lowest|highest|biggest|largest|smallest|longest|shortest|newest|oldest|latest|earliest|fastest|quickest|best rated|top rated"
    r"|sabse \w+)\b|सबसे",
    re.I,
)
_WORDS = re.compile(r"\w+")
LIST = (
    "The user wants the most or the least of something, and what shows now may be only the first page of the list. "
    "Sort the list by it if the page can, or read! every page of it, before you press or answer."
)


def first(request: str, controls: ControlList | None) -> str:
    """What to bear in mind with a new request; only where there is a web page with something to press."""
    if controls is None or not controls.page.address or not _MOST.search(request):
        return ""
    return LIST


def cut_off(answer: str, controls: ControlList | None) -> str:
    """What to say when an answer was taken from a text that is cut off on the screen; empty when it was not."""
    if controls is None or not controls.page.address:
        return ""
    said = {word.lower() for word in _WORDS.findall(answer)}
    for item in controls.items:
        for mark in ("…", "..."):
            words = [word.lower() for word in _WORDS.findall(item.name.partition(mark)[0])] if mark in item.name else []
            # Its last word, where it breaks off, is in the answer, and most of the rest as well.
            if len(words) > 3 and words[-1] in said and sum(word in said for word in words[-5:]) >= 3:
                where = f"#{item.n} " if item.n else ""
                return f"(Check: your answer comes from a text that is cut off on the screen: {where}{quoted(item.name)}. Open it, or read!, and then answer with the whole of it.)"
    return ""
