# Builds the FastAPI app: providers, planner, locator, picker, risk check, routers and startup warm-up.
# Every route depends on the launch token; brain errors become JSON error responses.

import asyncio
import logging
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, Request
from fastapi.responses import JSONResponse

from .agent.locator import Locator
from .agent.picker import ControlPicker
from .agent.planner import Planner
from .agent.risk import RiskChecker
from .api import agent, chat, live, pick, risk, session, speech, text
from .api.deps import require_token
from .config import Settings
from .errors import BrainError, ProviderError
from .providers.registry import Providers, build_providers

log = logging.getLogger(__name__)


def create_app(settings: Settings) -> FastAPI:
    @asynccontextmanager
    async def lifespan(app: FastAPI):
        providers = build_providers(settings)
        app.state.providers = providers
        app.state.risk = RiskChecker(providers.decider, settings.risk_threshold)
        app.state.planner = Planner(providers.chat, app.state.risk)
        app.state.locator = Locator(providers.chat)
        app.state.picker = ControlPicker(providers.decider)
        warm_up = asyncio.create_task(_warm_up(providers))
        yield
        warm_up.cancel()
        await asyncio.gather(warm_up, return_exceptions=True)
        await providers.aclose()

    app = FastAPI(title="Baaz brain", lifespan=lifespan, dependencies=[Depends(require_token)])
    app.state.settings = settings

    @app.exception_handler(BrainError)
    async def brain_error(_: Request, error: BrainError):
        return JSONResponse({"error": error.to_dict()}, status_code=error.status)

    @app.get("/health")
    async def health() -> dict:
        return {"status": "ok"}

    for module in (session, live, agent, pick, risk, speech, chat, text):
        app.include_router(module.router, prefix="/v1")
    return app


async def _warm_up(providers: Providers) -> None:
    try:
        await providers.chat.warm_up()
    except ProviderError as error:
        log.warning("warm-up failed: %s: %s", error.code, error.message)
