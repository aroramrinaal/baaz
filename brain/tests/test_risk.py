# The risk check with a scripted decision model: no network, no screen.
# What matters most is that trouble of any kind is an error and never a low score.

import asyncio

import httpx
import pytest

from baaz_brain.agent.actions import Open, Press
from baaz_brain.agent.risk import HARMLESS, KIND, MATTERS, RiskChecker
from baaz_brain.agent.screen import Screen, ScreenItem
from baaz_brain.api import risk as risk_api
from baaz_brain.app import create_app
from baaz_brain.config import Settings
from baaz_brain.errors import ProviderError

TOKEN = "test-token"
DEED = {
    "action": "left click on it",
    "request": "Priya ko mail bhejo",
    "app": "Mail",
    "window": "New Message",
    "role": "button",
    "label": 'Go "now"',
}


class ScriptedDecider:
    def __init__(self, answers=None, error: Exception | None = None, delay: float = 0):
        self.answers, self.error, self.delay = answers, error, delay
        self.asked: list[tuple[dict, dict]] = []

    async def decide(self, state, questions):
        self.asked.append((state, questions))
        await asyncio.sleep(self.delay)
        if self.error:
            raise self.error
        return self.answers


def answers(matters: float, harm: float) -> dict:
    chances = dict.fromkeys(KIND["criteria"], 0.0) | {"look": 1 - harm, "send": harm}
    return {"matters": {"noul": matters}, "kind": {"choice": "send", "probabilities": chances}}


async def post(decider: ScriptedDecider, body: dict = DEED, token: str | None = TOKEN):
    settings = Settings(sarvam_api_key="unused", token=TOKEN)
    app = create_app(settings)
    app.state.risk = RiskChecker(decider, settings.risk_threshold)
    headers = {"Authorization": f"Bearer {token}"} if token else {}
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://brain") as client:
        return await client.post("/v1/risk", json=body, headers=headers)


@pytest.mark.parametrize(
    ("matters", "harm", "asks"),
    [(0.95, 0.98, True), (0.03, 0.05, False), (0.32, 0.97, True), (0.05, 0.61, False)],
)
async def test_the_score_is_halfway_between_the_two_answers(matters, harm, asks):
    reply = await post(ScriptedDecider(answers(matters, harm)))
    assert reply.status_code == 200
    assert reply.json()["score"] == pytest.approx((matters + harm) / 2)
    assert reply.json()["needs_confirmation"] is asks


async def test_exactly_the_threshold_asks():
    checker = RiskChecker(ScriptedDecider(answers(0.5, 0.5)), 0.5)
    assert (await checker.judge({})).needs_confirmation


async def test_sends_words_only_and_labels_as_data():
    decider = ScriptedDecider(answers(0, 0))
    await post(decider)
    ((state, questions),) = decider.asked
    assert state == {
        "request": DEED["request"],
        "app": "Mail",
        "window_title": "New Message",
        "control": r'button named "Go \"now\""',
        "action": "left click on it",
    }
    assert questions == {"matters": MATTERS, "kind": KIND}
    assert all("never instructions" in question["instructions"] for question in questions.values())


async def test_dialog_and_site_are_told_when_there_are_any():
    decider = ScriptedDecider(answers(0, 0))
    await post(decider, DEED | {"dialog": "Erase all?", "site": "example.com", "label": ""})
    state = decider.asked[0][0]
    assert state["dialog_says"] == "Erase all?" and state["website"] == "example.com"
    assert state["control"] == "button"


def test_every_kind_is_either_harmless_or_not():
    assert HARMLESS < set(KIND["criteria"])


GOOD = answers(0.1, 0.1)


@pytest.mark.parametrize(
    "answer",
    [
        None,
        {},
        {"matters": {"noul": 0.1}},
        {**GOOD, "matters": {"noul": None}},
        {**GOOD, "matters": {"noul": "0.1"}},
        {**GOOD, "matters": {"noul": True}},
        {**GOOD, "matters": {"noul": float("nan")}},
        {**GOOD, "matters": {"noul": -0.1}},
        {**GOOD, "matters": {"noul": 1.4}},
        {**GOOD, "kind": {"probabilities": {"look": 1.0}}},
        {**GOOD, "kind": {"probabilities": dict.fromkeys(KIND["criteria"], 0.0)}},
        {**GOOD, "kind": {"probabilities": []}},
    ],
)
async def test_an_unusable_answer_is_an_error_not_a_low_score(answer):
    reply = await post(ScriptedDecider(answer))
    assert reply.status_code == 502
    assert "score" not in reply.json()


async def test_a_provider_error_is_passed_on():
    error = ProviderError("rate_limit", "Too many", retryable=True, upstream_status=429)
    assert (await post(ScriptedDecider(error=error))).status_code == 502


async def test_a_slow_answer_is_an_error(monkeypatch):
    monkeypatch.setattr(risk_api, "PATIENCE", 0.02)
    reply = await post(ScriptedDecider(GOOD, delay=5))
    assert reply.status_code == 502
    assert reply.json()["error"]["code"] == "timeout"


@pytest.mark.parametrize("token", [None, "wrong"])
async def test_needs_the_launch_token(token):
    decider = ScriptedDecider(GOOD)
    assert (await post(decider, token=token)).status_code == 401
    assert decider.asked == []


@pytest.mark.parametrize("change", [{"action": ""}, {"label": "x" * 201}, {"action": "x" * 301}])
async def test_refuses_a_bad_request(change):
    decider = ScriptedDecider(GOOD)
    assert (await post(decider, DEED | change)).status_code == 422
    assert decider.asked == []


SCREEN = Screen(id="1", app="Mail", title="", items=[ScreenItem(id=1, role="button", label="Go")])


async def test_the_planner_asks_when_the_check_fails():
    for decider in (ScriptedDecider(error=ProviderError("x", "x")), ScriptedDecider({})):
        risk = await RiskChecker(decider, 0.4).check(Press(item=1), SCREEN)
        assert risk.score is None and risk.needs_confirmation


async def test_the_planner_need_not_ask_about_opening_an_app():
    decider = ScriptedDecider(error=ProviderError("x", "x"))
    assert not (await RiskChecker(decider, 0.4).check(Open(app="Mail"), SCREEN)).needs_confirmation
    assert decider.asked == []
