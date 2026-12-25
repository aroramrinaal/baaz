class BrainError(Exception):
    """An error that is safe to show to the app."""

    status = 500

    def __init__(self, code: str, message: str, *, retryable: bool = False):
        super().__init__(message)
        self.code = code
        self.message = message
        self.retryable = retryable

    def to_dict(self) -> dict:
        return {"code": self.code, "message": self.message, "retryable": self.retryable}


class ProviderError(BrainError):
    """An AI provider failed or refused the request."""

    status = 502

    def __init__(
        self,
        code: str,
        message: str,
        *,
        retryable: bool = False,
        upstream_status: int | None = None,
        request_id: str | None = None,
    ):
        super().__init__(code, message, retryable=retryable)
        self.upstream_status = upstream_status
        if upstream_status in (400, 413, 422):
            self.status = 422  # our request was at fault, not the provider
        self.request_id = request_id

    def to_dict(self) -> dict:
        return super().to_dict() | {
            "upstream_status": self.upstream_status,
            "request_id": self.request_id,
        }


class BadReply(BrainError):
    """The model answered, but not with something we can act on."""

    status = 502

    def __init__(self, message: str):
        super().__init__("bad_reply", message, retryable=True)
