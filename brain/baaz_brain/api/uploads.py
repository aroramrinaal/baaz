# Reads an uploaded file, refusing an empty file or one over the byte limit.

from fastapi import HTTPException, UploadFile


async def read_upload(file: UploadFile, max_bytes: int) -> bytes:
    data = await file.read(max_bytes + 1)
    if not data:
        raise HTTPException(400, "The file is empty")
    if len(data) > max_bytes:
        raise HTTPException(413, f"The file is over {max_bytes // 1_000_000} MB")
    return data
