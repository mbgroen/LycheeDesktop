"""A small window with one field of ours, for programs.py: python3 field.py <lychee folder> <file for what is in it> [text]"""
import sys
from pathlib import Path
code, notes, text = sys.argv[1], Path(sys.argv[2]), sys.argv[3] if len(sys.argv) > 3 else ""
sys.path.insert(0, code + "/apps/common")
from lychee_app import Theme, load_window, make_app, run_app   # noqa: E402
qml = notes.with_name("Field.qml")
qml.write_text(f'''import QtQuick
import "file://{code}/apps/common/qml"
AppWindow {{ width: 700; height: 500; visible: true; title: "Ours"
    LoginField {{ objectName: "it"; anchors {{ fill: parent; margins: 20 }} focus: true }} }}''')
app = make_app("Ours", "lychee-ours", code + "/apps/assistant/assistant.svg")
engine = load_window(app, qml, {"theme": Theme()})
from PySide6.QtCore import QObject   # noqa: E402
it = engine.rootObjects()[0].findChild(QObject, "it")
it.setProperty("text", text)
it.textChanged.connect(lambda: notes.write_text(it.property("text")))
sys.exit(run_app(app, engine))
