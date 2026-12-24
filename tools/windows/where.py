"""Says where the windows of window.py are on a picture of grim (ppm on stdin), in words:
"red top left", "blue hidden". A window counts as half or quarter when it nearly fills it."""
import sys

data = sys.stdin.buffer.read()
head, size, _depth, pixels = data.split(b"\n", 3)
width, height = map(int, size.split())
STEP = 4
out = []
for name, colour in (("red", b"\xff\x00\x00"), ("blue", b"\x00\x00\xff")):
    xs, ys = [], []
    for y in range(0, height, STEP):
        row = pixels[y * width * 3:(y + 1) * width * 3]
        found = [x for x in range(0, width, STEP) if row[x * 3:x * 3 + 3] == colour]
        if found:
            ys.append(y)
            xs += (found[0], found[-1])
    if not xs:
        out.append(f"{name} hidden")
        continue
    if "-v" in sys.argv:
        print(name, min(xs), min(ys), max(xs), max(ys), file=sys.stderr)
    wide, high = (max(xs) - min(xs)) / width, (max(ys) - min(ys)) / height
    middle_x, middle_y = (max(xs) + min(xs)) / 2 / width, (max(ys) + min(ys)) / 2 / height
    across = "" if wide > 0.8 else ("left" if middle_x < 0.5 else "right") if 0.4 < wide < 0.55 else "loose"
    down = "" if high > 0.6 else ("top" if middle_y < 0.5 else "bottom") if 0.25 < high < 0.5 else "loose"
    out.append(f"{name} " + ("loose" if "loose" in (across, down) else " ".join(w for w in (down, across) if w) or "full"))
print(", ".join(out))
