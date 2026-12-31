"""Pulls every edge and corner of the red window of window.py with the pretend mouse, also a
little beside the line, and says what happened to it: "right +4: width". The number is how far
outside the window the pointer grabs (below 0: inside it)."""
import subprocess
import sys
import time

from mouse import LEFT_BUTTON, Mouse

RED = b"\xff\x00\x00"
PULL = 60


def box():
    data = subprocess.run(["grim", "-t", "ppm", "-"], capture_output=True, check=True).stdout
    _head, size, _depth, pixels = data.split(b"\n", 3)
    width, height = map(int, size.split())
    left = right = top = bottom = None
    for y in range(height):
        row = pixels[y * width * 3:(y + 1) * width * 3]
        at = row.find(RED * 20)
        while at > 0 and at % 3:
            at = row.find(RED * 20, at + 1)
        if at < 0:
            continue
        if top is None:
            top, left, right = y, at // 3, row.rfind(RED) // 3 + 1
        bottom = y + 1
    return left, top, right, bottom


def pull(start, end):
    """Mouse.drag without its long waits: nothing has to be pictured on the way"""
    mouse.move(*start)
    mouse.button(LEFT_BUTTON, True)
    # labwc 0.8.3 counts from the first move after the press, not from the press: a very small one
    mouse.move(*(a + (b > a) - (b < a) for a, b in zip(start, end)))
    for i in range(1, 3):
        mouse.move(*(a + (b - a) * i / 3 for a, b in zip(start, end)))
    time.sleep(0.1)           # labwc skips steps that come too fast after each other
    mouse.move(*end)
    mouse.button(LEFT_BUTTON, False)
    time.sleep(0.3)


TITLE = int(sys.argv[1])      # the height of the title bar
mouse = Mouse()
for off in map(int, sys.argv[2:]):
    for name, dx, dy in (("left", -1, 0), ("right", 1, 0), ("bottom", 0, 1), ("top", 0, -1), ("bottom left", -1, 1),
                         ("bottom right", 1, 1), ("top left", -1, -1), ("top right", 1, -1)):
        if off <= 0 and dy < 0:
            continue              # inside the top is the title bar, which moves the window
        left, top, right, bottom = before = box()
        # The first pixel outside the edge is +1, the last one inside it 0
        x = {-1: left - off, 0: (left + right) // 2, 1: right - 1 + off}[dx]
        y = {-1: top - TITLE - off, 0: (top + bottom) // 2, 1: bottom - 1 + off}[dy]
        pull((x, y), (x + dx * PULL, y + dy * PULL))
        after = box()
        wider, higher = after[2] - after[0] - right + left, after[3] - after[1] - bottom + top
        words = [w for w, n in (("width", wider), ("height", higher)) if n > PULL / 2]
        print(f"{name} {off:+d}: {' and '.join(words) or ('moved' if after != before else 'nothing')}", flush=True)
        if not words:
            print(f"{name} {off:+d}: from {x},{y}, {before} became {after}", file=sys.stderr, flush=True)
        if words:             # back again: it would grow out of the screen
            now = (x + dx * PULL, y + dy * PULL)
            pull(now, (x, y))
            if box() != before:
                print(f"{name} {off:+d}: not back at {before} but {box()}", file=sys.stderr, flush=True)
