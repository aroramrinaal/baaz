# Picks a provider for each job. Swap one here without touching the rest.
# All providers share one Sarvam HTTP client, closed together on shutdown.

from dataclasses import dataclass

from ..config import Settings
from .base import ChatProvider, Decider, SpeechToText, TextTools, TextToSpeech
from .http import HttpClient
from .sarvam import (
    SarvamDecider,
    SarvamSpeechToText,
    SarvamTextTools,
    SarvamTextToSpeech,
    sarvam_chat,
    sarvam_http,
)


@dataclass(frozen=True)
class Providers:
    chat: ChatProvider
    live_chat: ChatProvider
    check_chat: ChatProvider
    speech_to_text: SpeechToText
    text_to_speech: TextToSpeech
    decider: Decider
    text: TextTools
    clients: tuple[HttpClient, ...]

    async def aclose(self) -> None:
        for client in self.clients:
            await client.aclose()


def build_providers(settings: Settings) -> Providers:
    http = sarvam_http(settings)
    return Providers(
        chat=sarvam_chat(http, settings.chat_model),
        live_chat=sarvam_chat(http, settings.live_model),
        check_chat=sarvam_chat(http, settings.check_model, effort="low"),
        speech_to_text=SarvamSpeechToText(
            http,
            base_url=settings.sarvam_base_url,
            api_key=settings.sarvam_api_key,
            model=settings.stt_model,
        ),
        text_to_speech=SarvamTextToSpeech(
            http, model=settings.tts_model, speaker=settings.tts_speaker
        ),
        decider=SarvamDecider(http, settings.decision_model),
        text=SarvamTextTools(http),
        clients=(http,),
    )
