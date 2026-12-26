# The risk endpoint: should the user be asked before the live loop does this?
# Any trouble is an error, never a low score, and the app then asks the user. Slow answers are errors
# too, since the action is waiting.

import asyncio

from fastapi import APIRouter

from ..agent.deed import Deed
from ..agent.risk import Risk
from ..errors import ProviderError
from .deps import RiskDep

router = APIRouter(tags=["risk"])

PATIENCE = 1.2


@router.post("/risk")
async def risk(deed: Deed, checker: RiskDep) -> Risk:
    try:
        async with asyncio.timeout(PATIENCE):
            return await checker.judge(deed.state())
    except TimeoutError:
        raise ProviderError("timeout", "The decision model took too long", retryable=True) from None
