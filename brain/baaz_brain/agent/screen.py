# What is on the screen: the app, the window title and the numbered items.
# Item ids must be unique.

from typing import Self

from pydantic import BaseModel, Field, model_validator


class ScreenItem(BaseModel):
    id: int = Field(ge=1)
    role: str = Field(max_length=100)
    label: str = Field(default="", max_length=500)
    enabled: bool = True


class Screen(BaseModel):
    id: str = Field(max_length=100)
    app: str = Field(max_length=200)
    title: str = Field(default="", max_length=500)
    items: list[ScreenItem] = Field(default_factory=list, max_length=1000)

    @model_validator(mode="after")
    def ids_are_unique(self) -> Self:
        if len({item.id for item in self.items}) != len(self.items):
            raise ValueError("item ids must be unique")
        return self

    def find(self, item_id: int) -> ScreenItem | None:
        return next((item for item in self.items if item.id == item_id), None)
