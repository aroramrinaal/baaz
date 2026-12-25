# Sarvam text tools: translate, transliterate and detect language.
# Translation uses /translate with model mayura:v1; detection uses /text-lid.

from ..http import HttpClient


class SarvamTextTools:
    def __init__(self, http: HttpClient):
        self._http = http

    async def translate(self, text: str, *, source: str, target: str, mode: str) -> dict:
        reply = await self._http.post(
            "/translate",
            json={
                "model": "mayura:v1",
                "input": text,
                "source_language_code": source,
                "target_language_code": target,
                "mode": mode,
            },
        )
        return {"text": reply["translated_text"], "source_language": reply["source_language_code"]}

    async def transliterate(self, text: str, *, source: str, target: str) -> dict:
        reply = await self._http.post(
            "/transliterate",
            json={"input": text, "source_language_code": source, "target_language_code": target},
        )
        return {
            "text": reply["transliterated_text"],
            "source_language": reply["source_language_code"],
        }

    async def detect_language(self, text: str) -> dict:
        reply = await self._http.post("/text-lid", json={"input": text})
        return {"language": reply.get("language_code"), "script": reply.get("script_code")}
