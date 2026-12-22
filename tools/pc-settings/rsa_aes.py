"""The encrypted login of VNC with a name and a password (RSA-AES, type 129: "RA2_256"), as
RealVNC Viewer, TigerVNC and Phosphor use it. Only for viewer.py. The key of the server is
not checked: this only talks to this computer itself. Needs openssl."""
import ctypes
import ctypes.util
import hashlib
import os
import re
import struct
import subprocess
import tempfile

crypto = ctypes.CDLL(ctypes.util.find_library("crypto"))
for function in ("CMAC_CTX_new", "EVP_CIPHER_CTX_new", "EVP_aes_256_cbc", "EVP_aes_256_ctr"):
    getattr(crypto, function).restype = ctypes.c_void_p
P, N = ctypes.c_void_p, ctypes.c_size_t
crypto.CMAC_Init.argtypes = [P, ctypes.c_char_p, N, P, P]
crypto.CMAC_Update.argtypes = [P, ctypes.c_char_p, N]
crypto.CMAC_Final.argtypes = [P, ctypes.c_char_p, P]
crypto.CMAC_CTX_free.argtypes = crypto.EVP_CIPHER_CTX_free.argtypes = [P]
crypto.EVP_EncryptInit_ex.argtypes = [P, P, P, ctypes.c_char_p, ctypes.c_char_p]
crypto.EVP_EncryptUpdate.argtypes = [P, ctypes.c_char_p, P, ctypes.c_char_p, ctypes.c_int]


class Channel:
    """AES-EAX in one direction; the number of the message is the nonce."""

    def __init__(self, key):
        self.key, self.count = key, 0

    def mac(self, kind, data):
        context, out = crypto.CMAC_CTX_new(), ctypes.create_string_buffer(16)
        crypto.CMAC_Init(context, self.key, 32, crypto.EVP_aes_256_cbc(), None)
        crypto.CMAC_Update(context, bytes(15) + bytes([kind]) + data, 16 + len(data))
        crypto.CMAC_Final(context, out, None)
        crypto.CMAC_CTX_free(context)
        return out.raw

    def code(self, header, data, seal):
        """(the data, sealed or opened; its tag)"""
        nonce = self.mac(0, self.count.to_bytes(16, "little"))
        self.count += 1
        context, out, size = crypto.EVP_CIPHER_CTX_new(), ctypes.create_string_buffer(len(data) + 16), ctypes.c_int()
        crypto.EVP_EncryptInit_ex(context, crypto.EVP_aes_256_ctr(), None, self.key, nonce)
        crypto.EVP_EncryptUpdate(context, out, ctypes.byref(size), data, len(data))
        crypto.EVP_CIPHER_CTX_free(context)
        done = out.raw[:len(data)]
        parts = nonce, self.mac(1, header), self.mac(2, done if seal else data)
        return done, bytes(a ^ b ^ c for a, b, c in zip(*parts))


class Encrypted:
    """Looks like a socket; the login first, then everything goes through it."""

    def __init__(self, plain):
        self.plain, self.raw, self.text = plain, b"", b""

    def settimeout(self, seconds):
        self.plain.settimeout(seconds)

    def _need(self, count):
        while len(self.raw) < count:        # (after a timeout what was read stays)
            more = self.plain.recv(1 << 20)
            if not more:
                return False
            self.raw += more
        return True

    def _take(self, count):
        if not self._need(count):
            raise ConnectionError("closed while logging in")
        data, self.raw = self.raw[:count], self.raw[count:]
        return data

    def login(self, name, password):
        size = struct.unpack(">I", head := self._take(4))[0]
        width = (size + 7) // 8
        server = head + self._take(2 * width)
        n, e = (int.from_bytes(server[4 + i * width:4 + (i + 1) * width], "big") for i in (0, 1))
        with tempfile.NamedTemporaryFile() as key:
            subprocess.run(["openssl", "genrsa", "-out", key.name, str(size)], check=True, capture_output=True)
            own = subprocess.run(["openssl", "rsa", "-in", key.name, "-noout", "-modulus"], check=True,
                                 capture_output=True, text=True).stdout
            client = head + bytes.fromhex(re.search("=([0-9A-F]+)", own)[1]) + (65537).to_bytes(width, "big")
            mine = os.urandom(32)
            padding = bytes(b % 255 + 1 for b in os.urandom(width - 35))
            sealed = pow(int.from_bytes(b"\0\2" + padding + b"\0" + mine, "big"), e, n).to_bytes(width, "big")
            self.plain.sendall(client + struct.pack(">H", width) + sealed)
            theirs = subprocess.run(["openssl", "pkeyutl", "-decrypt", "-inkey", key.name], check=True, capture_output=True,
                                    input=self._take(struct.unpack(">H", self._take(2))[0])).stdout
        self.incoming = Channel(hashlib.sha256(mine + theirs).digest())
        self.outgoing = Channel(hashlib.sha256(theirs + mine).digest())
        self.sendall(hashlib.sha256(client + server).digest())
        if self._exact(32) != hashlib.sha256(server + client).digest():
            raise ConnectionError("the keys do not match")
        self._exact(1)
        self.sendall(bytes([len(name)]) + name + bytes([len(password)]) + password)

    def _exact(self, count):
        data = b""
        while len(data) < count:
            more = self.recv(count - len(data))
            if not more:
                raise ConnectionError("closed while logging in")
            data += more
        return data

    def sendall(self, data):
        header = struct.pack(">H", len(data))
        sealed, tag = self.outgoing.code(header, data, True)
        self.plain.sendall(header + sealed + tag)

    def recv(self, count):
        while not self.text:
            if not self._need(2):
                return b""
            length = struct.unpack(">H", self.raw[:2])[0]
            if not self._need(length + 18):
                return b""
            message, self.raw = self.raw[:length + 18], self.raw[length + 18:]
            self.text, tag = self.incoming.code(message[:2], message[2:-16], False)
            if tag != message[-16:]:
                raise ConnectionError("a message was changed on the way")
        data, self.text = self.text[:count], self.text[count:]
        return data
