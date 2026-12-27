# The reminders for web pages: what is cut off, and the most of a list with several pages.

from baaz_brain.agent import hints
from baaz_brain.agent.controls import ControlList


def page(*names: str, address: str = "chat.example") -> ControlList:
    items = [{"n": number, "kind": "button", "name": name} for number, name in enumerate(names, 1)]
    return ControlList(id=1, app="Google Chrome", items=items, page={"address": address})


def test_an_answer_from_a_line_that_is_cut_off_is_held_up():
    chats = page("Dentist Your visit is on 7 Jan…", "Meena Can you bring the proj…")
    assert "#1" in hints.cut_off("Your dentist visit is on 7 Jan.", chats)
    assert hints.cut_off("Meena asks for the projector at 5.", chats) == ""
    assert hints.cut_off("Your visit is on 7 January at 11:30.", page("Your visit is on 7 January at 11:30.")) == ""
    assert hints.cut_off("Your dentist visit is on 7 Jan.", None) == ""


def test_the_most_of_a_list_comes_with_a_reminder():
    assert hints.first("Open the most expensive spending of the year", page("Details")) == hints.LIST
    assert hints.first("Sabse sasta phone dikhao", page("Details")) == hints.LIST
    assert hints.first("Open the second result", page("Details")) == ""
    assert hints.first("What is the cheapest one?", page("Details", address="")) == ""
