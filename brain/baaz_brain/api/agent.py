# Plan and locate endpoints: choose a command's next action and find a spot in a screenshot.
# Baaz carries out the action, not the brain. Screenshots must be PNG or JPEG.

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
    return await planner.plan(request.text, request.screen)


@router.post("/locate")
async def locate(
    image: UploadFile,
    target: Annotated[str, Form(min_length=1, max_length=500)],
    locator: LocatorDep,
) -> Location:
    if image.content_type not in ("image/png", "image/jpeg"):
        raise HTTPException(415, "Send a PNG or JPEG")
    data = await read_upload(image, 7_000_000)
    return await locator.locate(target, data, image.content_type)
