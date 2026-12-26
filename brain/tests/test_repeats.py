# The guard against doing one thing over and over, and waiting when the provider is busy.

import asyncio

from test_live import App, ScriptedChat

from baaz_brain.agent import repeats
from baaz_brain.agent.repeats import Repeats
from baaz_brain.errors import ProviderError


def after(*acts: str) -> Repeats:
    guard = Repeats()
    for act in acts:
        guard.note(act)
    return guard


def test_a_click_nearby_is_the_same_click():
    guard = after("«click!500,450»")
    assert guard.is_again("«click!503,447»")
    assert not guard.is_again("«click!500,480»")
    assert not guard.is_again("«double!500,450»")


def test_looking_in_between_does_not_make_it_new():
    assert after("«click!5,5»", "«noop!»").is_again("«click!5,5»")


def test_something_else_in_between_does():
    assert not after("«click!5,5»", '«type!"a"»').is_again("«click!5,5»")


def test_scrolling_and_moving_about_may_go_on():
    assert not after("«scroll!-3»").is_again("«scroll!-3»")
    assert not after("«key!tab»").is_again("«key!tab»")
    assert not after("«key!shift,down»").is_again("«key!shift,down»")
    assert after("«key!cmd,t»").is_again("«key!cmd,t»")
    assert not after("«key!space»").is_again("«key!space»")
    assert after("«key!cmd,space»").is_again("«key!cmd,space»")


def test_typing_streams_unless_it_starts_like_the_last_one():
    assert not after('«type!"hello"»').holds_back('«type!"wor')
    assert after('«type!"hello"»').holds_back('«type!"hel')


def test_the_advice_comes_with_a_repeat_only():
    guard = after("«click!5,5»")
    assert guard.advice == ""
    guard.hold()
    assert "type!" in guard.advice
    guard.note("«scroll!-3»")
    assert guard.advice == ""


def test_a_click_into_a_field_is_told_at_once_and_held_back_longer():
    guard = after("«click!5,5»")
    guard.in_field = True
    assert "type!" in guard.advice
    assert guard.soon_ms > repeats.SOON_MS
    guard.note('«type!"a"»')
    assert guard.advice == ""
    assert guard.soon_ms == repeats.SOON_MS


async def play(replies: list, rounds: int = 60, **options) -> tuple[App, ScriptedChat]:
    chat = ScriptedChat(replies)
    app = App(chat, stale_after_ms=1, **options)
    app.session.say("search")
    task = asyncio.create_task(app.session.run())
    for _ in range(rounds):
        app.look(acted=app.session.need)
        await asyncio.sleep(0.005)
    app.session.close()
    await task
    return app, chat


def final(app: App) -> list[str]:
    return [m["text"] for m in app.sent if m["type"] == "action" and m["final"]]


async def test_a_quick_repeat_is_not_sent():
    app, _ = await play(["«click!5,5»", "«click!5,5»", '«type!"a"»', "«done!»"])
    assert final(app) == ["«click!5,5»", "«noop!»", '«type!"a"»', "«done!»"]
    assert sum(m["type"] == "action" and "click" in m["text"] for m in app.sent) == 1


async def test_the_same_thing_over_and_over_ends_the_task(monkeypatch):
    monkeypatch.setattr(repeats, "SOON_MS", 0)
    app, _ = await play(["«click!5,5»"] * 9)
    assert final(app).count("«click!5,5»") == repeats.MOST - 1
    assert [m["code"] for m in app.sent if m["type"] == "error"] == ["stuck"]


class BusyChat(ScriptedChat):
    def __init__(self, replies: list[str], busy: int, code: str = "rate_limit_exceeded_error"):
        super().__init__(replies)
        self.busy, self.code = busy, code

    async def stream(self, messages, **options):
        if self.busy:
            self.busy -= 1
            raise ProviderError(self.code, "slow down", retryable=self.code != "insufficient_quota_error", upstream_status=429)
        async for piece in super().stream(messages, **options):
            yield piece


async def busy(chat: BusyChat) -> App:
    app = App(chat, stale_after_ms=1, busy_ms=1)
    app.session.say("search")
    task = asyncio.create_task(app.session.run())
    for _ in range(60):
        app.look(acted=app.session.need)
        await asyncio.sleep(0.005)
    app.session.close()
    await task
    return app


async def test_too_many_requests_are_waited_out_and_the_request_is_kept():
    chat = BusyChat(["«done!»"], busy=3)
    app = await busy(chat)
    assert final(app) == ["«done!»"]
    assert not [m for m in app.sent if m["type"] == "error"]
    assert "search" in str(chat.requests[0][-1])


async def test_an_empty_wallet_is_not_waited_for():
    app = await busy(BusyChat(["«done!»"], busy=1, code="insufficient_quota_error"))
    assert [m["code"] for m in app.sent if m["type"] == "error"] == ["insufficient_quota_error"]


def test_with_cmd_a_key_goes_all_the_way_so_once_is_enough():
    assert after("«key!shift,cmd,down»").is_again("«key!shift,cmd,down»")
    assert not after("«key!shift,down»").is_again("«key!shift,down»")
