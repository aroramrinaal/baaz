# The live loop with a web page in front: it waits while the page is on its way, keeps the lines of a page that
# was read, and does not answer from a text that is cut off.

from test_live import App, ScriptedChat, text_of

from baaz_brain.agent.controls import ControlList
from baaz_brain.agent.live import Frame

JPEG = b"\xff\xd8\xff\xe0" + b"0" * 20


def frame(acted: int, **about) -> Frame:
    return Frame(n=99, t=2000, acted=acted, jpeg=JPEG, changed=True, **about)


def test_a_page_on_its_way_is_waited_for_but_not_for_ever():
    session = App(ScriptedChat([])).session
    session.need, session.need_at = 1, __import__("time").perf_counter() * 1e3
    assert not session._settled(frame(1, loading=True))
    session.need_at -= session.options.load_ms + 1000
    assert session._settled(frame(1, loading=True))


async def test_the_text_of_a_page_keeps_its_lines():
    chat = ScriptedChat(["«read!»", '«answer!"60 rupees"»'])
    app = App(chat)
    app.session.say("what is a ticket?")

    async def receive(message: dict) -> None:
        app.sent.append(message)
        if message["type"] == "action" and message["final"]:
            app.clock += 20
            app.session.tell(message["n"], "Text of the page:\n## Tickets\nadults |  60 rupees |")
            app.session.did(message["n"], app.clock)
            app.look(acted=message["n"])

    app.session.send = receive
    app.look()
    await app.run(lambda: len(app.finals()) == 2)
    assert "## Tickets\nadults | 60 rupees |" in text_of(chat.requests[1][-1])


async def test_an_answer_from_a_line_that_is_cut_off_is_sent_back_once():
    chat = ScriptedChat(['«answer!"Your visit is on 7 Jan"»', '«answer!"Your visit is on 7 Jan"»'])
    app = App(chat)
    row = {"n": 5, "kind": "button", "name": "Dentist Your visit is on 7 Jan…"}
    app.session.lists.add(ControlList(id=1, app="Google Chrome", items=[row], page={"address": "chat.example"}))

    def look(acted: int = 0) -> None:
        app.clock += 100
        app.session.frame(Frame(n=app.frames, t=app.clock, acted=acted, jpeg=JPEG, controls=1))
        app.frames += 1

    app.look = look
    app.session.say("when is my visit?")
    app.look()
    await app.run(lambda: len(app.finals()) == 2)
    assert app.finals() == ["«noop!»", '«answer!"Your visit is on 7 Jan"»']
    assert "cut off" in text_of(chat.requests[1][-1]) and "#5" in text_of(chat.requests[1][-1])
