#!/usr/bin/env python3
"""
check-update-info.py — Fast, rate-limit immune update and changelog discovery for Hyprconf.
Outputs structured JSON consumed by Settings Studio (UpdateSection.qml) and CLI tools.
"""

import urllib.request
import json
import subprocess
import re
import sys
import os
from pathlib import Path

HOME = Path.home()
REPO_URL = "https://github.com/shell-ninja/hyprconf"
RAW_BASE = "https://raw.githubusercontent.com/shell-ninja/hyprconf/main"

def get_local_version() -> str:
    candidates = [
        HOME / ".hyprconf" / ".version",
        HOME / ".local" / "share" / "hyprconf" / ".version",
        Path("/main/Code/shell-ninja/hyprconf-qs/.version")
    ]
    for c in candidates:
        if c.is_file():
            try:
                v = c.read_text(encoding="utf-8").strip()
                if v:
                    return v
            except Exception:
                pass
    return "v1.0.2"

def parse_semver(v: str) -> tuple:
    if not v:
        return ()
    v = v.lstrip("vV").strip()
    parts = re.split(r"[-+.]", v)
    nums = []
    for p in parts:
        try:
            nums.append(int(p))
        except ValueError:
            nums.append(0)
    return tuple(nums)

def fetch_remote_info(local_ver: str) -> dict:
    remote_ver = None
    release_name = ""
    release_body = ""
    published_at = ""

    # 1. Attempt raw .version from GitHub main branch (Instant & immune to 60 req/hr rate limits)
    try:
        req = urllib.request.Request(
            f"{RAW_BASE}/.version",
            headers={"User-Agent": "hyprconf-updater"}
        )
        with urllib.request.urlopen(req, timeout=5) as resp:
            txt = resp.read().decode("utf-8").strip()
            if txt and txt.startswith("v"):
                remote_ver = txt
    except Exception:
        pass

    # 2. Check git ls-remote tags (Git protocol over HTTPS, also rate-limit immune)
    try:
        res = subprocess.run(
            ["git", "ls-remote", "--tags", "--refs", f"{REPO_URL}.git"],
            capture_output=True, text=True, timeout=6
        )
        if res.returncode == 0 and res.stdout.strip():
            found = []
            for line in res.stdout.strip().splitlines():
                m = re.search(r"refs/tags/(v?[0-9].*)", line)
                if m:
                    found.append(m.group(1))
            if found:
                found.sort(key=parse_semver)
                if not remote_ver or parse_semver(found[-1]) > parse_semver(remote_ver):
                    remote_ver = found[-1]
    except Exception:
        pass

    # 3. Optional: Attempt GitHub Releases API for release date & body if under rate limit
    try:
        req = urllib.request.Request(
            "https://api.github.com/repos/shell-ninja/hyprconf/releases/latest",
            headers={"User-Agent": "hyprconf-updater", "Accept": "application/vnd.github.v3+json"}
        )
        with urllib.request.urlopen(req, timeout=5) as resp:
            data = json.loads(resp.read().decode("utf-8"))
            if isinstance(data, dict):
                tag = data.get("tag_name")
                if tag and (not remote_ver or parse_semver(tag) >= parse_semver(remote_ver)):
                    remote_ver = tag
                release_name = data.get("name", "")
                release_body = data.get("body", "")
                published_at = data.get("published_at", "")
    except Exception:
        pass

    # 4. Fetch release highlights from whatsnew.json
    #    - When a newer remote version is available: prefer remote whatsnew.json
    #    - When already up-to-date (local >= remote): prefer local whatsnew.json matching installed version
    features = []
    added_keybinds = []
    title = f"What's New in {remote_ver or local_ver}"
    subtitle = "Performance enhancements, updated obsidian aesthetics, and system refinements."
    keybinds_notice = ""

    def _apply_whatsnew_doc(doc, match_version=None):
        nonlocal title, subtitle, features, keybinds_notice, added_keybinds
        versions = doc.get("versions", [])
        if not versions:
            return False
        picked = versions[0]
        if match_version:
            norm_target = match_version.lstrip("qs-").lstrip("v").strip()
            for entry in versions:
                ev = str(entry.get("version", "")).lstrip("qs-").lstrip("v").strip()
                if ev == norm_target:
                    picked = entry
                    break
        title = picked.get("title", title)
        subtitle = picked.get("subtitle", subtitle)
        features = picked.get("features", [])
        keybinds_notice = picked.get("keybindsNotice", "")
        added_keybinds = picked.get("addedKeybinds", [])
        return bool(features or added_keybinds)

    final_remote = remote_ver or local_ver
    has_update = parse_semver(final_remote) > parse_semver(local_ver)

    def _load_local():
        for cand in (
            HOME / ".hyprconf" / "quickshell" / "welcome" / "whatsnew.json",
            Path("/main/Code/shell-ninja/hyprconf-qs/config/quickshell/welcome/whatsnew.json"),
        ):
            if cand.is_file():
                try:
                    if _apply_whatsnew_doc(json.loads(cand.read_text(encoding="utf-8")), local_ver):
                        return True
                except Exception:
                    pass
        return False

    def _load_remote():
        try:
            req = urllib.request.Request(
                f"{RAW_BASE}/config/quickshell/welcome/whatsnew.json",
                headers={"User-Agent": "hyprconf-updater"}
            )
            with urllib.request.urlopen(req, timeout=5) as resp:
                return _apply_whatsnew_doc(json.loads(resp.read().decode("utf-8")), final_remote)
        except Exception:
            return False

    if has_update:
        if not _load_remote():
            _load_local()
    else:
        if not _load_local():
            _load_remote()

    return {
        "status": "ok" if remote_ver else "fallback",
        "local": local_ver,
        "remote": final_remote,
        "has_update": bool(has_update),
        "release_name": release_name or final_remote,
        "published_at": published_at,
        "title": title,
        "subtitle": subtitle,
        "keybinds_notice": keybinds_notice,
        "added_keybinds": added_keybinds,
        "features": features
    }

def main():
    local_ver = get_local_version()
    if len(sys.argv) > 1 and sys.argv[1] == "--local-only":
        print(json.dumps({"local": local_ver}))
        return

    info = fetch_remote_info(local_ver)
    print(json.dumps(info, indent=2))

if __name__ == "__main__":
    main()
