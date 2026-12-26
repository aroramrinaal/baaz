# Protocols and dataclasses for what each kind of provider offers; nothing here knows a vendor.
# SpeechEvent is the event the live socket emits; text is the transcript, fatal ends the stream.

from collections.abc import AsyncGenerator, AsyncIterator
from contextlib import AbstractAsyncContextManager
from dataclasses import dataclass
from typing import Any, Literal, Protocol

Message = dict[str, Any]


@dataclass(frozen=True)
class Transcript:
    text: str
    language: str | None


@dataclass(frozen=True)
class SpeechEvent:
    type: Literal["ready", "speech_start", "speech_end", "partial", "final", "error", "end"]
    utterance: int | None = None
    text: str | None = None
    language: str | None = None
    code: str | None = None
    message: str | None = None
    fatal: bool = False


class SpeechSession(Protocol):
    async def send_audio(self, pcm: bytes) -> None: ...

    async def start_turn(self) -> None: ...

    async def end_turn(self) -> None: ...

    async def finish(self) -> None: ...

    def events(self) -> AsyncIterator[SpeechEvent]: ...


class ChatProvider(Protocol):
    def stream(
        self, messages: list[Message], *, max_tokens: int = 512, temperature: float = 0
    ) -> AsyncIterator[str]: ...

    async def warm_up(self) -> None: ...


class SpeechToText(Protocol):
    async def transcribe(
        self, audio: bytes, *, filename: str, content_type: str, language: str, mode: str
    ) -> Transcript: ...

    def listen(
        self, *, language: str, mode: str, turns: str, silence_ms: int, keyterms: list[str]
    ) -> AbstractAsyncContextManager[SpeechSession]: ...


class TextToSpeech(Protocol):
    def speak(
        self,
        text: str,
        *,
        language: str,
        speaker: str | None,
        pace: float,
        codec: str,
        sample_rate: int,
    ) -> AsyncGenerator[bytes]: ...


class Decider(Protocol):
    async def decide(self, state: Any, questions: dict[str, dict]) -> dict[str, dict]: ...


class TextTools(Protocol):
    async def translate(self, text: str, *, source: str, target: str, mode: str) -> dict: ...

    async def transliterate(self, text: str, *, source: str, target: str) -> dict: ...

    async def detect_language(self, text: str) -> dict: ...
