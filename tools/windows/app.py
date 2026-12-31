"""A window of a Lychee app (AppWindow.qml), all red, for tools/windows-test.sh"""
import os
import sys
from pathlib import Path

COMMON = Path(os.environ["LYCHEE_DIR"]) / "apps" / "common"
sys.path.insert(0, str(COMMON))

from lychee_app import Theme, load_window, make_app, run_app   # noqa: E402

qml = Path(os.environ["HOME"]) / "red.qml"
qml.write_text(f"""import QtQuick
import "file://{COMMON}/qml"
AppWindow {{
    title: "Window red"; width: 500; height: 300; visible: true
    Rectangle {{ anchors.fill: parent; color: "#ff0000" }}
}}
""")
app = make_app("red", "red", "")
sys.exit(run_app(app, load_window(app, qml, {"theme": Theme()})))
