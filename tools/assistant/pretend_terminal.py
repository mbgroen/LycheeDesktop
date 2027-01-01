"""Pit Crew in the terminal with the pretend engine and keyring of pretend.py: for the pictures
(tools/docs-shots.sh, tools/look.sh). Where Textual is not installed, tools/assistant-test.sh terminal fetches it.

    python3 pretend_terminal.py <lychee folder> [chat|ask|setup|options]"""
import os
import pwd
import sys

# HOME is another one while the pictures are made
sys.path.append(pwd.getpwuid(os.getuid()).pw_dir + "/.cache/lychee-test/textual/usr/lib/python3/dist-packages")
import pretend   # noqa: E402
import gate   # noqa: E402
import terminal   # noqa: E402

terminal.Crew.engine_class, terminal.Crew.ring = pretend.Engine, lambda self: pretend.Keys()
terminal.Extensions.every = lambda self: []
gate.models = lambda provider, key, url=None: [("z-ai/glm-5.3:free", "Z.ai: GLM 5.3", False)]
app = terminal.PitCrew(last=pretend.show in ("chat", "ask", "options"))
if pretend.show == "setup":
    app.set_timer(1.5, app.action_setup)
if pretend.show == "options":
    app.set_timer(2.5, app.action_options)
app.run()
