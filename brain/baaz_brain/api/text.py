# Text endpoints: translate, transliterate and detect the language of a short string.
# Each forwards to the Sarvam text tools with the caller's language codes and mode.

from typing import Literal

from fastapi import APIRouter
from pydantic import BaseModel, Field

from .deps import Language, LanguageOrAuto, ProvidersDep

router = APIRouter(prefix="/text", tags=["text"])


class DetectRequest(BaseModel):
    text: str = Field(min_length=1, max_length=1000)


class TransliterateRequest(DetectRequest):
    source: LanguageOrAuto = "auto"
    target: Language


class TranslateRequest(TransliterateRequest):
    mode: Literal["formal", "modern-colloquial", "classic-colloquial", "code-mixed"] = (
        "modern-colloquial"
    )


@router.post("/translate")
async def translate(request: TranslateRequest, providers: ProvidersDep) -> dict:
    return await providers.text.translate(**request.model_dump())


@router.post("/transliterate")
async def transliterate(request: TransliterateRequest, providers: ProvidersDep) -> dict:
    return await providers.text.transliterate(**request.model_dump())


@router.post("/detect-language")
async def detect_language(request: DetectRequest, providers: ProvidersDep) -> dict:
    return await providers.text.detect_language(request.text)
