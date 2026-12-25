# Chat endpoint: talk to the model directly and stream the reply as plain text.
# The first piece is awaited before the status so a refusal is a real error.

from typing import Literal

from fastapi import APIRouter
from pydantic import BaseModel, Field

from .deps import ProvidersDep
from .streaming import stream_response

router = APIRouter(tags=["chat"])


class ChatMessage(BaseModel):
    role: Literal["system", "user", "assistant"]
    content: str


class ChatRequest(BaseModel):
    messages: list[ChatMessage] = Field(min_length=1)
    max_tokens: int = Field(default=512, ge=1, le=8192)
    temperature: float = Field(default=0.3, ge=0, le=2)


@router.post("/chat")
async def chat(request: ChatRequest, providers: ProvidersDep):
    pieces = providers.chat.stream(
        [message.model_dump() for message in request.messages],
        max_tokens=request.max_tokens,
        temperature=request.temperature,
    )
    return await stream_response(
        (piece.encode() async for piece in pieces), "text/plain; charset=utf-8"
    )
