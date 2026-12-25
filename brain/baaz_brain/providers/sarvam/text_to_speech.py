# Sarvam text to speech: streams audio from /text-to-speech/stream.
# The model is bulbul:v4-flash and the codec is linear16, mp3 or wav; linear16 is raw PCM.

from collections.abc import AsyncGenerator

from ..http import HttpClient


class SarvamTextToSpeech:
    def __init__(self, http: HttpClient, *, model: str, speaker: str):
        self._http = http
        self._model = model
        self._speaker = speaker

    async def speak(
        self,
        text: str,
        *,
        language: str,
        speaker: str | None,
        pace: float,
        codec: str,
        sample_rate: int,
    ) -> AsyncGenerator[bytes]:
        body = {
            "model": self._model,
            "text": text,
            "language_code": language,
            "speaker": speaker or self._speaker,
            "pace": pace,
            "output_audio_codec": codec,
            "speech_sample_rate": sample_rate,
        }
        async with self._http.stream("POST", "/text-to-speech/stream", json=body) as response:
            async for chunk in response.aiter_bytes():
                yield chunk
