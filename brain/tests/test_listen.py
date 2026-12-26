# Live speech with a made-up Sarvam on this Mac: a real WebSocket, but no microphone and no network.
# It says a partial after each sound and one final per turn, which is how the real one behaves.

import json
from contextlib import asynccontextmanager
from urllib.parse import parse_qs, urlparse

import pytest
from fastapi.testclient import TestClient
from starlette.websockets import WebSocketDisconnect
from websockets.asyncio.server import serve

from baaz_brain.app import create_app
from baaz_brain.config import Settings
from baaz_brain.errors import ProviderError
from baaz_brain.providers.sarvam.speech_to_text import MAX_FRAME_BYTES, SarvamSpeechToText

SOUND = b"\x01\x02" * 640  # 40 ms


class MadeUpSarvam:
    def __init__(self, *, refuse: int | None = None, error: dict | None = None, hang_up=False):
        self.refuse, self.error, self.hang_up = refuse, error, hang_up
        self.asked: dict[str, str] = {}
        self.events: list[str] = []
        self.heard = b""

    async def __call__(self, socket) -> None:
        self.asked = {k: v[0] for k, v in parse_qs(urlparse(socket.request.path).query).items()}
        await socket.send(json.dumps({"event": "session.begin"}))
        if self.error:
            await socket.send(json.dumps({"event": "error", **self.error}))
            return
        turn = 0
        async for raw in socket:
            message = {"event": "audio"} if isinstance(raw, bytes) else json.loads(raw)
            self.events.append(message["event"])
            match message["event"]:
                case "audio":
                    assert len(raw) <= MAX_FRAME_BYTES
                    self.heard += raw
                    if self.hang_up:
                        return
                    partial = {"event": "transcript.partial", "utterance_idx": turn, "text": "Safari"}
                    await socket.send(json.dumps(partial))
                case "speech_end":
                    final = {"event": "transcript.final", "utterance_idx": turn, "text": "Safari kholo."}
                    await socket.send(json.dumps(final | {"language": "hi-IN"}))
                    turn += 1
                case "end":
                    await socket.send(json.dumps({"event": "session.end"}))

    def _door(self, connection, request):
        return connection.respond(self.refuse, "no") if self.refuse else None

    @asynccontextmanager
    async def open(self):
        async with serve(self, "127.0.0.1", 0, process_request=self._door) as server:
            port = server.sockets[0].getsockname()[1]
            yield SarvamSpeechToText(
                None, base_url=f"http://127.0.0.1:{port}", api_key="test", model="saaras:v4"
            )


def listen(provider, turns="manual"):
    return provider.listen(language="auto", mode="translit", turns=turns, silence_ms=500, keyterms=[])


async def test_a_held_key_is_one_turn():
    sarvam = MadeUpSarvam()
    async with sarvam.open() as provider, listen(provider) as session:
        await session.start_turn()
        await session.send_audio(SOUND)
        await session.end_turn()
        seen = []
        async for event in session.events():
            seen.append(event.type)
            if event.type == "final":
                assert event.text == "Safari kholo."
                break
    assert seen == ["ready", "partial", "final"]
    assert sarvam.events == ["speech_start", "audio", "speech_end"]
    assert sarvam.asked["endpointing"] == "manual"
    assert "silence_duration_ms" not in sarvam.asked


async def test_automatic_turns_are_as_before():
    sarvam = MadeUpSarvam()
    async with sarvam.open() as provider, listen(provider, turns="auto") as session:
        await session.send_audio(SOUND)
        await session.finish()
        assert [event.type async for event in session.events()] == ["ready", "partial", "end"]
    assert sarvam.asked["endpointing"] == "vad"
    assert sarvam.asked["silence_duration_ms"] == "500"


async def test_what_was_kept_while_connecting_goes_up_in_small_pieces():
    sarvam = MadeUpSarvam()
    kept = SOUND * 60
    async with sarvam.open() as provider, listen(provider) as session:
        await session.start_turn()
        await session.send_audio(kept)
        await session.end_turn()
        async for event in session.events():
            if event.type == "final":
                break
    assert sarvam.heard == kept


async def test_a_wrong_key_says_so():
    async with MadeUpSarvam(refuse=403).open() as provider:
        with pytest.raises(ProviderError) as refused:
            async with listen(provider):
                pass
    assert refused.value.upstream_status == 403
    assert not refused.value.retryable


async def test_a_dropped_connection_is_a_fatal_error():
    async with MadeUpSarvam(hang_up=True).open() as provider, listen(provider) as session:
        await session.start_turn()
        await session.send_audio(SOUND)
        last = [event async for event in session.events()][-1]
    assert (last.type, last.code, last.fatal) == ("error", "disconnected", True)


async def test_an_account_without_credit_is_told_by_its_status():
    trouble = {"code": "quota", "message": "no", "is_fatal": True, "status_code": 402}
    async with MadeUpSarvam(error=trouble).open() as provider, listen(provider) as session:
        last = [event async for event in session.events()][-1]
    assert (last.type, last.upstream_status, last.fatal) == ("error", 402, True)


class ScriptedSpeech:
    """Stands in for the provider, for the route alone."""

    def __init__(self):
        self.calls: list[str] = []
        self.asked: dict = {}
        self.refuse: int | None = None

    @asynccontextmanager
    async def listen(self, **asked):
        self.asked = asked
        async with MadeUpSarvam(refuse=self.refuse).open() as provider, provider.listen(**asked) as session:
            calls = self.calls

            class Noted:
                def __getattr__(self, name):
                    calls.append(name)
                    return getattr(session, name)

            yield Noted()


@pytest.fixture
def route():
    app = create_app(Settings(sarvam_api_key="test", token="t", sarvam_base_url="http://127.0.0.1:9"))
    with TestClient(app, headers={"Authorization": "Bearer t"}) as client:
        speech = ScriptedSpeech()
        app.state.providers = type("P", (), {"speech_to_text": speech})()
        real = app.state.providers
        real.aclose = _nothing
        yield client, speech


async def _nothing() -> None:
    pass


def until(socket, kind: str) -> dict:
    while (message := socket.receive_json())["type"] != kind:
        pass
    return message


def test_the_route_starts_a_turn_with_the_first_sound_and_ends_it_on_release(route):
    client, speech = route
    with client.websocket_connect("/v1/listen?turns=manual&mode=translit") as socket:
        for _ in range(2):  # a second hold on the same connection is a new turn
            socket.send_bytes(SOUND)
            socket.send_bytes(SOUND)
            socket.send_json({"type": "release"})
            assert until(socket, "final")["text"] == "Safari kholo."
    turn = ["start_turn", "send_audio", "send_audio", "end_turn"]
    assert [call for call in speech.calls if call != "events"] == turn * 2
    assert speech.asked["turns"] == "manual"


def test_a_release_without_a_sound_is_answered_too(route):
    client, speech = route
    with client.websocket_connect("/v1/listen?turns=manual") as socket:
        socket.send_json({"type": "release"})
        assert until(socket, "final")["text"] == ""
    assert "end_turn" not in speech.calls


def test_automatic_mode_knows_no_turns_and_ignores_nonsense(route):
    client, speech = route
    with client.websocket_connect("/v1/listen") as socket:
        socket.send_text("not json")
        socket.send_json({"type": "release"})
        socket.send_bytes(SOUND)
        socket.send_json({"type": "end"})
        until(socket, "end")
    assert speech.asked["turns"] == "auto"
    assert [call for call in speech.calls if call != "events"] == ["send_audio", "finish"]


def test_the_app_hears_why_sarvam_refused(route):
    client, speech = route
    speech.refuse = 403
    with client.websocket_connect("/v1/listen?turns=manual") as socket:
        error = until(socket, "error")
    assert (error["code"], error["upstream_status"], error["fatal"]) == ("speech_refused", 403, True)


def test_the_route_needs_the_token(route):
    client, _ = route
    with pytest.raises(WebSocketDisconnect):
        with client.websocket_connect("/v1/listen", headers={"Authorization": "Bearer no"}):
            pass
