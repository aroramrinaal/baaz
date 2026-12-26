# Sarvam providers: the HTTP client, chat, speech, text tools and decider.
# Chat uses /v2/chat/completions; Qwen thinks by default, so reasoning_effort is "none" unless a job
# needs it, and is not sent to the conversations model, which has no such setting.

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


def sarvam_chat(http: HttpClient, model: str, *, effort: str = "none") -> OpenAICompatibleChat:
    extra = {} if model == "sarvam-105b-conversations" else {"reasoning_effort": effort}
    return OpenAICompatibleChat(http, path="/v2/chat/completions", model=model, extra=extra)
