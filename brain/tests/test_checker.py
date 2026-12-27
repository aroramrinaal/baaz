# The second look before the end and when the loop goes round in circles.

import asyncio

from test_live import JPEG, App, ScriptedChat, text_of

from baaz_brain.agent import ril
from baaz_brain.agent.checker import Checker, read
from baaz_brain.agent.controls import ControlList
from baaz_brain.agent.live import Frame
from baaz_brain.errors import ProviderError

WORK = ["«click!5,5»", '«type!"a"»']


async def play(replies: list[str], verdicts: list[str], *, say: str = "do it", **options):
    chat, second = ScriptedChat(replies), ScriptedChat(verdicts)
    app = App(chat, Checker(second), stale_after_ms=1, **options)
    app.session.say(say)
    task = asyncio.create_task(app.session.run())
    try:
        for _ in range(300):
            app.look(acted=app.session.need)
            await asyncio.sleep(0.003)
            if app.session.resting:
                break
    finally:
        app.session.close()
        await task
    return app, chat, second


def test_the_answers():
    assert read("DONE: Ho gaya.").kind == "done"
    assert read("\n**MISSING**: the year").kind == "missing"
    assert read("IMPOSSIBLE: no such page").text == "no such page"
    assert read("I think so") is None


async def test_done_is_looked_at_and_sent_only_when_it_is_true():
    app, chat, second = await play(
        [*WORK, '«done!"All done"»', "«click!9,9»", '«done!"Now it is"»'],
        ["MISSING: the year is wrong. Set 2027.", "DONE: Set."],
    )
    assert app.finals() == [*WORK, "«noop!»", "«click!9,9»", '«done!"Now it is"»']
    assert not any("All done" in m.get("text", "") for m in app.sent)
    assert "(Check: the year is wrong. Set 2027.)" in text_of(chat.requests[3][-1])
    asked = text_of(second.requests[0][0])
    assert "The user: do it" in asked and 'The agent: type!"a"' in asked and "All done" in asked
    assert [m["verdict"] for m in app.sent if m["type"] == "checked"] == ["missing", "done"]


async def test_a_single_step_is_not_looked_at():
    app, _, second = await play(["«click!5,5»", '«done!"ok"»'], [])
    assert app.finals()[-1] == '«done!"ok"»' and not second.requests


async def test_without_a_usable_answer_the_agents_word_counts():
    app, *_ = await play([*WORK, '«done!"ok"»'], ["hm"])
    assert app.finals()[-1] == '«done!"ok"»'


async def test_giving_up_gets_another_way():
    app, *_ = await play(
        [*WORK, '«fail!"no"»', "«click!9,9»", '«done!"ok"»'], ["MISSING: Use the menu.", "DONE: ok"]
    )
    assert app.finals()[-2:] == ["«click!9,9»", '«done!"ok"»']


async def test_going_round_between_two_steps_gets_a_second_look():
    around = ["«click!5,5»", "«click!500,500»"]
    app, _, second = await play([*around * 3, '«done!"ok"»'], ["MISSING: Pick London.", "DONE: ok"])
    assert "round in circles" in text_of(second.requests[0][0])
    assert app.finals()[-1] == '«done!"ok"»'
    assert not [m for m in app.sent if m["type"] == "error"]


async def test_circles_end_when_there_are_no_looks_left():
    app, _, second = await play(["«click!5,5»", "«click!500,500»"] * 40, ["MISSING: x"] * 9, most_checks=2)
    assert len(second.requests) == 2
    assert app.finals()[-1] == '«fail!"x"»'


async def test_the_user_comes_before_a_second_look():
    class Slow(ScriptedChat):
        async def stream(self, messages, **options):
            app.session.say("no, stop there")
            await asyncio.sleep(5)
            yield "DONE"

    chat = ScriptedChat([*WORK, '«done!"a"»', '«done!"b"»'])
    app = App(chat, Checker(Slow([])), stale_after_ms=1)
    app.session.say("do it")
    task = asyncio.create_task(app.session.run())
    for _ in range(200):
        app.look(acted=app.session.need)
        await asyncio.sleep(0.003)
    app.session.close()
    await task
    assert app.finals()[-1] == '«done!"b"»'
    assert "no, stop there" in text_of(chat.requests[-1][-1])


async def test_a_busy_provider_is_asked_once_more():
    class Busy(ScriptedChat):
        async def stream(self, messages, **options):
            if not self.requests:
                self.requests.append(messages)
                raise ProviderError("busy", "slow down", retryable=True, upstream_status=429)
            async for piece in super().stream(messages, **options):
                yield piece

    checker = Checker(Busy(["DONE: ok"]))
    verdict = await checker.look(today="", steps=[], why="", jpeg=JPEG, controls=None)
    assert verdict and verdict.kind == "done"


async def test_the_model_acts_by_number_and_reads_what_it_did():
    def controls(number: int, on: bool) -> ControlList:
        item = {"n": 7, "kind": "switch", "name": "Reduce motion", "on": on}
        return ControlList(id=number, app="Settings", window="", items=[item])

    chat = ScriptedChat(["«click!#7»", "«done!»"])
    app = App(chat)
    session = app.session
    session.lists.add(controls(1, False))
    session.lists.add(controls(2, True))
    app.look = lambda acted=0: None  # the screenshots are the test's own
    session.frame(Frame(0, 1000, 0, JPEG, reading=True))
    session.say("reduce motion on karo")
    task = asyncio.create_task(session.run())
    await asyncio.sleep(0.05)
    assert not chat.requests  # the controls are still being read
    session.frame(Frame(1, 1100, 0, JPEG, controls=1))
    while not session.need:
        await asyncio.sleep(0.002)
    session.frame(Frame(2, 1300, 1, JPEG, changed=True, controls=2))
    while not session.resting:
        await asyncio.sleep(0.002)
    session.close()
    await task
    assert '#7 switch "Reduce motion" is off' in text_of(chat.requests[0][-1])
    assert app.sent[0]["list"] == 1
    assert 'Different now: switch "Reduce motion" is on.' in text_of(chat.requests[1][-1])
    assert session.steps[1] == (
        'The agent: click!#switch "Reduce motion" → switch "Reduce motion" is on'
    )


async def test_what_the_mac_says_about_a_step_reaches_the_model_and_the_steps():
    chat = ScriptedChat(['«remind!"Pay rent","2026-12-30"»', '«change!"R1","date","2027-01-05"»', "«done!»"])
    app = App(chat, stale_after_ms=1, effect_ms=9999)
    app.session.say("remind me")
    receive = app.session.send

    async def told(message: dict) -> None:
        if message["type"] == "action" and message["final"] and message["n"] < 3:
            app.session.tell(message["n"], f"Saved: number {message['n']}")
        await receive(message)

    app.session.send = told
    app.look()
    await app.run(lambda: app.session.resting and len(app.finals()) == 3)
    assert "The Mac says about it: Saved: number 1" in text_of(chat.requests[1][-1])
    assert app.session.steps[1] == (
        'The agent: remind!"Pay rent","2026-12-30" → the Mac says: Saved: number 1'
    )


async def test_an_ending_without_quotes_is_not_cut_off_at_a_comma():
    app, *_ = await play(["«done!Sabse sasta BA, 73,775»"], [])
    assert app.finals() == ['«done!"Sabse sasta BA, 73,775"»']
    assert ril.quoted_end("«done!\\u00abAdded, two»") == '«done!"Added, two"»'


async def test_the_model_is_told_which_language_to_write():
    chat = ScriptedChat(["«done!»"])
    app = App(chat)
    app.look()
    app.session.say("open notes", "English")
    await app.run(lambda: app.session.resting and app.finals())
    assert "Write to the user in English." in text_of(chat.requests[0][-1])


async def test_a_slow_second_look_gets_help_from_the_quick_one():
    class Slow(ScriptedChat):
        async def stream(self, messages, **options):
            await asyncio.sleep(5)
            yield "MISSING: too late"

    checker = Checker(Slow([]), ScriptedChat(["DONE: ok"]), patience=0.05)
    verdict = await checker.look(today="", steps=[], why="", jpeg=b"", controls=None)
    assert verdict and verdict.kind == "done"


async def test_fewer_steps_than_changes_asked_for_are_looked_at():
    said = "work it out, add it to the plan and save it"
    app, _, second = await play(['«type!"2*3="»', '«done!"Added and saved."»', "«key!cmd,s»", '«done!"Saved."»'], ["MISSING: it was not added", "DONE: ok"], say=said)
    assert len(second.requests) == 2 and app.finals()[1] == "«noop!»"
