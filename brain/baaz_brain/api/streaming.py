from collections.abc import AsyncGenerator, AsyncIterator

from fastapi.responses import StreamingResponse


async def stream_response(source: AsyncGenerator[bytes], media_type: str) -> StreamingResponse:
    """Stream bytes, but wait for the first piece before sending a status.

    That way a provider that refuses the request gives a real error response
    and not a 200 that breaks halfway.
    """
    first = await anext(source, b"")

    async def body() -> AsyncIterator[bytes]:
        try:
            yield first
            async for piece in source:
                yield piece
        finally:
            await source.aclose()

    return StreamingResponse(body(), media_type=media_type)
