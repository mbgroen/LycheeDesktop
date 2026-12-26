"""Pretend keys and a pretend mouse for the login screen (drive.py) and the first start (setup.py)."""
from PySide6.QtCore import QCoreApplication, QEvent, QEventLoop, QPointF, Qt, QTimer
from PySide6.QtGui import QKeyEvent, QMouseEvent
from PySide6.QtQml import QQmlExpression

failed = []


def check(what, got, wanted):
    ok = got == wanted
    print(f"{'ok  ' if ok else 'FAIL'} {what}" + ("" if ok else f": {got!r}, wanted {wanted!r}"))
    if not ok:
        failed.append(what)


class QTest:
    """The few parts of Qt's QTest that are needed (Raspberry Pi OS has no QtTest)."""

    @staticmethod
    def qWait(ms):
        loop = QEventLoop()
        QTimer.singleShot(ms, loop.quit)
        loop.exec()

    @staticmethod
    def keyClick(win, k, modifiers=Qt.NoModifier, text=""):
        text = text or {Qt.Key_Return: "\r", Qt.Key_Space: " "}.get(k, "")
        for kind in (QEvent.KeyPress, QEvent.KeyRelease):
            QCoreApplication.sendEvent(win, QKeyEvent(kind, k, modifiers, text))

    @classmethod
    def keyClicks(cls, win, text):
        for c in text:
            cls.keyClick(win, Qt.Key(ord(c.upper())), text=c)

    @staticmethod
    def mouseClick(win, button, modifiers, at):
        local, far = QPointF(at), QPointF(win.mapToGlobal(at))
        for kind, held in ((QEvent.MouseButtonPress, button), (QEvent.MouseButtonRelease, Qt.NoButton)):
            QCoreApplication.sendEvent(win, QMouseEvent(kind, local, local, far, button, held, modifiers))


def asker(engine, win):
    """Questions to the screen go in QML, with its own ids: walking the items from Python crashes PySide."""
    def ask(js):
        expression = QQmlExpression(engine.contextForObject(win), win, js)
        value = expression.evaluate()
        value = value[0] if isinstance(value, tuple) else value
        if expression.hasError():
            raise RuntimeError(f"{js}: {expression.error().toString()}")
        return value.toVariant() if hasattr(value, "toVariant") else value
    return ask
