from typing import Annotated

from fastapi import APIRouter, Form, HTTPException, UploadFile
from pydantic import BaseModel, Field

from ..agent.locator import Location
from ..agent.planner import Plan
from ..agent.screen import Screen
from .deps import LocatorDep, PlannerDep
from .uploads import read_upload

router = APIRouter(tags=["agent"])


class PlanRequest(BaseModel):
    text: str = Field(min_length=1, max_length=2000)
    screen: Screen


@router.post("/plan")
async def plan(request: PlanRequest, planner: PlannerDep) -> Plan:
    """Choose the next action for a command. Baaz does it, not the brain."""
    return await planner.plan(request.text, request.screen)


@router.post("/locate")
async def locate(
    image: UploadFile,
    target: Annotated[str, Form(min_length=1, max_length=500)],
    locator: LocatorDep,
) -> Location:
    """Find something in a screenshot."""
    if image.content_type not in ("image/png", "image/jpeg"):
        raise HTTPException(415, "Send a PNG or JPEG")
    data = await read_upload(image, 7_000_000)
    return await locator.locate(target, data, image.content_type)
