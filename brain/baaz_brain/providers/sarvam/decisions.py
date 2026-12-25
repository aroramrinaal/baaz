# The decision model (Sarvam /v2/systemone): answers yes/no questions about a state.
# The reply must answer every question or it is a bad_response.

from typing import Any

from ...errors import ProviderError
from ..http import HttpClient


class SarvamDecider:
    def __init__(self, http: HttpClient, model: str):
        self._http = http
        self._model = model

    async def decide(self, state: Any, questions: dict[str, dict]) -> dict[str, dict]:
        reply = await self._http.post(
            "/v2/systemone",
            json={"model": self._model, "state": state, "questions": questions},
        )
        answers = reply.get("answers")
        if not isinstance(answers, dict) or not questions.keys() <= answers.keys():
            raise ProviderError("bad_response", "The decision model skipped a question")
        return answers
