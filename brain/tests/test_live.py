# The live loop with a scripted model: no network, no screen.
# Every screenshot says how long after the last action it was taken; only the newest is sent.

import asyncio
import itertools
import json
import struct

import pytest

from baaz_brain.agent import ril
from baaz_brain.agent.checker import Checker
from baaz_brain.agent.live import Frame, LiveOptions, LiveSession
from baaz_brain.api.live import read_frame

JPEG = b"\xff\xd8\xff\xe0" + b"0" * 20


class ScriptedChat:
    def __init__(self, replies: list[str]):
        self.replies = list(replies)
        self.requests: list[list[dict]] = []

    async def stream(self, messages, *, max_tokens=512, temperature=0):
        self.requests.append(messages)
        reply = self.replies.pop(0) if self.replies else "«noop!»"
        for k in range(0, len(reply), 4):
            await asyncio.sleep(0)
            yield reply[k : k + 4]

    async def warm_up(self) -> None:
        pass


class App:
    def __init__(self, chat: ScriptedChat, checker: Checker | None = None, **options):
        self.sent: list[dict] = []
        self.session = LiveSession(chat, self.receive, LiveOptions(**{"noop_ms": 0, "quiet_ms": 0, "typed_ms": 0, "wants_words": False} | options), checker)
        self.frames = 0
        self.clock = 1000.0

    async def receive(self, message: dict) -> None:
        self.sent.append(message)
        if message["type"] == "action" and message["final"]:
            self.clock += 20
            self.session.did(message["n"], self.clock)
            self.look(acted=message["n"])

    def look(self, acted: int = 0) -> None:
        self.clock += 100
        self.session.frame(Frame(n=self.frames, t=self.clock, acted=acted, jpeg=JPEG))
        self.frames += 1

    async def run(self, until, seconds: float = 2) -> None:
        task = asyncio.create_task(self.session.run())
        try:
            async with asyncio.timeout(seconds):
                while not until():
                    await asyncio.sleep(0.005)
        finally:
            self.session.close()
            await task

    def finals(self) -> list[str]:
        return [m["text"] for m in self.sent if m["type"] == "action" and m["final"]]


def text_of(message: dict) -> str:
    content = message["content"]
    if isinstance(content, str):
        return content
    return "\n".join(part["text"] for part in content if part["type"] == "text")


async def test_acts_waits_and_finishes():
    chat = ScriptedChat(["«key!cmd,space»", "«noop!»", '«type!"Chrome"»', '«done!"Opened Chrome"»'])
    app = App(chat)
    app.look()
    app.session.say("chrome kholo")
    await app.run(lambda: app.session.resting and len(app.finals()) == 4)

    assert app.finals() == [
        "«key!cmd,space»",
        "«noop!»",
        '«type!"Chrome"»',
        '«done!"Opened Chrome"»',
    ]
    assert text_of(chat.requests[0][-1]) == "chrome kholo"
    assert text_of(chat.requests[1][-1]).startswith("Taken 0.10 s after your last action.")
    images = [m for m in chat.requests[-1] if not isinstance(m["content"], str)]
    assert len(images) == 1 and images[0] is chat.requests[-1][-1]
    assert "This screenshot has been collapsed." in chat.requests[-1][1]["content"]
    assert len(chat.requests) == 4


async def test_streams_the_action_while_it_is_written():
    app = App(ScriptedChat(['«type!"Hello there"»', "«done!»"]))
    app.look()
    app.session.say("type hello there")
    await app.run(lambda: app.session.resting and len(app.finals()) == 2)
    growing = [m["text"] for m in app.sent if m["type"] == "action" and m["n"] == 1]
    assert len(growing) > 2 and growing[0] != growing[-1]
    assert all(b.startswith(a) for a, b in itertools.pairwise(growing))


async def test_a_reply_without_a_program_is_reported_then_ends():
    chat = ScriptedChat(["I think it is open.", "Yes, it is open."])
    app = App(chat)
    app.look()
    app.session.say("is it open?")
    await app.run(lambda: app.session.resting and len(app.finals()) == 2)
    assert ril.NOTHING.strip() in text_of(chat.requests[1][-1])
    assert app.finals()[1].endswith("«done!»")


async def test_an_error_from_the_app_reaches_the_model():
    chat = ScriptedChat(["«click!abc,5»", "«done!»"])
    app = App(chat)
    original = app.receive

    async def receive(message: dict) -> None:
        if message["type"] == "action" and message["final"] and message["n"] == 1:
            app.session.error(1, "click!abc,5 is not valid")
        await original(message)

    app.session.send = receive
    app.look()
    app.session.say("click it")
    await app.run(lambda: app.session.resting and len(app.finals()) == 2)
    assert "Error in it: click!abc,5 is not valid." in text_of(chat.requests[1][-1])


async def test_waits_for_a_screenshot_taken_after_the_action():
    chat = ScriptedChat(["«click!5,5»", "«done!»"])
    app = App(chat, stale_after_ms=10_000)
    held: list[dict] = []

    async def receive(message: dict) -> None:
        app.sent.append(message)
        if message["type"] == "action" and message["final"]:
            held.append(message)

    app.session.send = receive
    app.look()
    app.session.say("click it")
    task = asyncio.create_task(app.session.run())
    await asyncio.sleep(0.05)
    app.look(acted=0)
    await asyncio.sleep(0.05)
    assert len(chat.requests) == 1
    app.session.did(1, app.clock)
    app.look(acted=1)
    await asyncio.sleep(0.05)
    app.session.close()
    await task
    assert len(chat.requests) == 2


async def test_stop_sends_nothing_more():
    app = App(ScriptedChat(['«type!"' + "a" * 400 + '"»']))
    app.look()
    app.session.say("type a lot")
    task = asyncio.create_task(app.session.run())
    while not app.sent:
        await asyncio.sleep(0)
    app.session.stop()
    count = len(app.sent)
    await asyncio.sleep(0.05)
    app.session.close()
    await task
    assert app.session.resting and len(app.sent) == count


def test_read_frame():
    header = json.dumps({"n": 3, "t": 12.5, "acted": 2, "pointer": [10, 20]}).encode()
    frame = read_frame(struct.pack("<I", len(header)) + header + JPEG)
    assert (frame.n, frame.acted, frame.pointer, frame.jpeg) == (3, 2, (10, 20), JPEG)
    with pytest.raises(ValueError):
        read_frame(struct.pack("<I", len(header)) + header + b"not a picture")
    with pytest.raises(ValueError):
        read_frame(b"\x00")


async def test_a_turn_waits_until_the_screen_has_come_to_rest():
    chat = ScriptedChat(["«click!5,5»", "«done!»"])
    app = App(chat)
    session = app.session
    app.look()
    app.look = lambda acted=0: None  # from here on the screenshots are the test's own
    session.say("open it")
    task = asyncio.create_task(session.run())

    def look(changed: bool, moving: bool) -> None:
        app.clock += 100
        session.frame(Frame(app.frames, app.clock, 1, JPEG, changed=changed, moving=moving))
        app.frames += 1

    while not session.need:
        await asyncio.sleep(0.002)
    look(changed=False, moving=False)
    await asyncio.sleep(0.03)
    look(changed=True, moving=True)
    await asyncio.sleep(0.03)
    assert len(chat.requests) == 1
    look(changed=True, moving=False)
    await asyncio.sleep(0.03)
    assert len(chat.requests) == 2
    assert "The screen has changed since." in text_of(chat.requests[1][-1])
    session.close()
    await task


async def test_a_screen_that_never_changes_is_not_waited_for_long():
    chat = ScriptedChat(["«click!5,5»", "«done!»"])
    app = App(chat, effect_ms=40)
    app.look()
    app.look = lambda acted=0: None  # from here on the screenshots are the test's own
    app.session.say("open it")
    task = asyncio.create_task(app.session.run())
    while not app.session.need:
        await asyncio.sleep(0.002)
    for _ in range(12):
        app.session.frame(Frame(app.frames, app.clock, 1, JPEG, changed=False))
        app.frames += 1
        await asyncio.sleep(0.01)
    assert "Nothing has changed since." in text_of(chat.requests[1][-1])
    app.session.close()
    await task


@pytest.mark.parametrize(
    ("answer", "words"),
    [
        ('«answer!"It is called "my note.txt"."»', 'It is called "my note.txt".'),
        ('«done!"Renamed to \\"a\\" and "b""»', 'Renamed to "a" and "b"'),
        ('«done!"Plain."»', "Plain."),
        ('«done!"Ho gaya.""»', "Ho gaya."),
    ],
)
async def test_quotes_inside_an_ending_do_not_cut_it_off(answer, words):
    app = App(ScriptedChat([answer]))
    app.look()
    app.session.say("what is it called")
    await app.run(lambda: app.finals())
    reader = ril.Reader()
    assert reader.feed(app.finals()[0])[-1][2] == [words]


async def test_quotes_in_a_menu_path_do_not_break_it():
    app = App(ScriptedChat(['«menu!"File > Compress "plan.txt""»']))
    app.look()
    app.session.say("zip it")
    await app.run(lambda: app.finals())
    assert ril.Reader().feed(app.finals()[0])[-1][2] == ['File > Compress "plan.txt"']


async def test_nothing_done_and_nothing_said_is_asked_about_once():
    chat = ScriptedChat(['«done!""»', '«done!"Keynote is not in the Dock."»'])
    app = App(chat, wants_words=True)
    app.look()
    app.session.say("take Keynote out of the Dock")
    await app.run(lambda: app.session.resting and len(app.finals()) == 2)
    assert app.finals() == ["«noop!»", '«done!"Keynote is not in the Dock."»']
    assert "you ended without a word" in text_of(chat.requests[1][-1])
