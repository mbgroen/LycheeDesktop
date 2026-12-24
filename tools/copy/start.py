"""Starts the copy of tools/copy/pc.py in a virtual machine with nothing else in it: UEFI with
Secure Boot, and a list of systems that is empty, as in another computer. The copy says on the
serial port what it started from. Run by tools/copy-test.sh start.
"""
import re
import shutil
import subprocess
import sys

work = sys.argv[1]
root, boot = open(work + "/ids").read().split()
shutil.copy("/usr/share/OVMF/OVMF_VARS_4M.ms.fd", "/tmp/vars.fd")      # with the keys of Microsoft, as in a shop
p = subprocess.Popen(["qemu-system-x86_64", "-machine", "q35,smm=on", "-cpu", "max", "-smp", "4", "-accel", "tcg,thread=multi", "-m", "2048", "-display", "none",
                      "-no-reboot", "-nic", "none", "-serial", "stdio", "-global", "driver=cfi.pflash01,property=secure,value=on",
                      "-drive", "if=pflash,format=raw,unit=0,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.ms.fd",
                      "-drive", "if=pflash,format=raw,unit=1,file=/tmp/vars.fd",
                      "-drive", f"file={work}/same.img,format=raw,if=none,id=d,snapshot=on", "-device", "qemu-xhci", "-device", "usb-storage,drive=d"],
                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
try:
    said = p.communicate(timeout=420)[0].decode(errors="replace")
except subprocess.TimeoutExpired:
    p.kill()
    said = p.communicate()[0].decode(errors="replace")
found = re.search(r"LYCHEE-HELLO root (\S+) efi (\S+) swap (\S+) secure (\d) failed (\d+)", said)
if not found:
    print(said[-3000:])
    sys.exit("FAIL the copy does not start")
bad = 0
for what, got, wanted in (("the copy starts from itself", found[1], root), ("with its own EFI partition", found[2], boot),
                          ("and its own swap file", found[3], "/swapfile"), ("with Secure Boot on", found[4], "1"), ("no service failed", found[5], "0")):
    bad += got != wanted
    print("ok  " if got == wanted else "FAIL", what, "" if got == wanted else f"{got}, not {wanted}")
sys.exit(bool(bad))
