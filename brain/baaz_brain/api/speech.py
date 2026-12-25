"""Voice in both directions."""

import asyncio
import json
from typing import Annotated, Literal

from fastapi import APIRouter, Form, Query, UploadFile, WebSocket, WebSocketDisconnect
from pydantic import BaseModel, Field

from ..errors import ProviderError
from ..providers.base import SpeechSession, Transcript
from .deps import Language, LanguageOrAuto, ProvidersDep, SpeechMode
from .streaming import stream_response
from .uploads import read_upload

router = APIRouter(tags=["speech"])

Codec = Literal["linear16", "mp3", "wav"]
MEDIA_TYPES: dict[Codec, str] = {"linear16": "audio/pcm", "mp3": "audio/mpeg", "wav": "audio/wav"}


class SpeakRequest(BaseModel):
    text: str = Field(min_length=1, max_length=3500)
    language: Language = "hi-IN"
    speaker: str | None = None
    pace: float = Field(default=1, ge=0.5, le=2)
    codec: Codec = "linear16"
    sample_rate: Literal[8000, 16000, 22050, 24000] = 24000


@router.post("/speak")
async def speak(request: SpeakRequest, providers: ProvidersDep):
    """Say something. Audio streams back; linear16 is raw mono PCM with no header."""
    audio = providers.text_to_speech.speak(**request.model_dump())
    return await stream_response(audio, MEDIA_TYPES[request.codec])


@router.post("/transcribe")
async def transcribe(
    audio: UploadFile,
    providers: ProvidersDep,
    language: Annotated[LanguageOrAuto, Form()] = "auto",
    mode: Annotated[SpeechMode, Form()] = "codemix",
) -> Transcript:
    """Turn one recording of up to 30 seconds into text."""
    return await providers.speech_to_text.transcribe(
        await read_upload(audio, 10_000_000),
        filename=audio.filename or "audio.wav",
        content_type=audio.content_type or "application/octet-stream",
        language=language,
        mode=mode,
    )


@router.websocket("/listen")
async def listen(
    socket: WebSocket,
    providers: ProvidersDep,
    language: LanguageOrAuto = "auto",
    # codemix writes English words in English, so they match labels on screen.
    mode: SpeechMode = "codemix",
    silence_ms: Annotated[int, Query(ge=100, le=5000)] = 500,
    keyterm: Annotated[list[str], Query(max_length=50)] = [],  # noqa: B006
):
    """Live speech to text.

    Send binary frames of 16 kHz mono 16-bit PCM, then {"type": "end"}.
    Get JSON events: ready, speech_start, partial, speech_end, final, error, end.
    """
    await socket.accept()
    try:
        async with providers.speech_to_text.listen(
            language=language, mode=mode, silence_ms=silence_ms, keyterms=keyterm
        ) as session:
            await _relay(socket, session)
    except ProviderError as error:
        await socket.send_json({"type": "error", "fatal": True, **error.to_dict()})
    except WebSocketDisconnect:
        return
    await socket.close()


async def _relay(socket: WebSocket, session: SpeechSession) -> None:
    async def microphone() -> None:
        while True:
            message = await socket.receive()
            if message["type"] == "websocket.disconnect":
                raise WebSocketDisconnect(message.get("code", 1000))
            if pcm := message.get("bytes"):
                await session.send_audio(pcm)
            elif _is_end(message.get("text")):
                await session.finish()

    async def transcripts() -> None:
        async for event in session.events():
            fields = {k: v for k, v in vars(event).items() if v is not None}
            if event.type != "error":
                del fields["fatal"]
            await socket.send_json(fields)

    tasks = [asyncio.create_task(microphone()), asyncio.create_task(transcripts())]
    try:
        # The microphone side only stops when the app hangs up.
        done, _ = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
        for task in done:
            task.result()
    finally:
        for task in tasks:
            task.cancel()
        await asyncio.gather(*tasks, return_exceptions=True)


def _is_end(text: str | None) -> bool:
    try:
        message = json.loads(text or "")
    except ValueError:
        return False
    return isinstance(message, dict) and message.get("type") == "end"
