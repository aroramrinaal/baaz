# Adapted from FlashCUA (Apache-2.0); changed for Baaz.
# A live session: screenshots in, one action out, again and again, in RIL.
# It acts only on a screenshot taken after the last action was done; only the newest one is sent.
# With a screenshot may come the numbered controls on it. Before the task ends, and when it goes round
# in circles, a second look with time to think decides how it goes on (checker.py).
# Only the error type is logged, since messages may quote the screen; two plain sentences mean done.

import asyncio
import base64
import logging
import re
import time
from collections.abc import Awaitable, Callable
from dataclasses import dataclass, field
from typing import Any

from ..errors import BrainError, ProviderError
from ..providers.base import ChatProvider, Message
from . import hints, ril
from .checker import FINISHED, GAVE_UP, Checker, Verdict
from .checker import STUCK as IN_CIRCLES
from .controls import ControlList, Lists
from .live_prompt import COLLAPSED, system, today
from .memory import Memory
from .repeats import STUCK, Repeats, parse
from .rounds import Rounds

log = logging.getLogger(__name__)

Send = Callable[[dict[str, Any]], Awaitable[None]]

_ENDS = re.compile(r"(^|[>«])(done|fail|answer)!")
_EVENTS = re.compile(r'(?:^|>)\s*([a-z]+)!((?:"[^"]*"|[^>»"])*)')
_HELD = re.compile(r"(?:^|[>«])\s*(keydown|keyup|mousedown|mouseup|done|fail)!([^>»]*)")
_COPIED = re.compile(r"\bcop(?:y|ied)\b|clipboard|कॉपी|क्लिपबोर्ड", re.I)
NOTHING_SAID = (
    "(Check: you ended without a word. If the user asked for something, say in done! in one short sentence what you did, "
    "or why there was nothing to do. Only if they were not talking to you, end with «done!\"\"» once more.)"
)
NOT_COPIED = (
    "(Check: nothing has been put on the clipboard since the user asked, so nothing was copied. "
    'If a text or a name was to be copied, do it now with copy!"the text"; otherwise end as before.)'
)
APPS = ("quit", "hide", "close", "minimize", "window")
PLAIN = ("Calculator", "TextEdit", "Notes", "Stickies")  # nothing opens there while one types
WAITED = "Nothing is on its way any more: take the next step now."
# What asks for something to be changed. Each of these takes a step of its own at least.
_CHANGES = re.compile(
    r"\b(add|append|write|type|save|change|rename|move|make|create|delete|remove|export|copy|put|replace|rotate|resize|convert"
    r"|likho|likh|jodo|jod|badlo|badal|banao|bana|hatao|hata|mitao|mita|daalo|dalo|daal|rakho|rakh)\b|लिख|जोड़|बदल|बना|हटा|मिटा|डाल|रख|सेव",
    re.I,
)
MOUSE = "the mouse button"
MEANWHILE = (
    "The user has just used the Mac themselves, so the screen may show something else than you expect. "
    "Look at it anew, leave what they did as it is, and go on from there."
)


def now() -> float:
    return time.perf_counter() * 1e3


@dataclass(frozen=True)
class LiveOptions:
    max_tokens: int = 300
    temperature: float = 0.0
    stale_after_ms: float = 1500
    noop_ms: float = 250
    keep_turns: int = 80
    max_turns: int = 400
    busy_ms: float = 2000
    most_busy: int = 6
    settle_ms: float = 900  # how long to wait for a changing screen to come to rest
    effect_ms: float = 1000  # and for one that does not change at all
    key_ms: float = 500  # the same after a key, which works at once or not at all
    quiet_ms: float = 150  # it is at rest when nothing has moved for this long
    typed_ms: float = 700  # suggestions open a moment after the letters are there
    load_ms: float = 3500  # a page on its way; some never say that they have come
    plain_ms: float = 200  # but not in a plain text
    list_ms: float = 1500  # how long to wait for the controls to be read
    most_checks: int = 5  # second looks for one thing the user said
    worth_checking: int = 2  # a single step is not looked at twice
    keep_steps: int = 60
    wants_words: bool = True  # a request that ends with nothing done and nothing said is looked at once more


@dataclass
class Frame:
    n: int
    t: float
    acted: int
    jpeg: bytes
    pointer: tuple[int, int] | None = None
    changed: bool | None = None  # since the last action, when the app knows
    moving: bool = False
    controls: int | None = None  # which list belongs to it
    reading: bool = False  # the app is still reading the controls
    loading: bool = False  # a page in the browser is still on its way
    copied: bool | None = None  # whether something was put on the clipboard since the user asked, when the app knows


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
    checker: Checker | None = None

    def __post_init__(self) -> None:
        self.turns: list[Turn] = []
        self.latest: Frame | None = None
        self.used = -1
        self.said: list[str] = []
        self.wake = asyncio.Event()
        self.closed = False
        self.resting = True
        self.stopped = False
        self.paused = False
        self.cut = False  # a turn was under way when the pause came, and does not count
        self.meanwhile = ""
        self.checking = 0
        self.stopped_at = 0
        self.repeats = Repeats()
        self.busy = 0
        self.unheard = ""
        self.prose = 0
        self.hold = 0.0
        self.n = 0
        self.need = 0
        self.need_at = 0.0
        self.base = (0, 0.0)
        self.errors: dict[int, list[str]] = {}
        self.done_at: dict[int, float] = {}
        self.pressed: list[str] = []
        self.since_said = 0
        self.lists = Lists()
        self.seen: ControlList | None = None  # when the last action was chosen
        self.rounds = Rounds()
        self.steps: list[str] = []  # what was said and done, in words
        self.worked = 0
        self.checks = 0
        self.said_at = 0.0
        self.moved_at = 0.0
        self.typed = False
        self.keyed = False
        self.plain = False
        self.idle = 0  # how often it has waited with nothing going on
        self.tongue = ""  # the language of the user's latest words, when the app knows it
        self.told: dict[int, str] = {}
        self.hits: dict[int, str] = {}  # what a click without a number landed on
        self.warned = False
        self.silent = False  # whether it has been told that it ended without a word
        self.held_up = False  # and that what it answers from is cut off
        self.surely = False
        self.acted = ""  # the last action with names for its numbers, which mean something else by now
        self.heard = ""  # what the Mac said last about what was done
        self.memory = Memory()
        self.turned_at = 0.0  # when the last turn ended, also one of waiting
        self.missed = 0  # how many of the last actions could not be carried out
        self.asked = ""  # the user's latest words

    def frame(self, frame: Frame) -> None:
        self.latest = frame
        if frame.moving:
            self.moved_at = now()
        self.wake.set()

    def say(self, text: str, tongue: str = "") -> None:
        self.tongue = tongue or self.tongue
        if text.strip():
            self.said.append(text.strip())
            self.asked = text
            self.steps = [*self.steps[-self.options.keep_steps :], f"The user: {text.strip()}"]
            self.repeats.forget()
            self.rounds.forget()
            self.resting = False
            self.hold = 0
            self.since_said = self.worked = self.checks = 0
            self.warned = self.silent = self.held_up = False
            self.heard = ""
            self.said_at = now()
            self.wake.set()

    def did(self, act: int, done: float, *, field: bool = False, hit: str = "") -> None:
        if hit:
            self.hits = {act: " ".join(hit.split())}
        if field and act == self.n:
            self.repeats.in_field = True
        self.done_at[act] = max(done, self.done_at.get(act, 0.0))
        for k in [k for k in self.done_at if k < act - 8]:
            del self.done_at[k]
        self.wake.set()

    def error(self, act: int, message: str) -> None:
        self.errors.setdefault(act, []).append(message if len(message) <= 900 else message[:899] + "…")

    def tell(self, act: int, text: str) -> None:
        """What came of an action that does not show on the screen."""
        self.told = {act: "\n".join(" ".join(line.split()) for line in text.splitlines())}

    def wait(self, act: int) -> None:
        """The app is checking an action, or asking the user about it: no new turn until it is done."""
        if act > self.stopped_at:  # or it is late news of what was stopped
            self.checking = act

    def go_on(self, act: int, *, let_go: bool = False) -> None:
        """Carry on, from a screenshot taken after the action. `let_go`: nothing but modifiers is held."""
        if act != self.checking:
            return
        self.checking = 0
        self.need_at = now()  # the time spent waiting does not make an older screenshot good enough
        if let_go:
            self.pressed = [key for key in self.pressed if key in ril.MODIFIERS]
        self.wake.set()

    def pause(self) -> None:
        """The user has taken the Mac over, or begins to talk: nothing more until `carry_on`."""
        self.paused = self.cut = True
        self.checking = 0
        self.pressed = []
        self.latest = None
        self.wake.set()

    def carry_on(self, *, used: bool = False) -> None:
        """From a new screenshot. `used`: the user did something on the Mac meanwhile."""
        if not self.paused:
            return
        self.paused = False
        self.latest = None
        self.need_at = now()
        self.repeats.forget()
        self.rounds.forget()
        if used and not self.resting:
            self.meanwhile = MEANWHILE
            self.steps.append("The user used the Mac themselves for a moment.")
        self.wake.set()

    def stop(self) -> None:
        self.paused = False
        self.meanwhile = ""
        self.resting = True
        self.stopped = True
        self.stopped_at = self.n
        self.unheard = ""
        self.checking = 0
        self.said.clear()
        self.pressed = []
        self.wake.set()

    def close(self) -> None:
        self.closed = True
        self.wake.set()

    def _fresh(self, frame: Frame | None) -> bool:
        return (
            frame is not None
            and frame.n > self.used
            and (frame.acted >= self.need or now() - self.need_at > self.options.stale_after_ms)
            and self._settled(frame)
        )

    def _settled(self, frame: Frame) -> bool:
        """Whether an action has shown its effect. Waiting here is cheaper than asking the model to."""
        if not self.need or frame.changed is None or self.repeats.in_field or self.errors.get(self.need) or self.need in self.told:
            return True
        age = now() - self.need_at
        if frame.loading and age < self.options.load_ms:
            return False
        if self.typed and age < (self.options.plain_ms if self.plain else self.options.typed_ms):
            return False
        if frame.changed:
            quiet = not frame.moving and now() - self.moved_at >= self.options.quiet_ms
            return quiet or age >= self.options.settle_ms
        return age >= (self.options.key_ms if self.keyed else self.options.effect_ms)

    def _listed(self, frame: Frame) -> bool:
        """Whether its controls are known, or will not be known soon enough to wait for them."""
        since = now() - max(self.need_at, self.said_at, self.turned_at)
        return not frame.reading or since >= self.options.list_ms

    async def run(self) -> None:
        while not self.closed:
            frame, t = self.latest, now()
            listed = frame is not None and self._listed(frame)
            fresh = self._fresh(frame) and listed
            waiting = (
                frame is None
                or self.checking
                or self.paused
                or (self.resting and not self.said)
                or not listed
                or (not fresh and not self.said)
                or (t < self.hold and not self.said)
            )
            if waiting or frame is None:
                self.wake.clear()
                holding = t < self.hold and fresh and not self.resting and not self.checking
                try:
                    await asyncio.wait_for(
                        self.wake.wait(), max(0.001, (self.hold - t) / 1e3) if holding else 0.5
                    )
                except TimeoutError:
                    pass
                continue
            try:
                await self._turn(frame)
                self.busy = 0
            except BrainError as error:
                if self._waits_out(error):
                    continue
                self.resting = True
                await self.send({"type": "error", **error.to_dict()})
            except asyncio.CancelledError:
                raise
            except Exception as error:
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

    def _waits_out(self, error: BrainError) -> bool:
        """Too many requests in a minute pass by themselves, so the task goes on after a while."""
        if not (isinstance(error, ProviderError) and error.upstream_status == 429 and error.retryable):
            return False
        self.busy += 1
        if self.busy > self.options.most_busy:
            self.busy = 0
            return False
        self.hold = now() + self.options.busy_ms * min(self.busy, 4)
        return True

    def _stamp(self, frame: Frame) -> str:
        at = f"The pointer is at {frame.pointer[0]},{frame.pointer[1]}." if frame.pointer else ""
        if not self.need:
            return at
        if frame.acted < self.need:
            if refused := self.errors.get(self.need):
                return f"Your last action was not carried out: {'; '.join(refused)}. {at}".strip()
            return f"Taken before your last action was carried out. {at}".strip()
        if self.base[0] != self.need:
            self.base = (self.need, frame.t)
        errors = self.errors.get(self.need)
        held = f" Held down: {', '.join(self.pressed)}." if self.pressed else ""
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
        seen = ""
        if frame.changed is not None and not problem:
            seen = " The screen has changed since." if frame.changed else " Nothing has changed since."
        return f"Taken {age:.2f} s after your last action.{seen}{held}{problem}" + (
            f" {at}" if at else ""
        )

    def _messages(
        self, frame: Frame, say: str, stamp: str, controls: ControlList | None = None
    ) -> list[Message]:
        messages: list[Message] = [{"role": "system", "content": system()}]
        for turn in self.turns:
            words = "\n".join(x for x in (COLLAPSED, turn.stamp, turn.say) if x)
            messages.append({"role": "user", "content": words})
            messages.append({"role": "assistant", "content": turn.reply})
        url = "data:image/jpeg;base64," + base64.b64encode(frame.jpeg).decode()
        content: list[dict[str, Any]] = [{"type": "image_url", "image_url": {"url": url}}]
        listed = "\n".join(x for x in (controls.text if controls else "", self.memory.besides(controls)) if x)
        if words := "\n".join(x for x in (stamp, listed, say) if x):
            content.append({"type": "text", "text": words})
        messages.append({"role": "user", "content": content})
        return messages

    async def _turn(self, frame: Frame) -> None:
        say = " ".join(x for x in (self.unheard, *self.said) if x)
        self.said.clear()
        self.unheard = say
        self.stopped = self.cut = False
        self.used = frame.n
        started = now()
        controls = self.lists.get(frame.controls)
        news = self._news(frame, controls)
        self.memory.see(controls)
        tongue = f"Write to the user in {self.tongue}." if say and self.tongue else ""
        hint = hints.first(say, controls) if say else ""

        text, act, first = "", "", 0.0
        while True:
            stamp = " ".join(
                x
                for x in (self._stamp(frame), self.acted, self.meanwhile, news, self.repeats.advice, WAITED if self.idle > 1 else "", tongue, hint)
                if x
            )
            stream = self.chat.stream(
                self._messages(frame, say, stamp, controls),
                max_tokens=self.options.max_tokens,
                temperature=self.options.temperature if self.missed < 2 else 0.7,  # or it writes the same again
            )
            text, act, ends, again = "", "", False, False
            try:
                async for piece in stream:
                    if self.stopped or self.cut:
                        break
                    if not first:
                        if self.said:
                            say = self.unheard = " ".join([say, *self.said]).strip()
                            self.said.clear()
                            again = True
                            break
                        first = now()
                        self.n += 1
                    text += piece
                    grown, ends = ril.program(text, False, True)
                    if grown != act:
                        act = grown
                        if not self.repeats.holds_back(act) and not self._to_check(act):
                            await self._action(frame, act, final=False)
                    if self.stopped or self.cut or ends:
                        break
            finally:
                if aclose := getattr(stream, "aclose", None):
                    await aclose()
            if not again:
                break
        if self.stopped or self.cut:
            return
        if not first:
            first = now()
            self.n += 1
        if not ends:
            act, _ = ril.program(text, True, True)

        kind = ril.closing(act)
        self.prose = self.prose + 1 if kind == "sentence" else 0
        if kind == "done" or self.prose == 2:
            act = act.rstrip() + "\n«done!»"
            self.prose = 0
        act = ril.whole_menu(text, ril.whole_ending(text, ril.quoted_end(act)))
        if self.heard and (parse(act) or ("", ""))[0] == "done" and not (parse(act) or ("", ""))[1].strip('" '):
            act = ril.ending("done", self.heard)
        named = controls.named(act) if controls else act
        moved_on = frame.changed is True and (controls is None or "Different now" in news or "The Mac says" in news)
        stuck = False
        if self.repeats.is_again(named):
            if self.errors.get(self.need):
                self.repeats.forget()  # it was not carried out, so it may well be tried again
                self._forget_misses()
            elif now() - self.need_at < self.repeats.soon_ms and (
                self.repeats.in_field or not moved_on
            ):
                self.repeats.hold()
                act = "«noop!»"
            else:
                stuck = self.repeats.is_enough(moved_on=moved_on)
        failed = bool(self.errors.get(self.need))
        self.missed = self.missed + 1 if failed else 0
        stuck = stuck or self.repeats.scrolls_on(named)
        if self.options.wants_words and not self.worked and not self.silent and (parse(act) or ("", ""))[0] == "done" and not (parse(act) or ("", ""))[1].strip('" '):
            self.silent = True
            self.said.append(NOTHING_SAID)
            act, stuck = "«noop!»", False
        if self._has_not_copied(frame, act):
            self.warned = True
            self.said.append(NOT_COPIED)
            act, stuck = "«noop!»", False
        if not self.held_up and (event := parse(act)) and event[0] in ("done", "answer") and (cut := hints.cut_off(event[1], controls)):
            self.held_up = True
            self.said.append(cut)
            act, stuck = "«noop!»", False
        circles = "noop!" not in act and self.rounds.note(
            named, controls.text if controls else "", moved_on=moved_on
        )
        if circles and self.checker and not self._may_check:
            stuck = True
        if stuck or circles or self._to_check(act):
            act, stuck = await self._second_look(frame, act, controls, stuck, circles)
            if self.stopped or self.cut:
                return
        named = controls.named(act) if controls else act
        self.repeats.note(named, moved_on=moved_on)
        await self._action(frame, act, final=True)
        ended = now()

        body = act.partition("«")[2].strip()
        if "«" not in act:
            self.errors.setdefault(self.n, []).append(ril.NOTHING)
        idle = body == "noop!»"
        self.idle = self.idle + 1 if idle and not frame.moving and not say else 0
        events = _EVENTS.findall(body)
        draws = bool(events) and all(name in ril.DRAW for name, _ in events)
        self._track_held("«" + body)
        if not idle and not draws:
            self.need, self.need_at = self.n, ended
            self.seen = controls
            self.typed = any(name in ("type", "fill") for name, _ in events)
            self.surely = bool(events) and all(name in APPS for name, _ in events)
            self.plain = controls is not None and controls.app in PLAIN
            self.keyed = bool(events) and all(name == "key" and "return" not in about for name, about in events)
            if not _ENDS.search("«" + body):
                self.worked += 1
            if not self.surely:
                self.heard = ""
            self.acted = f"It was {_short(named.partition('«')[2].rstrip('»'))}." if "#" in body and named != act else ""
            self.steps.append(f"The agent: {_short(named.partition('«')[2].rstrip('»'))}")
        self.unheard = self.meanwhile = ""
        if self.turns and _thought(self.turns[-1].reply)[:40] == _thought(act)[:40]:
            # The same thought twice makes it think that for ever.
            self.turns[-1].reply = self.turns[-1].reply.removeprefix(_thought(self.turns[-1].reply))
        self.turns.append(Turn(say, stamp, act if "«" in act else text))
        self._shorten()
        self.since_said += 1
        if _ENDS.search("«" + body):
            self.resting = True
        elif stuck:
            self.resting = True
            await self.send(
                {"type": "error", "code": "stuck", "message": STUCK, "retryable": False}
            )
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
        self.turned_at = ended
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

    def _news(self, frame: Frame, controls: ControlList | None) -> str:
        """What the last action changed, for the model now and for a second look later."""
        if told := self.told.pop(self.need, ""):
            self.heard = told if self.surely else ""
            if self.surely:  # what the Mac itself says about an app needs no second look
                self.worked, self.surely = self.worked - 1, False
            if self.steps:
                self.steps[-1] += f" → the Mac says: {told[:4000]}"
            self.seen = controls
            return f"The Mac says about it: {told}"
        if not self.need or frame.acted < self.need:
            return ""
        hit = self.hits.pop(self.need, "")
        if hit and self.steps:
            self.steps[-1] += f" (it landed on {hit})"
        landed = f"Your last action landed on {hit}. " if hit else ""
        return (landed + self._differences(controls)).strip()

    def _has_not_copied(self, frame: Frame, act: str) -> bool:
        """Wants to end a request to copy something, though the clipboard is as it was. Pointed out once."""
        event = parse(act)
        ends = event is not None and event[0] in ("done", "answer")
        return ends and not self.warned and frame.copied is False and bool(_COPIED.search(self.asked))

    def _differences(self, controls: ControlList | None) -> str:
        if controls is None:
            return ""
        news, self.seen = controls.news(self.seen), controls
        if not news:
            return ""
        if self.steps:
            self.steps[-1] += f" → {news}"
        return f"Different now: {news}."

    @property
    def _may_check(self) -> bool:
        return self.checker is not None and self.checks < self.options.most_checks

    @property
    def _was_quick(self) -> bool:
        """Fewer steps than there are changes asked for: it may well say what it only means to do."""
        return self.worked < len(_CHANGES.findall(self.asked)) and not self.heard

    def _to_check(self, act: str) -> bool:
        """An ending that should be looked at before the user hears of it."""
        event = parse(act)
        return (
            event is not None
            and event[0] in ("done", "fail")
            and self._may_check
            and (self.worked >= (1 if event[0] == "fail" else self.options.worth_checking) or self._was_quick)
        )

    async def _second_look(
        self, frame: Frame, act: str, controls: ControlList | None, stuck: bool, circles: bool
    ) -> tuple[str, bool]:
        """What to do instead, and whether the task is stuck for good. Without a second look, one that
        only seems to go in circles goes on."""
        instead = "«noop!»" if stuck else act
        if not self._may_check:
            return instead, stuck
        self.checks += 1
        name, words = parse(act) or ("", "")
        ends = name in ("done", "fail")
        why = IN_CIRCLES if not ends else (GAVE_UP if name == "fail" else FINISHED) + words
        await self.send({"type": "checking", "n": self.n})
        verdict = await self._look(frame, why, controls)
        await self.send({"type": "checked", "n": self.n, "verdict": verdict.kind if verdict else "", "text": verdict.text if verdict else ""})
        if self.cut:
            self.checks -= 1
            return act, False
        if self.said:  # the user has said something new, and that comes first
            return "«noop!»", False
        if verdict is None:
            return instead, stuck
        if verdict.kind == "missing":
            if not self._may_check:
                # Rather an honest ending than one more round.
                return ril.ending("fail", verdict.text), False
            self.said.append(f"(Check: {verdict.text})")
            self.steps.append(f"Second look: {verdict.text}")
            self.repeats.forget()
            self.rounds.forget()
            self.worked = max(self.worked, self.options.worth_checking)
            return "«noop!»", False
        if verdict.kind == "impossible":
            return ril.ending("fail", verdict.text), False
        return (act if name == "done" and words.strip('" ') else ril.ending("done", verdict.text)), False

    async def _look(self, frame: Frame, why: str, controls: ControlList | None) -> Verdict | None:
        """Ends early when the user stops the task or says something."""
        looking = asyncio.create_task(
            self.checker.look(
                today=today() + (f" Write to the user in {self.tongue}." if self.tongue else ""),
                steps=self.steps[-self.options.keep_steps :],
                why=why,
                jpeg=frame.jpeg,
                controls=controls,
                before=self.memory.besides(controls),
            )
        )
        while not (self.stopped or self.cut or self.closed or self.said):
            done, _ = await asyncio.wait({looking}, timeout=0.1)
            if done:
                return looking.result()
        looking.cancel()
        await asyncio.gather(looking, return_exceptions=True)
        return None

    async def _action(self, frame: Frame, text: str, *, final: bool) -> None:
        await self.send(
            {
                "type": "action",
                "n": self.n,
                "frame": frame.n,
                "list": frame.controls,
                "final": final,
                "text": text,
            }
        )

    def _track_held(self, command: str) -> None:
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

    def _forget_misses(self) -> None:
        """The model copies what it reads of itself, so of an action that failed twice only the last stays."""
        if len(self.turns) > 1 and self.turns[-1].reply.partition("«")[2] == self.turns[-2].reply.partition("«")[2]:
            last = self.turns.pop()
            self.turns[-1].stamp = last.stamp

    def _shorten(self) -> None:
        k = 0
        while len(self.turns) > self.options.keep_turns and k < len(self.turns) - 1:
            if self.turns[k].say:
                k += 1
            else:
                del self.turns[k]


def _thought(reply: str) -> str:
    """What stands before the action."""
    return reply.partition("«")[0] if "«" in reply else ""


def _short(text: str) -> str:
    return text if len(text) <= 300 else text[:299] + "…"
