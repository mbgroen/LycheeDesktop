"""The fields of Pit Crew in the terminal, for programs.py (in a real LXTerminal): python3 pitcrew.py <lychee folder> <file>
What is in the two fields goes to the file."""
import sys
from pathlib import Path
code, notes = sys.argv[1], Path(sys.argv[2])
sys.path[:0] = [code + "/apps/assistant", code + "/apps/common"]
sys.argv = [code + "/apps/assistant/terminal.py"]
import terminal   # noqa: E402


class Fields(terminal.Desktop):
    def compose(self):
        yield terminal.Box(id="box")

    def on_mount(self):
        self.query_one("#box").focus()
        self.set_interval(0.1, self.note)

    def note(self):
        page = self.screen.query("#field")
        notes.write_text(repr(page.first().value if page else self.query_one("#box").text))

    def send(self):
        """Enter: on to the field for the key."""
        self.push_screen(terminal.Fill("Key", secret=True))


Fields().run()
