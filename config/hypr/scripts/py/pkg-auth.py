#!/usr/bin/env python3
"""
pkg-auth.py — Encrypted credential helper and SUDO_ASKPASS provider for Quickshell Package Updater.

Stores the user's sudo password encrypted at rest using PBKDF2-HMAC-SHA256 + SHA-256 CTR
+ HMAC-SHA256 verification bound to the local machine-id, UID, and username, in
~/.local/share/hyprconf/.secrets/updater.vault (0700 dir / 0600 file).
"""

from __future__ import annotations

import base64
import getpass
import hashlib
import hmac
import json
import os
import subprocess
import sys
from pathlib import Path

VAULT_DIR = Path.home() / ".local/share/hyprconf/.secrets"
VAULT_FILE = VAULT_DIR / "updater.vault"
PBKDF2_ITERATIONS = 200_000


def _machine_identity() -> bytes:
    """Build deterministic machine + user identity binding bytes."""
    machine_id = ""
    for candidate in (Path("/etc/machine-id"), Path("/var/lib/dbus/machine-id")):
        try:
            if candidate.exists():
                machine_id = candidate.read_text(encoding="utf-8").strip()
                if machine_id:
                    break
        except Exception:
            pass
    if not machine_id:
        machine_id = os.uname().nodename
    return f"{machine_id}:{os.getuid()}:{getpass.getuser()}:hyprconf-pkg-updater-v1".encode("utf-8")


def _derive_keys(salt: bytes) -> tuple[bytes, bytes]:
    """Derive 32-byte encryption key and 32-byte HMAC key."""
    material = hashlib.pbkdf2_hmac(
        "sha256",
        _machine_identity(),
        salt,
        PBKDF2_ITERATIONS,
        dklen=64,
    )
    return material[:32], material[32:]


def _xor_ctr(enc_key: bytes, nonce: bytes, data: bytes) -> bytes:
    """Apply SHA-256 counter-mode XOR keystream."""
    out = bytearray(len(data))
    pos = 0
    counter = 0
    while pos < len(data):
        block = hashlib.sha256(enc_key + nonce + counter.to_bytes(4, "big")).digest()
        take = min(len(block), len(data) - pos)
        for i in range(take):
            out[pos + i] = data[pos + i] ^ block[i]
        pos += take
        counter += 1
    return bytes(out)


def encrypt_password(password: str) -> dict:
    """Seal UTF-8 password into an authenticated JSON payload."""
    salt = os.urandom(16)
    nonce = os.urandom(16)
    enc_key, mac_key = _derive_keys(salt)
    ct = _xor_ctr(enc_key, nonce, password.encode("utf-8"))
    tag = hmac.new(mac_key, salt + nonce + ct, "sha256").hexdigest()
    return {
        "v": 1,
        "salt": base64.b64encode(salt).decode("ascii"),
        "nonce": base64.b64encode(nonce).decode("ascii"),
        "ct": base64.b64encode(ct).decode("ascii"),
        "mac": tag,
    }


def decrypt_password(payload: dict) -> str | None:
    """Verify HMAC integrity and decrypt stored password."""
    try:
        if int(payload.get("v", 0)) != 1:
            return None
        salt = base64.b64decode(payload["salt"])
        nonce = base64.b64decode(payload["nonce"])
        ct = base64.b64decode(payload["ct"])
        expected_mac = str(payload["mac"])
        enc_key, mac_key = _derive_keys(salt)
        actual_mac = hmac.new(mac_key, salt + nonce + ct, "sha256").hexdigest()
        if not hmac.compare_digest(actual_mac, expected_mac):
            return None
        pt = _xor_ctr(enc_key, nonce, ct)
        return pt.decode("utf-8")
    except Exception:
        return None


def load_stored_password() -> str | None:
    """Read and decrypt the stored updater password if present and valid."""
    if not VAULT_FILE.exists():
        return None
    try:
        payload = json.loads(VAULT_FILE.read_text(encoding="utf-8"))
        if isinstance(payload, dict):
            return decrypt_password(payload)
    except Exception:
        pass
    return None


def save_stored_password(password: str) -> None:
    """Persist encrypted password atomically with 0700 dir / 0600 file permissions."""
    VAULT_DIR.mkdir(parents=True, exist_ok=True)
    os.chmod(VAULT_DIR, 0o700)
    payload = encrypt_password(password)
    tmp_path = VAULT_DIR / ".updater.vault.tmp"
    fd = os.open(tmp_path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            fh.write(json.dumps(payload))
    except Exception:
        try:
            tmp_path.unlink(missing_ok=True)
        except Exception:
            pass
        raise
    os.replace(tmp_path, VAULT_FILE)
    os.chmod(VAULT_FILE, 0o600)


def clear_stored_password() -> None:
    """Remove stored credential vault safely."""
    try:
        VAULT_FILE.unlink(missing_ok=True)
    except Exception:
        pass


def verify_sudo_password(password: str) -> bool:
    """Validate password live using `sudo -S -k -v` without touching timestamp."""
    if not password:
        return False
    try:
        res = subprocess.run(
            ["sudo", "-S", "-k", "-v"],
            input=(password + "\n").encode("utf-8"),
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=10.0,
            check=False,
        )
        return res.returncode == 0
    except Exception:
        return False


def read_password_stdin() -> str:
    """Read a single password line cleanly without blocking for EOF."""
    line = sys.stdin.readline()
    return line.rstrip("\r\n")


def cmd_askpass() -> int:
    """Output decrypted password once for `SUDO_ASKPASS`."""
    pw = load_stored_password()
    if not pw:
        return 1
    sys.stdout.write(pw + "\n")
    sys.stdout.flush()
    return 0


def main() -> int:
    args = sys.argv[1:]

    # When invoked directly by `sudo -A` with prompt text (e.g. "[sudo] password for user:")
    if not args or args[0] == "--askpass" or not args[0].startswith("--"):
        return cmd_askpass()

    flag = args[0]
    if flag == "--status":
        print(json.dumps({"stored": load_stored_password() is not None}))
        return 0
    if flag == "--has-stored":
        return 0 if load_stored_password() is not None else 1
    if flag == "--verify-and-store":
        pw = read_password_stdin()
        if not verify_sudo_password(pw):
            print("INVALID")
            return 2
        save_stored_password(pw)
        print("STORED")
        return 0
    if flag == "--verify-only":
        pw = read_password_stdin()
        if not verify_sudo_password(pw):
            print("INVALID")
            return 2
        print("OK")
        return 0
    if flag == "--clear":
        clear_stored_password()
        print("CLEARED")
        return 0

    sys.stderr.write(f"Unknown option: {flag}\n")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
