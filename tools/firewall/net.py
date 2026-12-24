"""The network side of tools/firewall-test.sh, run in its two containers:

    net.py probe HOST 22 5900 5353/udp …   one line per port, over IPv4 and IPv6:
                                           "22 open open", or refused, or dropped
    net.py answer                          a server on the computer: TCP 5900 and 8080, UDP 5353, 6001 and 9999
    net.py ask                             asks everybody on the network (SSDP) and prints the answer
    net.py helper                          the other computer: answers "ask" from another port, and
                                           is a server on TCP 7777 that speaks when /tmp/speak is there
    net.py idle HOST                       connects to 7777, and waits for what the other side says
"""
import os
import socket
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor

GROUP = ("239.255.255.250", 1900)


def tcp(family, port):
    s = socket.socket(family, socket.SOCK_STREAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if family == socket.AF_INET6:
        s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 1)
    s.bind(("", port))
    s.listen()
    return s


def udp(family, port):
    s = socket.socket(family, socket.SOCK_DGRAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if family == socket.AF_INET6:
        s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 1)
    s.bind(("", port))
    return s


def background(work, *args):
    threading.Thread(target=work, args=args, daemon=True).start()


def probe(host, port, family):
    number, _, kind = port.partition("/")
    address = socket.getaddrinfo(host, int(number), family)[0][4]
    s = socket.socket(family, socket.SOCK_DGRAM if kind else socket.SOCK_STREAM)
    s.settimeout(1.5)
    try:
        s.connect(address)
        if kind:
            s.send(b"hello")
            s.recv(100)
        return "open"
    except ConnectionRefusedError:
        return "refused"
    except OSError:
        return "dropped"
    finally:
        s.close()


def main(word, *args):
    v4, v6 = socket.AF_INET, socket.AF_INET6
    if word == "probe":
        host, *ports = args
        with ThreadPoolExecutor(32) as pool:
            found = [(p, pool.submit(probe, host, p, v4), pool.submit(probe, host, p, v6)) for p in ports]
            for p, four, six in found:
                print(p, four.result(), six.result())
    elif word == "answer":
        def accept(s):
            while True:
                s.accept()[0].close()

        def echo(s):
            while True:
                data, who = s.recvfrom(100)
                s.sendto(data, who)
        for family in (v4, v6):
            for port in (5900, 8080):
                background(accept, tcp(family, port))
            for port in (5353, 6001, 9999):
                background(echo, udp(family, port))
        time.sleep(3600)
    elif word == "ask":
        s = socket.socket(v4, socket.SOCK_DGRAM)
        s.settimeout(3)
        s.sendto(b"who is there?", GROUP)
        try:
            print(s.recv(100).decode())
        except OSError:
            print("nothing")
    elif word == "helper":
        def answer():
            s = udp(v4, GROUP[1])
            s.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, socket.inet_aton(GROUP[0]) + socket.inet_aton("0.0.0.0"))
            while True:
                _, who = s.recvfrom(100)
                socket.socket(v4, socket.SOCK_DGRAM).sendto(b"me", who)
        background(answer)
        s = tcp(v4, 7777)

        def speak(c):
            while not os.path.exists("/tmp/speak"):
                time.sleep(0.1)
            c.sendall(b"hello\n")
            time.sleep(60)
        while True:
            background(speak, s.accept()[0])
    elif word == "idle":
        s = socket.create_connection((args[0], 7777), 5)
        print("connected", flush=True)
        s.settimeout(50)
        print(s.recv(100).decode().strip(), flush=True)


main(*sys.argv[1:])
