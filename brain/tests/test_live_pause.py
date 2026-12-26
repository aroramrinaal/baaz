# The live loop while the user has the Mac: nothing goes on, a turn under way is dropped, and afterwards
# it goes on with the same request from a new screenshot.

import asyncio

from test_live import App, ScriptedChat, text_of

from baaz_brain.agent.checker import Verdict
from baaz_brain.agent.live import MEANWHILE
from baaz_brain.api.live import CarryOn, Incoming, Pause


class SlowChat(ScriptedChat):
    """Waits in the middle of its first answer until it is let go."""

    def __init__(self, replies):
        super().__init__(replies)
        self.go = asyncio.Event()

    async def stream(self, messages, **options):
        first = not self.requests
        self.requests.append(messages)
        reply = self.replies.pop(0) if self.replies else "«noop!»"
        yield reply[:9]
        if first:
            await self.go.wait()
        yield reply[9:]


async def running(app: App) -> asyncio.Task:
    task = asyncio.create_task(app.session.run())
    await asyncio.sleep(0.03)
    return task


async def finish(app: App, task: asyncio.Task) -> None:
    app.session.close()
    await task


async def test_a_turn_under_way_is_dropped_and_the_request_is_not_lost():
    chat = SlowChat(['«type!"Hello"»', "«click!7,7»", "«done!»"])
    app = App(chat)
    app.look()
    app.session.say("write hello")
    task = await running(app)
    app.session.pause()
    chat.go.set()
    app.look()
    await asyncio.sleep(0.05)
    assert app.finals() == [] and len(chat.requests) == 1

    app.session.carry_on(used=True)
    await asyncio.sleep(0.03)
    assert len(chat.requests) == 1  # the screenshots from before are of no use
    app.look()
    await asyncio.sleep(0.05)
    told = text_of(chat.requests[1][-1])
    assert MEANWHILE in told and told.endswith("write hello")
    assert app.finals()[0] == "«click!7,7»"
    assert MEANWHILE not in text_of(chat.requests[2][-1])
    await finish(app, task)


async def test_between_two_turns():
    chat = ScriptedChat(["«click!5,5»", "«done!»"])
    app = App(chat)
    send = app.session.send

    async def receive(message: dict) -> None:
        if message["type"] == "action" and message["final"] and message["n"] == 1:
            app.sent.append(message)
            app.session.pause()
            return
        await send(message)

    app.session.send = receive
    app.look()
    app.session.say("press it")
    task = await running(app)
    app.look(acted=1)
    await asyncio.sleep(0.05)
    assert len(chat.requests) == 1
    # The app says that the click was never carried out.
    app.session.error(1, "the user took over before it was carried out")
    app.session.carry_on(used=True)
    app.look(acted=1)
    await asyncio.sleep(0.05)
    told = text_of(chat.requests[1][-1])
    assert "the user took over before it was carried out" in told and MEANWHILE in told
    await finish(app, task)


async def test_only_talking_is_not_told_as_using_the_mac():
    chat = ScriptedChat(["«noop!»", "«done!»"])
    app = App(chat)
    app.session.say("open notes")
    app.session.pause()
    task = await running(app)
    app.session.say("no, open mail")
    app.look()
    await asyncio.sleep(0.03)
    assert not chat.requests
    app.session.carry_on()
    app.look()
    await asyncio.sleep(0.05)
    told = text_of(chat.requests[0][-1])
    assert told.endswith("open notes no, open mail") and MEANWHILE not in told
    await finish(app, task)


async def test_a_second_look_under_way_is_dropped_too():
    class SlowLook:
        looks = 0

        async def look(self, **_):
            self.looks += 1
            await asyncio.sleep(0.2 if self.looks == 1 else 0)
            return Verdict("done", "Saved.")

    checker = SlowLook()
    chat = ScriptedChat(["«click!5,5»", "«click!60,60»", '«done!"Saved"»', '«done!"Saved"»'])
    app = App(chat, checker)
    app.look()
    app.session.say("save it")
    task = await running(app)
    assert checker.looks == 1 and len(app.finals()) == 2
    app.session.pause()
    await asyncio.sleep(0.15)
    assert len(app.finals()) == 2 and not app.session.resting
    app.session.carry_on(used=True)
    app.look(acted=2)
    await asyncio.sleep(0.1)
    assert app.finals()[-1] == '«done!"Saved"»' and app.session.resting and checker.looks == 2
    await finish(app, task)


async def test_stop_ends_a_pause():
    chat = ScriptedChat(["«done!»"])
    app = App(chat)
    app.session.pause()
    app.session.stop()
    task = await running(app)
    app.session.say("open notes")
    app.look()
    await asyncio.sleep(0.05)
    assert len(chat.requests) == 1
    app.session.carry_on(used=True)  # late, and about nothing any more
    assert not app.session.meanwhile
    await finish(app, task)


def test_the_messages():
    assert isinstance(Incoming.validate_json('{"type":"pause"}'), Pause)
    carry_on = Incoming.validate_json('{"type":"carry_on","used":true}')
    assert isinstance(carry_on, CarryOn) and carry_on.used
