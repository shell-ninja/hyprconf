#!/usr/bin/env python3
"""Lightweight Hyprland cursor coordinate stream over persistent UNIX socket.

Connects directly to Hyprland's .socket.sock (0.1ms RTT, zero process forks),
adapts polling cadence between ~55Hz during active pointer motion and ~4.5Hz
when idle, and emits 'x y' lines only when the cursor position changes.
"""

import ctypes
import json
import os
import signal
import socket
import sys
import time

# Terminate cleanly if parent Quickshell process dies
try:
    libc = ctypes.CDLL("libc.so.6")
    libc.prctl(1, 15)  # PR_SET_PDEATHSIG = 1, SIGTERM = 15
except Exception:
    pass


def _handle_exit(*_args):
    sys.exit(0)


signal.signal(signal.SIGTERM, _handle_exit)
signal.signal(signal.SIGINT, _handle_exit)
signal.signal(signal.SIGHUP, _handle_exit)
signal.signal(signal.SIGPIPE, _handle_exit)


def find_socket_path() -> str:
    his = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", "")
    rt = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
    if his:
        candidate = f"{rt}/hypr/{his}/.socket.sock"
        if os.path.exists(candidate):
            return candidate
    hypr_dir = f"{rt}/hypr"
    if os.path.isdir(hypr_dir):
        for entry in sorted(os.listdir(hypr_dir)):
            candidate = os.path.join(hypr_dir, entry, ".socket.sock")
            if os.path.exists(candidate):
                return candidate
    return ""


def query_cursor(sock_path: str):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(0.5)
    try:
        s.connect(sock_path)
        s.sendall(b"j/cursorpos")
        chunks = []
        while True:
            chunk = s.recv(512)
            if not chunk:
                break
            chunks.append(chunk)
        data = json.loads(b"".join(chunks).decode("utf-8", errors="ignore"))
        return int(data["x"]), int(data["y"])
    finally:
        s.close()


def main():
    sock_path = ""
    last_x = None
    last_y = None
    last_move_ts = time.monotonic()

    while True:
        if not sock_path or not os.path.exists(sock_path):
            sock_path = find_socket_path()
            if not sock_path:
                time.sleep(1.0)
                continue

        try:
            x, y = query_cursor(sock_path)
            now = time.monotonic()
            if x != last_x or y != last_y:
                last_x, last_y = x, y
                last_move_ts = now
                sys.stdout.write(f"{x} {y}\n")
                sys.stdout.flush()
            idle_for = now - last_move_ts
            if idle_for < 0.15:
                time.sleep(0.018)
            elif idle_for < 0.70:
                time.sleep(0.080)
            else:
                time.sleep(0.220)
        except Exception:
            sock_path = ""
            time.sleep(0.5)


if __name__ == "__main__":
    main()
