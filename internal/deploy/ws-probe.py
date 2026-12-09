#!/usr/bin/env python3
"""ws-probe.py — end-to-end test of the visitor terminal: open a WebSocket to ttyd,
trigger a session, send one command, read output. Proves the whole funnel:
site → door → tunnel → sandbox nginx → ttyd → session-shell → mint → shell.
Run INSIDE the honeypot sandbox (talks to 127.0.0.1:7681)."""
import base64
import os
import socket
import struct
import sys

HOST, PORT = "127.0.0.1", 7681
PATH = "/term/ws"


def ws_connect():
    s = socket.create_connection((HOST, PORT), timeout=10)
    key = base64.b64encode(os.urandom(16)).decode()
    req = (f"GET {PATH} HTTP/1.1\r\nHost: {HOST}:{PORT}\r\nUpgrade: websocket\r\n"
           f"Connection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n")
    s.sendall(req.encode())
    resp = b""
    while b"\r\n\r\n" not in resp:
        resp += s.recv(4096)
    status = resp.split(b"\r\n", 1)[0].decode()
    return s, status


def ws_send_text(s, text):
    payload = text.encode()
    header = bytearray([0x82])  # FIN + binary (ttyd reads input from binary frames)
    mask = os.urandom(4)
    ln = len(payload)
    if ln < 126:
        header.append(0x80 | ln)
    elif ln < 65536:
        header.append(0x80 | 126)
        header += struct.pack(">H", ln)
    else:
        header.append(0x80 | 127)
        header += struct.pack(">Q", ln)
    header += mask
    s.sendall(bytes(header) + bytes(b ^ mask[i % 4] for i, b in enumerate(payload)))


def ws_read_text(s, want_bytes=65536):
    out = b""
    try:
        while len(out) < want_bytes:
            hdr = s.recv(2)
            if len(hdr) < 2:
                break
            ln = hdr[1] & 0x7F
            if ln == 126:
                ln = struct.unpack(">H", s.recv(2))[0]
            elif ln == 127:
                ln = struct.unpack(">Q", s.recv(8))[0]
            data = b""
            while len(data) < ln:
                data += s.recv(min(65536, ln - len(data)))
            out += data
            if b"$ " in out or b"#" in out:
                break
    except socket.timeout:
        pass
    return out.decode("utf-8", "replace")


s, status = ws_connect()
print("handshake:", status)
if "101" not in status:
    sys.exit(1)
import time
time.sleep(4)                       # let the shell + mint settle
ws_send_text(s, "whoami && hostname && cat ~/projects/gateway-deploy/.env | head -1\r\n")
time.sleep(4)
out = ws_read_text(s)
print("output head:", out[:300].replace("\n", " | "))
seen = [tok for tok in out.split() if tok.startswith("redacted-cred")]
print("canary visible in session:", seen[:2] or "none in first output")
s.close()
print("PROBE OK")
