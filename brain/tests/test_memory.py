# What stood in windows the model has left.

from baaz_brain.agent.controls import ControlList
from baaz_brain.agent.memory import MOST, Memory


def window(name: str, text: str, **more) -> ControlList:
    item = {"n": 1, "kind": "text field", "name": "", "value": text, **more}
    return ControlList(id=1, app="TextEdit", window=name, items=[item])


def test_a_text_is_told_once_its_window_is_not_in_front():
    memory, plan, list_ = Memory(), window("plan.txt", "Meet ⏎ Ship the demo"), window("groceries.txt", "milk ⏎ eggs")
    memory.see(plan)
    assert memory.besides(plan) == ""
    memory.see(list_)
    assert 'window "plan.txt": "Meet ⏎ Ship the demo"' in memory.besides(list_)
    assert "groceries" not in memory.besides(list_)


def test_only_the_newest_text_of_the_last_few_windows():
    memory = Memory()
    for number in range(MOST + 2):
        memory.see(window(f"{number}.txt", f"this is text {number}"))
    memory.see(window("5.txt", "this is new now"))
    told = memory.besides(None)
    assert "0.txt" not in told and "text 5" not in told and "this is new now" in told


def test_passwords_and_dialogs_are_not_kept():
    memory = Memory()
    memory.see(window("a", "secret secret", kind="password field"))
    memory.see(window("b", "typed in a dialog", layer="sheet"))
    assert memory.besides(None) == ""
