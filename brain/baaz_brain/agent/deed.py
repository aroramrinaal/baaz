# One action of the live loop, in words, as the app sends it for a risk check.
# The app has already let harmless actions through and stopped to ask about plainly risky ones; this is
# for the rest. Typed text and the contents of fields are never part of it.

import json

from pydantic import BaseModel, Field


class Deed(BaseModel):
    action: str = Field(min_length=1, max_length=300)
    request: str = Field(default="", max_length=2000)
    app: str = Field(default="", max_length=200)
    window: str = Field(default="", max_length=500)
    site: str = Field(default="", max_length=300)
    dialog: str = Field(default="", max_length=2000)
    role: str = Field(default="", max_length=100)
    label: str = Field(default="", max_length=200)

    def state(self) -> dict[str, str]:
        state = {"request": self.request, "app": self.app, "window_title": self.window}
        if self.site:
            state["website"] = self.site
        if self.dialog:
            state["dialog_says"] = self.dialog
        state["control"] = self._control()
        state["action"] = self.action
        return state

    def _control(self) -> str:
        if not self.label:
            return self.role or "unknown"
        return f"{self.role or 'item'} named {json.dumps(self.label, ensure_ascii=False)}"
