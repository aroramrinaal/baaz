# Speech: speak (linear16 is raw mono PCM), transcribe one recording, and live speech.
# The live socket takes 16 kHz mono 16-bit PCM frames and {"type": "end"}; JSON events come back.
# With turns=manual (push-to-talk) a turn starts with its first sound and ends with {"type": "release"},
# and every release is answered by one "final", with no text when nothing was said.
# codemix is the default because it writes English words in English, matching labels on screen.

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
    audio = providers.text_to_speech.speak(**request.model_dump())
    return await stream_response(audio, MEDIA_TYPES[request.codec])


@router.post("/transcribe")
async def transcribe(
    audio: UploadFile,
    providers: ProvidersDep,
    language: Annotated[LanguageOrAuto, Form()] = "auto",
    mode: Annotated[SpeechMode, Form()] = "codemix",
) -> Transcript:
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
    mode: SpeechMode = "codemix",
    turns: Literal["auto", "manual"] = "auto",
    silence_ms: Annotated[int, Query(ge=100, le=5000)] = 500,
    keyterm: Annotated[list[str], Query(max_length=50)] = [],  # noqa: B006
):
    await socket.accept()
    try:
        try:
            async with providers.speech_to_text.listen(
                language=language, mode=mode, turns=turns, silence_ms=silence_ms, keyterms=keyterm
            ) as session:
                await _relay(socket, session, push_to_talk=turns == "manual")
        except ProviderError as error:
            await socket.send_json({"type": "error", "fatal": True, **error.to_dict()})
        await socket.close()
    except WebSocketDisconnect:
        return  # the app has what it wanted and is gone


async def _relay(socket: WebSocket, session: SpeechSession, *, push_to_talk: bool) -> None:
    async def microphone() -> None:
        talking = False
        while True:
            message = await socket.receive()
            if message["type"] == "websocket.disconnect":
                raise WebSocketDisconnect(message.get("code", 1000))
            if pcm := message.get("bytes"):
                if push_to_talk and not talking:
                    talking = True
                    await session.start_turn()
                await session.send_audio(pcm)
                continue
            match _kind(message.get("text")):
                case "release" if talking:
                    talking = False
                    await session.end_turn()
                case "release" if push_to_talk:
                    await socket.send_json({"type": "final", "text": ""})
                case "end":
                    await session.finish()

    async def transcripts() -> None:
        async for event in session.events():
            fields = {k: v for k, v in vars(event).items() if v is not None}
            if event.type != "error":
                del fields["fatal"]
            await socket.send_json(fields)

    tasks = [asyncio.create_task(microphone()), asyncio.create_task(transcripts())]
    try:
        done, _ = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
        for task in done:
            task.result()
    finally:
        for task in tasks:
            task.cancel()
        await asyncio.gather(*tasks, return_exceptions=True)


def _kind(text: str | None) -> str | None:
    try:
        message = json.loads(text or "")
    except ValueError:
        return None
    return message.get("type") if isinstance(message, dict) else None
