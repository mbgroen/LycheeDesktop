"""A plain window of one colour for tools/windows-test.sh:  window.py <name> <colour>"""
import sys

from PySide6.QtGui import QColor, QGuiApplication, QRasterWindow, QPainter


class Window(QRasterWindow):
    def paintEvent(self, _event):
        QPainter(self).fillRect(0, 0, self.width(), self.height(), QColor(sys.argv[2]))


app = QGuiApplication(sys.argv)
app.setDesktopFileName(sys.argv[1])
window = Window()
window.setTitle(f"Window {sys.argv[1]}")
window.resize(500, 300)
window.show()
app.exec()
