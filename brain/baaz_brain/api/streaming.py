# Streams a response, waiting for the first piece before sending the status.
# A provider refusal then becomes a real error response, not a 200 that breaks halfway.

from collections.abc import AsyncGenerator, AsyncIterator

from fastapi.responses import StreamingResponse


async def stream_response(source: AsyncGenerator[bytes], media_type: str) -> StreamingResponse:
    first = await anext(source, b"")

    async def body() -> AsyncIterator[bytes]:
        try:
            yield first
            async for piece in source:
                yield piece
        finally:
            await source.aclose()

    return StreamingResponse(body(), media_type=media_type)
