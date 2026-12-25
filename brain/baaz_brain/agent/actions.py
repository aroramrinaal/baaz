# The actions Baaz can take, and the strict reader for the model's reply.
# A reply is one line and never guessed: an unknown action or unusable item is a BadReply.
# The model sometimes drops the verb and answers "4".

import re
from typing import Annotated, Literal

from pydantic import BaseModel, Field

from ..errors import BadReply
from .screen import Screen, ScreenItem


class Press(BaseModel):
    kind: Literal["press"] = "press"
    item: int


class Type(BaseModel):
    kind: Literal["type"] = "type"
    item: int
    text: str


class Key(BaseModel):
    kind: Literal["key"] = "key"
    combo: str


class Open(BaseModel):
    kind: Literal["open"] = "open"
    app: str


class Nothing(BaseModel):
    kind: Literal["none"] = "none"


Action = Annotated[Press | Type | Key | Open | Nothing, Field(discriminator="kind")]

MODIFIERS = ("cmd", "ctrl", "alt", "shift")
NAMED_KEYS = {
    "enter", "tab", "space", "escape", "delete", "up", "down", "left", "right",
    "home", "end", "pageup", "pagedown",
} | {f"f{n}" for n in range(1, 13)}  # fmt: skip


def parse_reply(reply: str, screen: Screen) -> Action:
    line = reply.strip()
    if not line:
        raise BadReply("The model sent a blank reply")
    if "\n" in line:
        raise BadReply("The model sent more than one line")

    if line.lower() == "none":
        return Nothing()
    if match := re.fullmatch(r"(?:press\s+)?(\d+)", line, re.IGNORECASE):
        return Press(item=_usable_item(match[1], screen).id)
    if match := re.fullmatch(r'type\s+(\d+)\s+"(.+)"', line, re.IGNORECASE):
        return Type(item=_usable_item(match[1], screen).id, text=match[2].replace('\\"', '"'))
    if match := re.fullmatch(r"key\s+(\S+)", line, re.IGNORECASE):
        return Key(combo=_combo(match[1].lower()))
    if match := re.fullmatch(r'open\s+"?([^"]+?)"?', line, re.IGNORECASE):
        return Open(app=match[1])
    raise BadReply("The model's reply was not a known action")


def describe(action: Action, screen: Screen) -> str:
    match action:
        case Press(item=item):
            return f"press {_name(item, screen)}"
        case Type(item=item, text=text):
            return f'type "{text}" into {_name(item, screen)}'
        case Key(combo=combo):
            return f"press the keys {combo}"
        case Open(app=app):
            return f"open {app}"
        case Nothing():
            return "do nothing"


def _name(item_id: int, screen: Screen) -> str:
    item = screen.find(item_id)
    return f'the {item.role} "{item.label}"' if item else f"item {item_id}"


def _usable_item(number: str, screen: Screen) -> ScreenItem:
    item = screen.find(int(number))
    if item is None:
        raise BadReply(f"The model picked item {number}, which is not on the screen")
    if not item.enabled:
        raise BadReply(f"The model picked item {number}, which is disabled")
    return item


def _combo(combo: str) -> str:
    *modifiers, key = combo.split("+")
    known_key = key in NAMED_KEYS or (len(key) == 1 and key.isascii() and key.isprintable())
    if (
        not known_key
        or len(set(modifiers)) != len(modifiers)
        or not set(modifiers) <= set(MODIFIERS)
    ):
        raise BadReply("The model picked a key that does not exist")
    return "+".join([*(m for m in MODIFIERS if m in modifiers), key])
