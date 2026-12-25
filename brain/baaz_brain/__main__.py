# Starts the brain on 127.0.0.1 and prints one JSON ready line on stdout.
# stdout carries only the ready line; uvicorn's INFO logs show WebSocket URLs with keyterms,
# which can be screen labels, so uvicorn.error is kept at WARNING.

import argparse
import json
import logging
import os
import socket
import sys
import threading

import uvicorn

from .app import create_app
from .config import ConfigError, Settings


class Server(uvicorn.Server):
    async def startup(self, sockets: list[socket.socket] | None = None) -> None:
        await super().startup(sockets)
        if self.started and sockets:
            port = sockets[0].getsockname()[1]
            print(json.dumps({"type": "ready", "port": port}), flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(prog="baaz-brain")
    parser.add_argument("--port", type=int, default=0, help="0 picks a free port")
    parser.add_argument(
        "--exit-with-parent",
        action="store_true",
        help="stop when stdin closes, so a crashed app leaves nothing running",
    )
    args = parser.parse_args()

    logging.basicConfig(stream=sys.stderr, level=logging.INFO, format="%(levelname)s %(message)s")
    logging.getLogger("httpx").setLevel(logging.WARNING)
    logging.getLogger("uvicorn.error").setLevel(logging.WARNING)

    try:
        settings = Settings.from_env()
    except ConfigError as error:
        sys.exit(f"baaz-brain: {error}")

    listener = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        listener.bind(("127.0.0.1", args.port))
    except OSError as error:
        sys.exit(f"baaz-brain: cannot use port {args.port}: {error.strerror}")

    if args.exit_with_parent:
        threading.Thread(target=_exit_when_stdin_closes, daemon=True).start()

    config = uvicorn.Config(
        create_app(settings), log_config=None, access_log=False, timeout_graceful_shutdown=2
    )
    Server(config).run(sockets=[listener])


def _exit_when_stdin_closes() -> None:
    while os.read(0, 1024):
        pass
    os._exit(0)


if __name__ == "__main__":
    main()
