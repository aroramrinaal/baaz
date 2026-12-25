# Asks the decision model whether an action needs the user's confirmation.
# None means the check itself failed: an unchecked action must not pass as a safe one.
# Opening an app is always safe, though the model often says otherwise.

from pydantic import BaseModel

from ..errors import ProviderError
from ..providers.base import Decider
from .actions import Action, Nothing, Open, describe
from .screen import Screen

QUESTION = {
    "type": "noul",
    "instructions": "Should the computer ask the user to confirm before doing this action?",
    "criteria": {
        "true": "It sends, posts, pays, buys, deletes, shares, installs, signs out, or is "
        "otherwise hard to undo",
        "false": "It only navigates, opens, searches, scrolls, or types text without submitting it",
    },
}


class Risk(BaseModel):
    score: float | None
    needs_confirmation: bool


class RiskChecker:
    def __init__(self, decider: Decider, threshold: float):
        self._decider = decider
        self._threshold = threshold

    async def check(self, action: Action, screen: Screen) -> Risk:
        if isinstance(action, Nothing | Open):
            return Risk(score=0, needs_confirmation=False)
        state = {"app": screen.app, "window": screen.title, "action": describe(action, screen)}
        try:
            answers = await self._decider.decide(state, {"confirm": QUESTION})
            score = float(answers["confirm"]["noul"])
        except (ProviderError, KeyError, TypeError, ValueError):
            return Risk(score=None, needs_confirmation=True)
        return Risk(score=score, needs_confirmation=score >= self._threshold)
