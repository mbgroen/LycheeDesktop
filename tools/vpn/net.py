"""The network side of tools/vpn-test.sh:

    net.py website       a server on TCP 8000 that says the address its visitor comes from
    net.py visit         visits it over IPv4 and IPv6: "10.9.0.2 fd99::2", or "none" when that
                         is impossible at once, or "lost" when nothing comes back
    net.py who           which DNS server answers: "home", "vpn" or "none"
"""
import socket
import sys


def visit(family, address):
    s = socket.socket(family, socket.SOCK_STREAM)
    s.settimeout(2)
    try:
        s.connect((address, 8000))
        return s.recv(100).decode()
    except TimeoutError:
        return "lost"
    except OSError:
        return "none"


if sys.argv[1] == "website":
    server = socket.create_server(("::", 8000), family=socket.AF_INET6, dualstack_ipv6=True)
    while True:
        s, who = server.accept()
        s.sendall(who[0].removeprefix("::ffff:").encode())
        s.close()
elif sys.argv[1] == "visit":
    print(visit(socket.AF_INET, "203.0.113.1"), visit(socket.AF_INET6, "2001:db8:1::1"))
else:
    try:
        print({"192.0.2.10": "home", "192.0.2.20": "vpn"}[socket.gethostbyname("who.test")])
    except OSError:
        print("none")
