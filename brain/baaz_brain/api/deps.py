# Shared dependencies and the language and speech-mode literals used by the API.
# Any website can call localhost, so every route needs the launch token.

import secrets
from typing import Annotated, Literal

from fastapi import Depends, HTTPException, WebSocketException, status
from fastapi.requests import HTTPConnection

from ..agent.locator import Locator
from ..agent.picker import ControlPicker
from ..agent.planner import Planner
from ..agent.risk import RiskChecker
from ..config import Settings
from ..providers.registry import Providers

Language = Literal[
    "bn-IN", "en-IN", "gu-IN", "hi-IN", "kn-IN", "ml-IN",
    "mr-IN", "od-IN", "pa-IN", "ta-IN", "te-IN",
]  # fmt: skip
LanguageOrAuto = Literal["auto"] | Language
SpeechMode = Literal["transcribe", "translate", "verbatim", "translit", "codemix"]


def require_token(connection: HTTPConnection) -> None:
    settings: Settings = connection.app.state.settings
    scheme, _, token = connection.headers.get("authorization", "").partition(" ")
    if scheme.lower() == "bearer" and secrets.compare_digest(
        token.encode(), settings.token.encode()
    ):
        return
    if connection.scope["type"] == "websocket":
        raise WebSocketException(status.WS_1008_POLICY_VIOLATION)
    raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Missing or wrong token")


def _providers(connection: HTTPConnection) -> Providers:
    return connection.app.state.providers


def _planner(connection: HTTPConnection) -> Planner:
    return connection.app.state.planner


def _locator(connection: HTTPConnection) -> Locator:
    return connection.app.state.locator


def _picker(connection: HTTPConnection) -> ControlPicker:
    return connection.app.state.picker


def _risk(connection: HTTPConnection) -> RiskChecker:
    return connection.app.state.risk


ProvidersDep = Annotated[Providers, Depends(_providers)]
PlannerDep = Annotated[Planner, Depends(_planner)]
LocatorDep = Annotated[Locator, Depends(_locator)]
PickerDep = Annotated[ControlPicker, Depends(_picker)]
RiskDep = Annotated[RiskChecker, Depends(_risk)]
