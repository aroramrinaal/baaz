# Chat for any service that speaks the OpenAI chat completions format.
# Streams SSE chunks, tolerates mid-stream errors and reports unreadable replies as bad_response.

import json
from collections.abc import AsyncIterator

from ..errors import ProviderError
from .base import Message
from .http import HttpClient


class OpenAICompatibleChat:
    def __init__(self, http: HttpClient, *, path: str, model: str, extra: dict | None = None):
        self._http = http
        self._path = path
        self._model = model
        self._extra = extra or {}

    async def stream(
        self, messages: list[Message], *, max_tokens: int = 512, temperature: float = 0
    ) -> AsyncIterator[str]:
        body = {
            "model": self._model,
            "messages": messages,
            "max_tokens": max_tokens,
            "temperature": temperature,
            "stream": True,
            **self._extra,
        }
        async with self._http.stream("POST", self._path, json=body) as response:
            async for line in response.aiter_lines():
                if not line.startswith("data:"):
                    continue
                data = line[5:].strip()
                if data == "[DONE]":
                    return
                try:
                    chunk = json.loads(data)
                except ValueError:
                    raise ProviderError(
                        "bad_response", "The AI provider sent an unreadable reply"
                    ) from None
                if error := chunk.get("error"):
                    detail = error if isinstance(error, dict) else {}
                    raise ProviderError(
                        detail.get("code") or "provider_error",
                        detail.get("message") or "The AI provider failed mid-reply",
                        retryable=True,
                    )
                for choice in chunk.get("choices") or []:
                    if text := (choice.get("delta") or {}).get("content"):
                        yield text

    async def warm_up(self) -> None:
        async for _ in self.stream([{"role": "user", "content": "hi"}], max_tokens=1):
            pass
