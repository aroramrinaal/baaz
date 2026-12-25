# Command + screen -> one checked action.
# It sends the prompt to the chat model, parses the reply, then checks risk; timing is measured.

from time import perf_counter

from pydantic import BaseModel

from ..providers.base import ChatProvider
from .actions import Action, describe, parse_reply
from .prompt import plan_messages
from .risk import Risk, RiskChecker
from .screen import Screen


class Timing(BaseModel):
    model_ms: int
    risk_ms: int


class Plan(BaseModel):
    screen_id: str
    action: Action
    description: str
    risk: Risk
    timing: Timing


class Planner:
    def __init__(self, chat: ChatProvider, risk: RiskChecker):
        self._chat = chat
        self._risk = risk

    async def plan(self, text: str, screen: Screen) -> Plan:
        started = perf_counter()
        reply = "".join([piece async for piece in self._chat.stream(plan_messages(text, screen))])
        action = parse_reply(reply, screen)
        planned = perf_counter()
        risk = await self._risk.check(action, screen)
        return Plan(
            screen_id=screen.id,
            action=action,
            description=describe(action, screen),
            risk=risk,
            timing=Timing(
                model_ms=round((planned - started) * 1000),
                risk_ms=round((perf_counter() - planned) * 1000),
            ),
        )
