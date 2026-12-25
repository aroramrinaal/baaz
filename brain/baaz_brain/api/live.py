"""The app's connection for a live session: screenshots in, actions out.

App -> brain
  binary   one screenshot: 4 bytes (length of the header, little endian), the
           header as JSON {n, t, acted, pointer}, then the JPEG
  text     say {text}, did {act, done}, error {act, error}, stop

Brain -> app
  hello {protocol, units}, action {n, frame, final, text}, turn {...timing},
  stopped {n}, error {code, message, retryable}

An action's text is sent whole each time it grows. The app carries out each
piece as soon as it is complete, and says when with "did".
"""

import asyncio
import json
import struct
from typing import Annotated, Literal

from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from pydantic import BaseModel, Field, TypeAdapter, ValidationError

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


class Say(BaseModel):
    type: Literal["say"]
    text: str = Field(min_length=1, max_length=2000)


class Did(BaseModel):
    type: Literal["did"]
    act: int = Field(ge=0)
    done: float


class ActError(BaseModel):
    type: Literal["error"]
    act: int = Field(ge=0)
    error: str = Field(max_length=500)


class Stop(BaseModel):
    type: Literal["stop"]


Incoming = TypeAdapter(Annotated[Say | Did | ActError | Stop, Field(discriminator="type")])


def read_frame(data: bytes) -> Frame:
    """Raises ValueError for anything that is not a screenshot message."""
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
    return Frame(n=header.n, t=header.t, acted=header.acted, jpeg=jpeg, pointer=header.pointer)


@router.websocket("/live")
async def live(socket: WebSocket, providers: ProvidersDep):
    await socket.accept()
    lock = asyncio.Lock()

    async def send(message: dict) -> None:
        async with lock:
            await socket.send_text(json.dumps(message, ensure_ascii=False))

    async def complain(text: str) -> None:
        await send({"type": "error", "code": "bad_message", "message": text, "retryable": False})

    session = LiveSession(providers.live_chat, send)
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
                # Only where it is wrong: the values can hold what the user said.
                await complain(
                    "; ".join(
                        f"{'.'.join(map(str, e['loc'])) or 'message'}: {e['msg']}"
                        for e in error.errors()[:3]
                    )
                )
                continue
            match incoming:
                case Say(text=text):
                    session.say(text)
                case Did(act=act, done=done):
                    session.did(act, done)
                case ActError(act=act, error=error):
                    session.error(act, error)
                case Stop():
                    session.stop()
                    await send({"type": "stopped", "n": session.n})
    except (WebSocketDisconnect, RuntimeError):
        pass
    finally:
        session.close()
        loop.cancel()
        await asyncio.gather(loop, return_exceptions=True)
