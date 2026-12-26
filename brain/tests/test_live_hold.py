# The live loop while the app checks an action or waits for the user's yes: no new turn, however long
# it takes, and then on from a fresh screenshot.

import asyncio

from test_live import App, ScriptedChat, text_of

from baaz_brain.agent.live import MOUSE
from baaz_brain.api.live import Hold, Incoming, Resume


async def held_app(chat: ScriptedChat, **options) -> tuple[App, asyncio.Task]:
    """An app whose first action is waiting for a check."""
    app = App(chat, **options)

    async def receive(message: dict) -> None:
        app.sent.append(message)
        if message["type"] == "action" and not app.session.checking and len(chat.requests) == 1:
            app.session.wait(1)

    app.session.send = receive
    app.look()
    app.session.say("send it")
    task = asyncio.create_task(app.session.run())
    await asyncio.sleep(0.03)
    assert app.session.checking and len(chat.requests) == 1
    return app, task


async def finish(app: App, task: asyncio.Task) -> None:
    app.session.close()
    await task


async def test_takes_no_turn_while_held_even_past_the_stale_limit():
    chat = ScriptedChat(["«click!5,5»", "«done!»"])
    app, task = await held_app(chat, stale_after_ms=10)
    for _ in range(5):
        app.look(acted=0)
        await asyncio.sleep(0.02)
    assert len(chat.requests) == 1
    app.session.did(1, app.clock)
    app.session.go_on(1)
    app.look(acted=1)
    await asyncio.sleep(0.05)
    assert len(chat.requests) == 2
    await finish(app, task)


async def test_after_a_yes_it_waits_for_a_fresh_screenshot():
    chat = ScriptedChat(["«click!5,5»", "«done!»"])
    app, task = await held_app(chat, stale_after_ms=200)
    await asyncio.sleep(0.25)
    app.look(acted=0)
    app.session.go_on(1)
    await asyncio.sleep(0.05)
    assert len(chat.requests) == 1
    app.session.did(1, app.clock)
    app.look(acted=1)
    await asyncio.sleep(0.05)
    assert len(chat.requests) == 2
    await finish(app, task)


async def test_words_said_while_held_wait_too():
    chat = ScriptedChat(["«click!5,5»", "«done!»"])
    app, task = await held_app(chat)
    app.session.say("and then the other one")
    app.look()
    await asyncio.sleep(0.05)
    assert len(chat.requests) == 1
    app.session.go_on(1)
    await asyncio.sleep(0.05)
    assert text_of(chat.requests[1][-1]).endswith("and then the other one")
    await finish(app, task)


async def test_a_refused_action_is_told_with_the_next_request():
    chat = ScriptedChat(["«click!5,5»", "«done!»"])
    app, task = await held_app(chat)
    app.session.error(1, "the user did not allow it")
    app.session.stop()
    app.look()
    await asyncio.sleep(0.05)
    assert app.session.resting and not app.session.checking and len(chat.requests) == 1
    app.session.say("open notes instead")
    app.look()
    await asyncio.sleep(0.05)
    told = text_of(chat.requests[1][-1])
    assert "was not carried out: the user did not allow it" in told
    assert told.endswith("open notes instead")
    await finish(app, task)


def test_what_was_let_go_is_no_longer_held():
    app = App(ScriptedChat([]))
    app.session.pressed = ["cmd", "w", MOUSE]
    app.session.wait(1)
    app.session.go_on(1)
    assert app.session.pressed == ["cmd", "w", MOUSE]
    app.session.wait(2)
    app.session.go_on(2, let_go=True)
    assert app.session.pressed == ["cmd"]


async def test_late_news_of_a_stopped_action_holds_nothing_up():
    chat = ScriptedChat(["«click!5,5»", "«done!»"])
    app, task = await held_app(chat)
    app.session.stop()
    app.session.wait(1)
    assert not app.session.checking
    app.session.wait(2)
    app.session.go_on(1)
    assert app.session.checking == 2
    await finish(app, task)


def test_the_messages():
    assert isinstance(Incoming.validate_json('{"type":"hold","act":3}'), Hold)
    resume = Incoming.validate_json('{"type":"resume","act":3,"let_go":true}')
    assert isinstance(resume, Resume) and resume.let_go
