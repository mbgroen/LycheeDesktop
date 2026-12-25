"""A window of Lychee with twelve cards that move all the time (tools/measure.sh)."""
import sys
from pathlib import Path

code = Path(sys.argv[1])
sys.path.insert(0, str(code / "apps/common"))
from lychee_app import Theme, load_window, make_app, run_app      # noqa: E402

folder = code / "apps/common/qml"
window = "AppWindow {" if (folder / "AppWindow.qml").exists() else "Window { color: theme.window;"
page = folder / "Measure.qml"
page.write_text("import QtQuick\n" + window + """ width: 1100; height: 720; visible: true
    Repeater { model: 12; Rectangle { required property int index
        x: 20 + index % 4 * 260; y: 20 + Math.floor(index / 4) * 200 + move.y; width: 240; height: 180; radius: 18
        color: theme.card; border.color: theme.line; Text { anchors.centerIn: parent; text: "card"; color: theme.ink } } }
    Item { id: move; SequentialAnimation on y { loops: -1; NumberAnimation { to: 80; duration: 700 } NumberAnimation { to: 0; duration: 700 } } }
}""")
app = make_app("measure", "measure", "")
sys.exit(run_app(app, load_window(app, page, {"theme": Theme()})))
