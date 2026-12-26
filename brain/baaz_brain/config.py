# Settings for the brain, read from the environment.
# Secrets use repr=False so they stay out of logs and tracebacks; the live model must read images.

import os
from dataclasses import dataclass, field


class ConfigError(Exception):
    pass


@dataclass(frozen=True)
class Settings:
    sarvam_api_key: str = field(repr=False)
    token: str = field(repr=False)
    sarvam_base_url: str = "https://api.sarvam.ai"
    chat_model: str = "qwen38-27b"
    live_model: str = "qwen38-27b"
    # Looks over the live model's work. Another model sees other mistakes, and this one answers in 3 s;
    # Qwen was as good on a garbled date but took up to 19 s.
    check_model: str = "deepseekv4.1-flash-1017-interactive"
    decision_model: str = "sarvam-prism"
    stt_model: str = "saaras:v4"
    tts_model: str = "bulbul:v4-flash"
    tts_speaker: str = "sanchita_hi_assistant"
    # Measured on 64 made-up cases: safe ones stayed under 0.35, or were caught by name; risky ones were over 0.5.
    risk_threshold: float = 0.4

    @classmethod
    def from_env(cls) -> "Settings":
        def required(name: str) -> str:
            value = os.environ.get(name, "").strip()
            if not value:
                raise ConfigError(f"{name} is not set")
            return value

        return cls(
            sarvam_api_key=required("SARVAM_API_KEY"),
            token=required("BAAZ_BRAIN_TOKEN"),
            chat_model=os.environ.get("BAAZ_CHAT_MODEL", cls.chat_model),
            live_model=os.environ.get("BAAZ_LIVE_MODEL", cls.live_model),
            check_model=os.environ.get("BAAZ_CHECK_MODEL", cls.check_model),
            tts_speaker=os.environ.get("BAAZ_TTS_SPEAKER", cls.tts_speaker),
        )
