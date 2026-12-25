"""A live session: screenshots in, one action out, again and again.

The loop calls a chat provider over HTTP. How it works:

- one action per screenshot, written in RIL and sent on while it is written
- the model acts only on a screenshot taken after its last action was done
- every screenshot says how long after that action it was taken
- a broken or missing program is reported to the model with the next screenshot
- two plain sentences in a row mean it has finished

Only the newest screenshot is sent; older ones are collapsed to a line.
"""

import asyncio
import base64
import logging
import re
import time
from collections.abc import Awaitable, Callable
from dataclasses import dataclass, field
from typing import Any

from ..errors import BrainError
from ..providers.base import ChatProvider, Message
from . import ril
from .live_prompt import COLLAPSED, SYSTEM

log = logging.getLogger(__name__)

Send = Callable[[dict[str, Any]], Awaitable[None]]

_ENDS = re.compile(r"(^|[>«])(done|fail|answer)!")
_EVENTS = re.compile(r'(?:^|>)\s*([a-z]+)!((?:"[^"]*"|[^>»"])*)')
_HELD = re.compile(r"(?:^|[>«])\s*(keydown|keyup|mousedown|mouseup|done|fail)!([^>»]*)")
MOUSE = "the mouse button"


def now() -> float:
    return time.perf_counter() * 1e3


@dataclass(frozen=True)
class LiveOptions:
    max_tokens: int = 300
    temperature: float = 0.0
    # How long a screenshot may be waited for after an action before the model
    # is shown an older one anyway.
    stale_after_ms: float = 1500
    # Each ask is a paid request over the internet, so a wait rests this long
    # first.
    noop_ms: float = 250
    # Turns kept in the history. What the user said is never dropped.
    keep_turns: int = 80
    # Turns without a word from the user before the session stops itself.
    max_turns: int = 400


@dataclass
class Frame:
    n: int
    t: float  # when it was taken, on the app's clock, in ms
    acted: int  # the last action the app had fully carried out by then
    jpeg: bytes
    pointer: tuple[int, int] | None = None


@dataclass
class Turn:
    say: str
    stamp: str
    reply: str


@dataclass
class LiveSession:
    chat: ChatProvider
    send: Send
    options: LiveOptions = field(default_factory=LiveOptions)

    def __post_init__(self) -> None:
        self.turns: list[Turn] = []
        self.latest: Frame | None = None
        self.used = -1
        self.said: list[str] = []
        self.wake = asyncio.Event()
        self.closed = False
        self.resting = True
        self.stopped = False
        self.prose = 0
        self.hold = 0.0
        self.n = 0
        self.need = 0  # the action a screenshot has to come after
        self.need_at = 0.0
        self.base = (0, 0.0)
        self.errors: dict[int, list[str]] = {}
        self.done_at: dict[int, float] = {}
        self.pressed: list[str] = []
        self.since_said = 0

    # ---- what arrives from the app
    def frame(self, frame: Frame) -> None:
        self.latest = frame
        self.wake.set()

    def say(self, text: str) -> None:
        if text.strip():
            self.said.append(text.strip())
            self.resting = False
            self.hold = 0
            self.since_said = 0
            self.wake.set()

    def did(self, act: int, done: float) -> None:
        self.done_at[act] = max(done, self.done_at.get(act, 0.0))
        for k in [k for k in self.done_at if k < act - 8]:
            del self.done_at[k]
        self.wake.set()

    def error(self, act: int, message: str) -> None:
        self.errors.setdefault(act, []).append(message)

    def stop(self) -> None:
        self.resting = True
        self.stopped = True
        self.said.clear()
        self.pressed = []
        self.wake.set()

    def close(self) -> None:
        self.closed = True
        self.wake.set()

    # ---- the loop
    def _fresh(self, frame: Frame | None) -> bool:
        """Is this a screenshot to act on: unused, and taken after the last action was done?"""
        return (
            frame is not None
            and frame.n > self.used
            and (frame.acted >= self.need or now() - self.need_at > self.options.stale_after_ms)
        )

    async def run(self) -> None:
        while not self.closed:
            frame, t = self.latest, now()
            fresh = self._fresh(frame)
            waiting = (
                frame is None
                or (self.resting and not self.said)
                or (not fresh and not self.said)
                or (t < self.hold and not self.said)
            )
            if waiting or frame is None:
                self.wake.clear()
                holding = t < self.hold and fresh and not self.resting
                try:
                    await asyncio.wait_for(
                        self.wake.wait(), max(0.001, (self.hold - t) / 1e3) if holding else 0.5
                    )
                except TimeoutError:
                    pass
                continue
            try:
                await self._turn(frame)
            except BrainError as error:
                self.resting = True
                await self.send({"type": "error", **error.to_dict()})
            except asyncio.CancelledError:
                raise
            except Exception as error:
                # The message could quote the screen, so log only the type.
                log.error("live turn failed: %s", type(error).__name__)
                self.resting = True
                await self.send(
                    {
                        "type": "error",
                        "code": "internal",
                        "message": "Something went wrong in the brain",
                        "retryable": False,
                    }
                )

    def _stamp(self, frame: Frame) -> str:
        """When the screenshot was taken, counted from when the last action had been done."""
        at = f"The pointer is at {frame.pointer[0]},{frame.pointer[1]}." if frame.pointer else ""
        if not self.need:
            return at
        if frame.acted < self.need:
            return f"Taken before your last action was carried out. {at}".strip()
        if self.base[0] != self.need:
            self.base = (self.need, frame.t)
        errors = self.errors.get(self.need)
        held = f" Held down: {', '.join(self.pressed)}." if self.pressed else ""
        # Both times are on the app's clock. Without the time the action was
        # done, count from the first screenshot after it, plus 50 ms.
        done = self.done_at.get(self.need)
        if done is not None and frame.t >= done - 50:
            age = max(0.0, (frame.t - done) / 1e3)
        else:
            age = (frame.t - self.base[1]) / 1e3 + 0.05
        problem = ""
        if errors == [ril.NOTHING]:
            problem = ril.NOTHING
        elif errors:
            problem = (
                f" Error in it: {'; '.join(errors)}. It and what came after it was not carried out."
            )
        return f"Taken {age:.2f} s after your last action.{held}{problem}" + (
            f" {at}" if at else ""
        )

    def _messages(self, frame: Frame, say: str, stamp: str) -> list[Message]:
        messages: list[Message] = [{"role": "system", "content": SYSTEM}]
        for turn in self.turns:
            words = "\n".join(x for x in (COLLAPSED, turn.stamp, turn.say) if x)
            messages.append({"role": "user", "content": words})
            messages.append({"role": "assistant", "content": turn.reply})
        url = "data:image/jpeg;base64," + base64.b64encode(frame.jpeg).decode()
        content: list[dict[str, Any]] = [{"type": "image_url", "image_url": {"url": url}}]
        if words := "\n".join(x for x in (stamp, say) if x):
            content.append({"type": "text", "text": words})
        messages.append({"role": "user", "content": content})
        return messages

    async def _turn(self, frame: Frame) -> None:
        say = " ".join(self.said)
        self.said.clear()
        self.stopped = False
        self.used = frame.n
        started = now()

        text, act, first = "", "", 0.0
        while True:
            stamp = self._stamp(frame)
            stream = self.chat.stream(
                self._messages(frame, say, stamp),
                max_tokens=self.options.max_tokens,
                temperature=self.options.temperature,
            )
            text, act, ends, again = "", "", False, False
            try:
                async for piece in stream:
                    if self.stopped:
                        break
                    if not first:
                        if self.said:  # the user went on talking: answer all of it at once
                            say = " ".join([say, *self.said]).strip()
                            self.said.clear()
                            again = True
                            break
                        first = now()
                        self.n += 1
                    text += piece
                    grown, ends = ril.program(text, False, True)
                    if grown != act:
                        act = grown
                        await self._action(frame, act, final=False)
                    if self.stopped or ends:
                        break
            finally:
                if aclose := getattr(stream, "aclose", None):
                    await aclose()
            if not again:
                break
        if self.stopped:  # the app has dropped it already: nothing more is sent for it
            return
        if not first:  # the model said nothing at all
            first = now()
            self.n += 1
        if not ends:
            act, _ = ril.program(text, True, True)

        # Only a sentence, no program: it speaks to the user. Once it may have
        # forgotten the program, and is told so; twice in a row means finished.
        kind = ril.closing(act)
        self.prose = self.prose + 1 if kind == "sentence" else 0
        if kind == "done" or self.prose == 2:
            act = act.rstrip() + "\n«done!»"
            self.prose = 0
        await self._action(frame, act, final=True)
        ended = now()

        body = act.partition("«")[2].strip()
        if "«" not in act:
            self.errors.setdefault(self.n, []).append(ril.NOTHING)
        idle = body == "noop!»"
        events = _EVENTS.findall(body)
        # Drawings change nothing in the screenshots: no waiting for them.
        draws = bool(events) and all(name in ril.DRAW for name, _ in events)
        self._track_held("«" + body)
        if not idle and not draws:
            self.need, self.need_at = self.n, ended
        # In the history as it was understood, so that a wrong form is not copied.
        self.turns.append(Turn(say, stamp, act if "«" in act else text))
        self._shorten()
        self.since_said += 1
        if _ENDS.search("«" + body):
            self.resting = True
        elif self.since_said >= self.options.max_turns:
            self.resting = True
            await self.send(
                {
                    "type": "error",
                    "code": "too_many_turns",
                    "message": "Stopped: this took too many steps",
                    "retryable": False,
                }
            )
        self.hold = ended + (self.options.noop_ms if idle else 0)
        await self.send(
            {
                "type": "turn",
                "n": self.n,
                "frame": frame.n,
                "model_first_ms": round(first - started),
                "model_ms": round(ended - started),
                "resting": self.resting,
            }
        )

    async def _action(self, frame: Frame, text: str, *, final: bool) -> None:
        """The action so far, whole each time, so that a lost message loses nothing."""
        await self.send(
            {"type": "action", "n": self.n, "frame": frame.n, "final": final, "text": text}
        )

    def _track_held(self, command: str) -> None:
        """What is held down from now on, for the screenshots to say."""
        for match in _HELD.finditer(command):
            keys = [k.strip().strip('"').lower() for k in match[2].split(",") if k.strip()]
            match match[1]:
                case "keydown":
                    self.pressed += [k for k in keys if k not in self.pressed]
                case "keyup":
                    self.pressed = [
                        k for k in self.pressed if k == MOUSE or (keys and k not in keys)
                    ]
                case "mousedown":
                    self.pressed = [k for k in self.pressed if k != MOUSE] + [MOUSE]
                case "mouseup":
                    self.pressed = [k for k in self.pressed if k != MOUSE]
                case _:
                    self.pressed = []

    def _shorten(self) -> None:
        k = 0
        while len(self.turns) > self.options.keep_turns and k < len(self.turns) - 1:
            if self.turns[k].say:
                k += 1
            else:
                del self.turns[k]
