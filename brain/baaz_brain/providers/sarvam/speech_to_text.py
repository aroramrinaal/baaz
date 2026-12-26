# Sarvam speech recognition: batch /speech-to-text and realtime /speech-to-text-realtime/ws.
# Realtime uses stream_type "fast", linear16 at 16 kHz, and Odia spelled "or-IN" (not "od-IN").
# With turns "auto" Sarvam hears where speech ends; with "manual" start_turn and end_turn say so,
# which is what a held key does, and the final text comes about half a second sooner.
# Sound goes up as raw bytes. Sarvam rejects frames over 16,000 bytes; without "session.end" a disconnect is an error.

import json
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from urllib.parse import urlencode

from websockets.asyncio.client import ClientConnection, connect
from websockets.exceptions import ConnectionClosed, InvalidHandshake, InvalidStatus

from ...errors import ProviderError
from ..base import SpeechEvent, Transcript
from ..http import HttpClient

SAMPLE_RATE = 16_000
MAX_FRAME_BYTES = 16_000


class SarvamSpeechToText:
    def __init__(self, http: HttpClient, *, base_url: str, api_key: str, model: str):
        self._http = http
        self._ws_url = base_url.replace("http", "ws", 1) + "/speech-to-text-realtime/ws"
        self._headers = {"api-subscription-key": api_key}
        self._model = model

    async def transcribe(
        self, audio: bytes, *, filename: str, content_type: str, language: str, mode: str
    ) -> Transcript:
        reply = await self._http.post(
            "/speech-to-text",
            files={"file": (filename, audio, content_type)},
            data={
                "model": self._model,
                "mode": mode,
                "language_code": "unknown" if language == "auto" else language,
            },
        )
        return Transcript(text=reply.get("transcript") or "", language=reply.get("language_code"))

    @asynccontextmanager
    async def listen(
        self, *, language: str, mode: str, turns: str, silence_ms: int, keyterms: list[str]
    ) -> AsyncIterator["SarvamSpeechSession"]:
        params = {
            "model": self._model,
            "language_code": "or-IN" if language == "od-IN" else language,
            "mode": mode,
            "stream_type": "fast",
            "endpointing": "manual" if turns == "manual" else "vad",
            "encoding": "linear16",
            "sample_rate": SAMPLE_RATE,
        }
        if turns != "manual":
            params["silence_duration_ms"] = silence_ms
        if keyterms:
            params["keyterms"] = json.dumps(keyterms, ensure_ascii=False)
        try:
            socket = await connect(
                f"{self._ws_url}?{urlencode(params)}",
                additional_headers=self._headers,
                open_timeout=5,
                close_timeout=1,
            )
        except InvalidStatus as error:
            status = error.response.status_code
            raise ProviderError(
                "speech_refused",
                f"Speech recognition refused the connection (HTTP {status})",
                retryable=status in (429, 500, 502, 503),
                upstream_status=status,
            ) from None
        except (OSError, TimeoutError, InvalidHandshake):
            raise ProviderError(
                "unreachable", "Could not reach speech recognition", retryable=True
            ) from None
        try:
            yield SarvamSpeechSession(socket)
        finally:
            await socket.close()


class SarvamSpeechSession:
    def __init__(self, socket: ClientConnection):
        self._socket = socket

    async def send_audio(self, pcm: bytes) -> None:
        for start in range(0, len(pcm), MAX_FRAME_BYTES):
            await self._send(pcm[start : start + MAX_FRAME_BYTES])

    async def start_turn(self) -> None:
        await self._tell("speech_start")

    async def end_turn(self) -> None:
        await self._tell("speech_end")

    async def finish(self) -> None:
        await self._tell("end")

    async def events(self) -> AsyncIterator[SpeechEvent]:
        try:
            async for raw in self._socket:
                if event := _parse(json.loads(raw)):
                    yield event
                    if event.type == "end" or event.fatal:
                        return
        except ConnectionClosed:
            pass
        yield SpeechEvent(
            type="error", code="disconnected", message="Speech recognition disconnected", fatal=True
        )

    async def _tell(self, event: str) -> None:
        await self._send(json.dumps({"event": event}))

    async def _send(self, message: str | bytes) -> None:
        try:
            await self._socket.send(message)
        except ConnectionClosed:
            pass


def _parse(message: dict) -> SpeechEvent | None:
    utterance = message.get("utterance_idx")
    match message.get("event"):
        case "session.begin":
            return SpeechEvent(type="ready")
        case "vad.speech_start":
            return SpeechEvent(type="speech_start", utterance=utterance)
        case "vad.speech_end":
            return SpeechEvent(type="speech_end", utterance=utterance)
        case "transcript.partial":
            return SpeechEvent(
                type="partial",
                utterance=utterance,
                text=message["text"],
                language=message.get("language"),
            )
        case "transcript.final":
            return SpeechEvent(
                type="final",
                utterance=utterance,
                text=message["text"],
                language=message.get("language"),
            )
        case "error":
            return SpeechEvent(
                type="error",
                code=message.get("code"),
                message=message.get("message"),
                upstream_status=message.get("status_code"),
                fatal=bool(message.get("is_fatal")),
            )
        case "session.end":
            return SpeechEvent(type="end")
    return None
