"""What a USB camera lets you set (brightness, sharpness, zoom…), asked from the camera itself
through the kernel (V4L2). Works beside the live view, without root and without other programs.

    controls("/dev/video0")              [{key, kind, value, low, high, step, default, active}]
    set_control("/dev/video0", "zoom", 3)
"""
import fcntl
import os
import struct

# linux/v4l2-controls.h: the ones we show, in this order
IDS = {"brightness": 0x00980900, "contrast": 0x00980901, "saturation": 0x00980902, "sharpness": 0x0098091B,
       "zoom": 0x009A090D, "autofocus": 0x009A090C, "focus": 0x009A090A}
# linux/videodev2.h: struct v4l2_queryctrl is 68 bytes, struct v4l2_control 8
QUERYCTRL, G_CTRL, S_CTRL = 0xC0445624, 0xC008561B, 0xC008561C
QUERY = struct.Struct("=II32siiiiI8x")
CONTROL = struct.Struct("=Ii")
INTEGER, BOOLEAN = 1, 2
DISABLED, READ_ONLY, INACTIVE = 0x1, 0x4, 0x10


def _open(device):
    return os.open(device, os.O_RDWR | os.O_NONBLOCK | os.O_CLOEXEC)


def controls(device):
    """What this camera has of IDS; empty when it cannot be asked."""
    try:
        fd = _open(device)
    except OSError:
        return []
    found = []
    try:
        for key, number in IDS.items():
            try:
                answer = fcntl.ioctl(fd, QUERYCTRL, QUERY.pack(number, 0, b"", 0, 0, 0, 0, 0))
                _id, kind, _name, low, high, step, default, flags = QUERY.unpack(answer)
                if kind not in (INTEGER, BOOLEAN) or flags & (DISABLED | READ_ONLY) or high <= low:
                    continue
                _id, value = CONTROL.unpack(fcntl.ioctl(fd, G_CTRL, CONTROL.pack(number, 0)))
            except OSError:      # this camera does not have it
                continue
            found.append({"key": key, "kind": "switch" if kind == BOOLEAN else "slider", "value": value, "low": low,
                          "high": high, "step": max(1, step), "default": default, "active": not flags & INACTIVE})
    finally:
        os.close(fd)
    return found


def set_control(device, key, value):
    """True when the camera took it."""
    try:
        fd = _open(device)
    except OSError:
        return False
    try:
        fcntl.ioctl(fd, S_CTRL, CONTROL.pack(IDS[key], int(value)))
        return True
    except OSError:
        return False
    finally:
        os.close(fd)
