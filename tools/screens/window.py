#!/usr/bin/env python3
"""For tools/screens-test.sh: a pretend window in one bright colour, and looking for it.

    window.py show              the window
    window.py count <picture>   how many of its pixels are in the picture
    window.py same <a> <b>      "same" when two pictures are, but for the clock
"""
import sys

from PySide6.QtCore import Qt
from PySide6.QtGui import QColor, QGuiApplication, QImage, QRasterWindow, QPainter


class Window(QRasterWindow):
    def paintEvent(self, _event):
        QPainter(self).fillRect(0, 0, self.width(), self.height(), QColor("#ff00ff"))


if sys.argv[1] == "show":
    app = QGuiApplication(sys.argv)
    window = Window()
    window.setFlag(Qt.FramelessWindowHint)
    window.resize(500, 300)
    window.show()
    app.exec()
elif sys.argv[1] == "count":
    image = QImage(sys.argv[2]).convertToFormat(QImage.Format_RGB888)
    print(sum(bytes(image.constScanLine(y))[:image.width() * 3].count(b"\xff\x00\xff") for y in range(image.height())))
else:
    a, b = (QImage(f).scaled(64, 36, Qt.IgnoreAspectRatio, Qt.SmoothTransformation) for f in sys.argv[2:4])
    worst = max((abs(x - y) for i in range(64) for j in range(11, 36)
                 for x, y in zip(a.pixelColor(i, j).getRgb(), b.pixelColor(i, j).getRgb())), default=255)
    print("same" if worst < 24 else "different")
