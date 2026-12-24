"""Asks the accessibility bus what an app of ours tells a screen reader.
The shell is not on it: Quickshell shows no windows there, so it speaks itself (shell/Speech.qml)."""
import gi
gi.require_version("Atspi", "2.0")
from gi.repository import Atspi   # noqa: E402

ROLES = ("button", "check box", "combo box", "slider", "page tab", "text", "entry")


def walk(node, depth=0):
    if node is None or depth > 40:
        return
    yield node
    for i in range(node.get_child_count()):
        yield from walk(node.get_child_at_index(i), depth + 1)


Atspi.init()
desktop = Atspi.get_desktop(0)
for i in range(desktop.get_child_count()):
    app = desktop.get_child_at_index(i)
    found = [(n.get_role_name(), n.get_name()) for n in walk(app)
             if n.get_role_name() in ROLES and n.get_state_set().contains(Atspi.StateType.VISIBLE)]
    print(f"{app.get_name()}: {len(found)} controls, {sum(1 for _r, n in found if not n)} without a name")
    for role, name in found[-14:]:
        print("   ", role, "|", name[:90])
