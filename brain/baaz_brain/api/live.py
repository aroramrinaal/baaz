# The app's live connection: screenshots in, actions out.
# App -> brain: frame (4-byte LE length, JSON {n,t,acted,pointer,changed,moving,controls,reading,loading,copied}, JPEG) or controls,
# say, did, error, told (what came of a step, in words), hold, resume, pause, carry_on, stop. A list of controls comes before the first frame that names it. Between hold and resume the app checks an action, or asks the user about it.
# Between pause and carry_on the user has the Mac: a turn under way is dropped, and the next one starts from a new screenshot.
# Brain -> app: hello {protocol, units}, action {n, frame, list, final, text}, checking, checked, turn, paused, stopped, error.

import asyncio
import json
import struct
from typing import Annotated, Literal

from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from pydantic import BaseModel, Field, TypeAdapter, ValidationError

from ..agent.checker import Checker
from ..agent.controls import ControlList
from ..agent.live import Frame, LiveSession
from ..agent.live_prompt import UNITS
from .deps import ProvidersDep

router = APIRouter(tags=["live"])

PROTOCOL_VERSION = 1
MAX_HEADER = 1024
MAX_JPEG = 4_000_000


class FrameHeader(BaseModel):
    n: int = Field(ge=0)
    t: float
    acted: int = Field(ge=0)
    pointer: tuple[int, int] | None = None
    changed: bool | None = None  # since the last action; None when the app does not say
    moving: bool = False
    controls: int | None = Field(default=None, ge=0)
    copied: bool | None = None
    reading: bool = False
    loading: bool = False


class Controls(ControlList):
    type: Literal["controls"]


class Say(BaseModel):
    type: Literal["say"]
    text: str = Field(min_length=1, max_length=2000)
    tongue: str = Field(default="", max_length=60)


class Did(BaseModel):
    type: Literal["did"]
    act: int = Field(ge=0)
    done: float
    field: bool = False  # it was a click into a text field
    hit: str = Field(default="", max_length=400)  # what a click without a number landed on


class ActError(BaseModel):
    type: Literal["error"]
    act: int = Field(ge=0)
    error: str = Field(max_length=20_000)


class Told(BaseModel):
    type: Literal["told"]
    act: int = Field(ge=1)
    text: str = Field(max_length=12_000)  # a page that was read may be long


class Hold(BaseModel):
    type: Literal["hold"]
    act: int = Field(ge=1)


class Resume(BaseModel):
    type: Literal["resume"]
    act: int = Field(ge=1)
    let_go: bool = False


class Pause(BaseModel):
    type: Literal["pause"]


class CarryOn(BaseModel):
    type: Literal["carry_on"]
    used: bool = False


class Stop(BaseModel):
    type: Literal["stop"]


Incoming = TypeAdapter(
    Annotated[
        Controls | Say | Did | ActError | Told | Hold | Resume | Pause | CarryOn | Stop,
        Field(discriminator="type"),
    ]
)


def read_frame(data: bytes) -> Frame:
    if len(data) < 4:
        raise ValueError("too short")
    (size,) = struct.unpack_from("<I", data)
    if size > MAX_HEADER or len(data) < 4 + size + 3:
        raise ValueError("bad header length")
    try:
        header = FrameHeader.model_validate_json(data[4 : 4 + size])
    except ValidationError:
        raise ValueError("bad header") from None
    jpeg = data[4 + size :]
    if len(jpeg) > MAX_JPEG or jpeg[:3] != b"\xff\xd8\xff":
        raise ValueError("not a JPEG of a usable size")
    return Frame(jpeg=jpeg, **header.model_dump())


@router.websocket("/live")
async def live(socket: WebSocket, providers: ProvidersDep):
    await socket.accept()
    lock = asyncio.Lock()

    async def send(message: dict) -> None:
        async with lock:
            await socket.send_text(json.dumps(message, ensure_ascii=False))

    async def complain(text: str) -> None:
        await send({"type": "error", "code": "bad_message", "message": text, "retryable": False})

    session = LiveSession(providers.live_chat, send, checker=Checker(providers.check_chat, providers.check_quick))
    await send({"type": "hello", "protocol": PROTOCOL_VERSION, "units": list(UNITS)})
    loop = asyncio.create_task(session.run())
    try:
        while True:
            message = await socket.receive()
            if message["type"] == "websocket.disconnect":
                break
            if (data := message.get("bytes")) is not None:
                try:
                    session.frame(read_frame(data))
                except ValueError as error:
                    await complain(f"screenshot: {error}")
                continue
            try:
                incoming = Incoming.validate_json(message.get("text") or "")
            except ValidationError as error:
                await complain(
                    "; ".join(
                        f"{'.'.join(map(str, e['loc'])) or 'message'}: {e['msg']}"
                        for e in error.errors()[:3]
                    )
                )
                continue
            match incoming:
                case Controls():
                    session.lists.add(incoming)
                case Say(text=text, tongue=tongue):
                    session.say(text, tongue)
                case Did(act=act, done=done, field=field, hit=hit):
                    session.did(act, done, field=field, hit=hit)
                case ActError(act=act, error=error):
                    session.error(act, error)
                case Told(act=act, text=text):
                    session.tell(act, text)
                case Hold(act=act):
                    session.wait(act)
                case Resume(act=act, let_go=let_go):
                    session.go_on(act, let_go=let_go)
                case Pause():
                    session.pause()
                    await send({"type": "paused", "n": session.n})
                case CarryOn(used=used):
                    session.carry_on(used=used)
                case Stop():
                    session.stop()
                    await send({"type": "stopped", "n": session.n})
    except (WebSocketDisconnect, RuntimeError):
        pass
    finally:
        session.close()
        loop.cancel()
        await asyncio.gather(loop, return_exceptions=True)
