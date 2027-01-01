"""Pit Crew with a pretend engine and keyring: for the pictures of the documentation
(tools/docs-shots.sh, tools/look.sh) and tools/assistant-window-test.sh. No goose, key or network.

    python3 pretend.py <lychee folder> [chat|ask|new|options|setup|key|extensions|extension|file]
"""
import sys
import time

code = sys.argv[1]
show = sys.argv[2] if len(sys.argv) > 2 else "chat"
sys.path[:0] = [code + "/apps/assistant", code + "/apps/common"]
sys.argv = [code + "/apps/assistant/assistant.py"]     # its help is next to it
import assistant   # noqa: E402

FOLDER = "Documents/Pit Crew"
CHATS = [("Tidy up the holiday photos", 0), ("A shopping list for pancakes", 0), ("Explain my Python script", 2), ("Letter to the landlord", 6)]
ANSWER = """There are **24 photos** from three places. I can put each place in a folder of its own:

- `Beach`: 11 photos
- `Mountains`: 9 photos
- `City`: 4 photos

This small script does it, without changing the photos themselves:

```python
for photo in Path(".").glob("*.jpg"):
    place = photo.stem.split("-")[0].title()
    photo.rename(Path(place) / photo.name)
```
"""


class Keys:
    kept = {} if show == "key" else {"openrouter": "pretend"}

    def get(self, provider):
        return self.kept.get(provider)

    def set(self, provider, key):
        self.kept[provider] = key

    def remove(self, provider):
        self.kept.pop(provider, None)


class Engine:
    fault = None
    lame = {}

    def __init__(self, folder, provider, model, key, tell, url=None, addons=(), secret=None, **more):
        self.tell, self.efforts = tell, []

    def start(self):
        pass

    def stop(self):
        pass

    def sessions(self):
        now = time.time()
        return [{"sessionId": str(i), "title": t, "updatedAt": time.strftime("%Y-%m-%dT%H:%M:%S+00:00", time.gmtime(now - d * 86400))}
                for i, (t, d) in enumerate(CHATS)]

    def new(self):
        return "0"

    def load(self, chat):
        say = lambda kind, **more: self.tell({"kind": kind, "session": chat, **more})   # noqa: E731
        say("said", text="My holiday photos are all in one folder. Can you sort them by place?")
        say("tool", id="1", tool="shell", title="", input={"command": "ls *.jpg | wc -l"}, status="completed",
            content=[{"content": {"text": "24"}}])
        say("text", text=ANSWER)
        if show == "ask":
            say("said", text="Yes, please do that.")
            say("tool", id="2", tool="shell", title="", input={"command": "python3 sort-photos.py"}, status="pending")
            say("ask", id="a", tool="shell", title="", input={"command": "mkdir -p Beach Mountains City\npython3 sort-photos.py"})

    def ask(self, chat, text):
        time.sleep(1)
        return "end_turn"

    def delete(self, chat):
        pass

    def cancel(self, chat):
        pass

    def answer(self, number, yes):
        pass


def make():
    assistant.Keys = Keys
    assistant.gate.models = lambda provider, key, url=None: [("z-ai/glm-5.3:free", "Z.ai: GLM 5.3", False), ("test:free", "Example: small model", True)]
    assistant.Crew.engine_class = Engine
    crew = assistant.Crew()
    base = {"on": True, "network": False, "work": False, "keys": [], "folders": [], "tools": []}
    crew.addons.all = [
        {**base, "id": "memory", "name": "Memory", "command": ["npx", "-y", "@modelcontextprotocol/server-memory"], "network": True},
        {**base, "id": "recipes", "name": "Recipes", "command": ["python3", str(assistant.Path.home() / "Extensions/recipes/server.py")], "keys": ["RECIPES_KEY"],
         "folders": [{"path": str(assistant.Path.home() / "Extensions/recipes"), "write": False}, {"path": str(assistant.Path.home() / "Documents/Cooking"), "write": True}],
         "tools": [{"name": "find_recipe", "about": "Find a recipe by its name or by what is in it"}, {"name": "save_recipe", "about": "Keep a new recipe"}]},
        {**base, "id": "weather", "name": "Weather", "url": "https://weather.example.com/mcp", "on": False}]
    return crew


def open_file(crew):
    """A pretend extension file on the page."""
    import tempfile

    import bundles
    with tempfile.TemporaryDirectory() as folder:
        crew.addons.openFile(bundles.make(folder + "/garden.mcpb", {
            "name": "garden", "display_name": "Garden sensors", "version": "1.2.0", "author": {"name": "Example Maker"}, "homepage": "https://garden.example.com",
            "description": "Look at the temperature and the moisture of the soil in your garden.",
            "user_config": {"address": {"type": "string", "title": "Address of the sensor", "description": "For example 192.168.1.20", "required": True},
                            "key": {"type": "string", "title": "Key", "description": "It is on the back of the sensor.", "sensitive": True, "required": True},
                            "water": {"type": "boolean", "title": "Allow watering", "description": "Off: it only looks.", "default": False}},
            "tools": [{"name": "read_sensors", "description": "What the sensors measure now"}, {"name": "water", "description": "Water the garden for a few minutes"}]}))


if __name__ == "__main__":
    from PySide6.QtCore import QTimer
    load = assistant.load_window

    def load_and_show(app, qml, context):
        engine, crew = load(app, qml, context), context["crew"]
        if show in ("chat", "ask"):
            QTimer.singleShot(1500, lambda: crew.open("0"))
        engine.rootObjects()[0].setProperty("chosen", show if show in ("setup", "options") else "extensions" if show.startswith("extension") or show == "file" else "")
        if show == "extension":
            crew.addons.edit("recipes")
        if show == "file":
            open_file(crew)
        return engine

    assistant.load_window = load_and_show
    sys.exit(assistant.main(make()))
