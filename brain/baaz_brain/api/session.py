"""The app's long-lived connection: commands in, actions out.

App -> brain:  command {id, text, screen}, cancel {id}
Brain -> app:  hello, status {id, state}, action {id, ...plan}, error {id, ...}

One command runs at a time. A new one replaces the current one, and nothing
is sent for a command after it is replaced or cancelled.
"""

import asyncio
import logging
from typing import Annotated, Literal

from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from pydantic import BaseModel, Field, TypeAdapter, ValidationError

from ..agent.planner import Planner
from ..agent.screen import Screen
from ..errors import BrainError
from .deps import PlannerDep

router = APIRouter(tags=["session"])
log = logging.getLogger(__name__)

PROTOCOL_VERSION = 1


class Command(BaseModel):
    type: Literal["command"]
    id: str = Field(min_length=1, max_length=100)
    text: str = Field(min_length=1, max_length=2000)
    screen: Screen


class Cancel(BaseModel):
    type: Literal["cancel"]
    id: str


Incoming = TypeAdapter(Annotated[Command | Cancel, Field(discriminator="type")])


@router.websocket("/session")
async def session(socket: WebSocket, planner: PlannerDep):
    await socket.accept()
    await socket.send_json({"type": "hello", "protocol": PROTOCOL_VERSION})
    runner = CommandRunner(socket, planner)
    try:
        while True:
            raw = await socket.receive_text()
            try:
                message = Incoming.validate_json(raw)
            except ValidationError as error:
                await socket.send_json(
                    {
                        "type": "error",
                        "id": None,
                        "code": "bad_message",
                        # Only where it is wrong: the values can hold screen contents.
                        "message": "; ".join(
                            f"{'.'.join(map(str, e['loc'])) or 'message'}: {e['msg']}"
                            for e in error.errors()[:3]
                        ),
                        "retryable": False,
                    }
                )
                continue
            if isinstance(message, Command):
                await runner.start(message)
            else:
                await runner.cancel(message.id)
    except WebSocketDisconnect:
        pass
    finally:
        await runner.stop()


class CommandRunner:
    def __init__(self, socket: WebSocket, planner: Planner):
        self._socket = socket
        self._planner = planner
        self._task: asyncio.Task | None = None
        self._id: str | None = None

    async def start(self, command: Command) -> None:
        if await self.stop():
            await self._status(self._id, "cancelled")
        self._id = command.id
        self._task = asyncio.create_task(self._run(command))

    async def cancel(self, command_id: str) -> None:
        if command_id == self._id and await self.stop():
            await self._status(command_id, "cancelled")

    async def stop(self) -> bool:
        """Stop the current command. True if it was still running."""
        if self._task is None or self._task.done():
            return False
        self._task.cancel()
        await asyncio.gather(self._task, return_exceptions=True)
        return self._task.cancelled()

    async def _run(self, command: Command) -> None:
        await self._status(command.id, "thinking")
        try:
            plan = await self._planner.plan(command.text, command.screen)
            reply = {"type": "action", "id": command.id, **plan.model_dump()}
        except BrainError as error:
            reply = {"type": "error", "id": command.id, **error.to_dict()}
        except Exception as error:
            # The message could quote the screen, so log only the type.
            log.error("command failed: %s", type(error).__name__)
            reply = {
                "type": "error",
                "id": command.id,
                "code": "internal",
                "message": "Something went wrong in the brain",
                "retryable": False,
            }
        await self._socket.send_json(reply)

    async def _status(self, command_id: str | None, state: str) -> None:
        await self._socket.send_json({"type": "status", "id": command_id, "state": state})
