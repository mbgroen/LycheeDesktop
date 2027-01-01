"""A pretend password manager: the key C copies its secret, marked as KeePassXC and others do."""
import sys
from PySide6.QtCore import QMimeData
from PySide6.QtGui import QGuiApplication, QRasterWindow


class Window(QRasterWindow):
    def keyPressEvent(self, _event):
        data = QMimeData()
        data.setText(sys.argv[1])
        data.setData("x-kde-passwordManagerHint", b"secret")
        QGuiApplication.clipboard().setMimeData(data)


app = QGuiApplication([])
window = Window()
window.resize(700, 500)
window.show()
app.exec()
