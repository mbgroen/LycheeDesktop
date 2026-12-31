"""Runs inside the fence: starts goose, and brings its requests to the gate.

There is no network in the fence, and goose speaks only HTTP to an address. So this listens
on this fence's own 127.0.0.1 and passes every connection on to the socket of the gate.

    relay.py <port> <socket> <command…>

goose also starts it for every extension, which runs outside (extensions.py). Then it only passes
on what goose says:

    relay.py pipe <socket>
"""
import os
import socket
import subprocess
import sys
import threading


def carry(source, target):
    try:
        while data := source.recv(65536):
            target.sendall(data)
    except OSError:
        pass
    try:
        target.shutdown(socket.SHUT_WR)
    except OSError:
        pass


def connect(inside, path):
    with inside, socket.socket(socket.AF_UNIX) as gate:
        try:
            gate.connect(path)
        except OSError:
            return
        back = threading.Thread(target=carry, args=(gate, inside), daemon=True)
        back.start()
        carry(inside, gate)
        back.join()


def listen(server, path):
    while True:
        inside, _ = server.accept()
        threading.Thread(target=connect, args=(inside, path), daemon=True).start()


def pipe(path):
    with socket.socket(socket.AF_UNIX) as there:
        there.connect(path)

        def back():
            while data := there.recv(65536):
                while data:
                    data = data[os.write(1, data):]
            os._exit(0)                                # the extension ended
        threading.Thread(target=back, daemon=True).start()
        while data := os.read(0, 65536):
            there.sendall(data)


def main():
    if sys.argv[1] == "pipe":
        return pipe(sys.argv[2])
    port, path, command = int(sys.argv[1]), sys.argv[2], sys.argv[3:]
    server = socket.create_server(("127.0.0.1", port))
    threading.Thread(target=listen, args=(server, path), daemon=True).start()
    sys.exit(subprocess.call(command))


if __name__ == "__main__":
    main()
