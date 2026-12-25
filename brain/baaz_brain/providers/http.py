"""Shared HTTP plumbing: one pooled client per provider and uniform errors."""

import json
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from typing import Any

import httpx

from ..errors import ProviderError

RETRYABLE = {429, 500, 502, 503, 504}
# Waiting does not refill an empty wallet or a spent budget.
NOT_RETRYABLE_CODES = {"insufficient_quota_error", "seat_budget_exhausted_error"}


class HttpClient:
    def __init__(self, base_url: str, headers: dict[str, str]):
        self._client = httpx.AsyncClient(
            base_url=base_url,
            headers=headers,
            timeout=httpx.Timeout(30, connect=5),
            transport=httpx.AsyncHTTPTransport(
                retries=1,
                # httpx drops idle connections after 5 s by default, and a new
                # one costs a few hundred ms on the next command.
                limits=httpx.Limits(keepalive_expiry=300),
            ),
        )

    async def post(self, path: str, **kwargs: Any) -> dict:
        async with self.stream("POST", path, **kwargs) as response:
            body = await response.aread()
        try:
            return json.loads(body)
        except ValueError:
            raise ProviderError(
                "bad_response", "The AI provider sent an unreadable reply"
            ) from None

    @asynccontextmanager
    async def stream(self, method: str, path: str, **kwargs: Any) -> AsyncIterator[httpx.Response]:
        try:
            async with self._client.stream(method, path, **kwargs) as response:
                if response.is_error:
                    await response.aread()
                    raise error_from_response(response)
                yield response
        except httpx.TimeoutException:
            raise ProviderError(
                "timeout", "The AI provider took too long", retryable=True
            ) from None
        except httpx.TransportError:
            raise ProviderError(
                "unreachable", "Could not reach the AI provider", retryable=True
            ) from None

    async def aclose(self) -> None:
        await self._client.aclose()


def error_from_response(response: httpx.Response) -> ProviderError:
    try:
        error = response.json()["error"]
        code, message = error.get("code") or "provider_error", error.get("message") or ""
        request_id = error.get("request_id")
    except (ValueError, KeyError, TypeError, AttributeError):
        code, message, request_id = "provider_error", "", None
    return ProviderError(
        code,
        message or f"The AI provider returned HTTP {response.status_code}",
        retryable=response.status_code in RETRYABLE and code not in NOT_RETRYABLE_CODES,
        upstream_status=response.status_code,
        request_id=request_id or response.headers.get("x-request-id"),
    )
