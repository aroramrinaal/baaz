from ...config import Settings
from ..http import HttpClient
from ..openai_compatible import OpenAICompatibleChat
from .decisions import SarvamDecider
from .speech_to_text import SarvamSpeechToText
from .text import SarvamTextTools
from .text_to_speech import SarvamTextToSpeech

__all__ = [
    "SarvamDecider",
    "SarvamSpeechToText",
    "SarvamTextToSpeech",
    "SarvamTextTools",
    "sarvam_chat",
    "sarvam_http",
]


def sarvam_http(settings: Settings) -> HttpClient:
    return HttpClient(settings.sarvam_base_url, {"api-subscription-key": settings.sarvam_api_key})


def sarvam_chat(http: HttpClient, model: str) -> OpenAICompatibleChat:
    # Qwen thinks by default, which uses up max_tokens and often leaves the
    # visible reply blank. The conversations model has no such setting.
    extra = {} if model == "sarvam-105b-conversations" else {"reasoning_effort": "none"}
    return OpenAICompatibleChat(http, path="/v2/chat/completions", model=model, extra=extra)
