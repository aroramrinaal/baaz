# The pick endpoint: which of a few controls on the screen does a request mean?
# The app has read the controls and presses the answer itself. Slow answers are errors,
# since the app has another way and somebody is waiting.

import asyncio

from fastapi import APIRouter

from ..agent.picker import Pick, PickRequest
from ..errors import ProviderError
from .deps import PickerDep

router = APIRouter(tags=["pick"])

PATIENCE = 3.0


@router.post("/pick")
async def pick(request: PickRequest, picker: PickerDep) -> Pick:
    try:
        async with asyncio.timeout(PATIENCE):
            return await picker.pick(request)
    except TimeoutError:
        raise ProviderError("timeout", "The decision model took too long", retryable=True) from None
