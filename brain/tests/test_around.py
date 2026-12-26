# What the model is told besides the app in front: running apps, the Dock, the desktop, how far a list is
# scrolled, tips, and what a click landed on. And what it is told when it says too much or goes on too long.

from test_controls import SAVE, controls
from test_live import App, ScriptedChat, text_of

from baaz_brain.agent.live import Frame
from baaz_brain.agent.repeats import MOST_SCROLLS, Repeats
from baaz_brain.agent.tips import tip

WARP = {"n": 2, "kind": "app in the Dock", "name": "Warp", "layer": "Dock", "value": "not running"}
FILE = {"n": 3, "kind": "icon", "name": "notes.md", "layer": "desktop"}
APPS = [{"n": 1, "name": "Finder"}, {"n": 4, "name": "Notes", "front": True}, {"n": 5, "name": "Maps", "hidden": True}]


def test_apps_dock_and_desktop_take_one_line_each():
    text = controls(SAVE, WARP, FILE, apps=APPS).text
    assert 'Running apps: A1 "Finder", A4 "Notes" (in front), A5 "Maps" (hidden).' in text
    assert 'Icons in the Dock: #2 "Warp" (not running).' in text
    assert 'Files on the desktop: #3 "notes.md".' in text
    assert "app in the Dock" not in text


def test_a_button_and_a_dock_icon_of_one_name_are_not_twins():
    assert '#1 button "Save"\n' in controls(SAVE, {**WARP, "name": "Save"}).text


def test_apps_that_come_and_go_are_news():
    old, new = controls(SAVE, apps=APPS), controls(SAVE, apps=[*APPS[:2], {"n": 6, "name": "Preview"}])
    assert new.news(old) == "Preview is running now; Maps is not running any more"


def test_the_dock_is_no_news():
    assert controls(SAVE, {**WARP, "value": ""}).news(controls(SAVE, WARP)) == ""


def test_how_far_it_is_scrolled():
    top, end = ({"x": 10, "y": 20, "at": at} for at in (0, 100))
    assert "Scrolled: what is around 10,20 is at the very top." in controls(SAVE, scrolls=[top]).text
    assert controls(SAVE, scrolls=[end]).news(controls(SAVE, scrolls=[top])) == "scrolled: what is around 10,20 is at the very end"


def test_a_tip_only_for_the_app_in_front():
    assert "Calculator" in tip("Calculator") and tip("Some App") == ""


def test_names_in_a_rename_and_in_a_copied_text():
    found = controls(SAVE, FILE)
    assert found.named('«rename!#3,"plan #1"»') == '«rename!#icon "notes.md","plan #1"»'
    assert found.named('«copy!"room #1"»') == '«copy!"room #1"»'


def test_scrolling_the_same_way_has_an_end():
    guard = Repeats()
    for _ in range(MOST_SCROLLS):
        assert not guard.scrolls_on("«scroll!-10,490,400»")
        guard.note("«scroll!-10,490,400»", moved_on=True)
    assert guard.scrolls_on("«scroll!-10,490,400»")
    assert not guard.scrolls_on("«scroll!10,490,400»")


async def test_what_a_click_landed_on_is_told():
    chat = ScriptedChat(["«click!500,500»", '«done!"ok"»'])
    app = App(chat)
    did = app.session.did
    app.session.did = lambda act, done: did(act, done, hit="the icon “Warp” in Dock")
    app.look()
    app.session.say("click preview")
    await app.run(lambda: len(app.finals()) == 2)
    assert "Your last action landed on the icon “Warp” in Dock." in text_of(chat.requests[1][-1])


async def test_copied_is_not_believed_when_the_clipboard_is_as_it_was():
    chat = ScriptedChat(['«done!"Copied the name."»', '«copy!"notes.md"»', '«done!"Copied the name."»'])
    app = App(chat)
    original = app.session.frame
    app.session.frame = lambda frame: original(Frame(**{**frame.__dict__, "copied": len(app.finals()) > 1}))
    app.look()
    app.session.say("copy the name of that file")
    task_done = lambda: app.session.resting and len(app.finals()) == 3  # noqa: E731
    import asyncio

    async def looks():
        while not task_done():
            await asyncio.sleep(0.02)
            app.look(acted=len(app.finals()))

    looking = asyncio.create_task(looks())
    await app.run(task_done)
    await looking
    assert app.finals() == ["«noop!»", '«copy!"notes.md"»', '«done!"Copied the name."»']
    assert "nothing has been put on the clipboard" in text_of(chat.requests[1][-1])


async def test_the_model_is_reminded_by_name_what_it_pressed():
    chat = ScriptedChat(["«click!#1»", '«done!"ok"»'])
    app = App(chat)
    app.session.lists.add(controls(SAVE))
    original = app.session.frame
    app.session.frame = lambda frame: original(Frame(**{**frame.__dict__, "controls": 1}))
    app.look()
    app.session.say("save it")
    await app.run(lambda: len(app.finals()) == 2)
    assert 'It was click!#button "Save".' in text_of(chat.requests[1][-1])
