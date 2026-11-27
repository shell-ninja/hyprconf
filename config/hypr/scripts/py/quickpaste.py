#!/usr/bin/env python3
"""Quick Paste backend: cursor capture, unlimited categorized history, and 1-click auto-paste."""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import time
import urllib.parse
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import clipboard  # noqa: E402

CACHE_DIR = Path.home() / ".local/share/hyprconf/.cache"
STATE_FILE = CACHE_DIR / "quickpaste_state.json"
TARGET_FILE = CACHE_DIR / "quickpaste_target.json"

BINARY_RE = re.compile(r"^\[\[\s*binary data\s*(.*?)\s*\]\]$", re.IGNORECASE)
URL_SCHEME_RE = re.compile(r"^(https?|ftp|file|ssh|git|magnet)://\S+$", re.IGNORECASE)
MAILTO_RE = re.compile(r"^mailto:[^\s@]+@[^\s@]+\.[^\s@]+$", re.IGNORECASE)
WWW_URL_RE = re.compile(r"^www\.[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+(:\d+)?(/\S*)?$", re.IGNORECASE)
LOCALHOST_URL_RE = re.compile(r"^localhost(:\d+)?(/\S*)?$", re.IGNORECASE)
BARE_DOMAIN_RE = re.compile(
    r"^(?:[a-zA-Z0-9-]+\.)+(?:com|org|net|io|dev|app|ai|co|edu|gov|me|gg|tv|sh|xyz|info|uk|de|jp|fr|br|ca|in|ru|bd)(?::\d+)?(?:/\S*)?$",
    re.IGNORECASE,
)
COLOR_RE = re.compile(
    r"^(?:#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})|(?:rgba?|hsla?)\([^)]+\))$",
    re.IGNORECASE,
)
NUMBER_RE = re.compile(
    r"^(?:0[xX][0-9a-fA-F]+|[+\-$€£¥৳₹]?\s*(?:\d+(?:[,._:\-/ ]\d+)*|\d+\.\d+)(?:[eE][+\-]?\d+)?%?)$"
)
EMAIL_RE = re.compile(r"^[^\s@]+@[^\s@]+\.[^\s@]{2,}$")
PATH_RE = re.compile(r"^(?:~?/[^\s]*|~/|\./[^\s]+|\.\./[^\s]+|[A-Za-z]:\\[^\s]+)$")

CODE_RE = re.compile(
    r"^(?:#!/|def\s+\w+\s*\(|async\s+def\s+\w+\s*\(|class\s+\w+[\s(:{]|function\s+\w*\s*\(|(?:const|let|var)\s+[a-zA-Z_$][\w$]*\s*=|from\s+[.\w]+\s+import\s+|import\s+(?:[\w{*]|\w+\s+from)|sudo\s+\S+|systemctl\s+\S+|hyprctl\s+\S+|pacman\s+-|export\s+\w+=)"
)

TERMINAL_CLASSES = {
    "kitty",
    "alacritty",
    "foot",
    "footclient",
    "wezterm",
    "org.wezterm.wezterm",
    "ghostty",
    "com.mitchellh.ghostty",
    "konsole",
    "org.kde.konsole",
    "gnome-terminal",
    "org.gnome.Terminal",
    "xfce4-terminal",
    "tilix",
    "terminator",
    "st",
    "st-256color",
    "urxvt",
    "rio",
}


def atomic_write_json(path: Path, payload: dict) -> None:
    """Write JSON atomically so readers never observe partial state."""
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(payload, ensure_ascii=False), encoding="utf-8")
    tmp.replace(path)


def run_cmd_raw(args: list[str], timeout: float = 1.5) -> str:
    """Execute a short command and return stripped stdout, or empty string on error."""
    try:
        res = subprocess.run(
            args,
            capture_output=True,
            text=True,
            timeout=timeout,
            check=False,
        )
        return res.stdout.strip()
    except Exception:
        return ""


def parse_cursor_pos(raw: str) -> tuple[float, float]:
    """Parse `hyprctl cursorpos` output (`X, Y`)."""
    parts = raw.replace(",", " ").split()
    if len(parts) >= 2:
        try:
            return float(parts[0]), float(parts[1])
        except ValueError:
            pass
    return 0.0, 0.0


def monitor_logical_rect(mon: dict) -> tuple[float, float, float, float]:
    """Return `(x, y, logical_w, logical_h)` accounting for scale and rotation."""
    x = float(mon.get("x", 0))
    y = float(mon.get("y", 0))
    scale = float(mon.get("scale", 1.0) or 1.0)
    w = float(mon.get("width", 1920)) / scale
    h = float(mon.get("height", 1080)) / scale
    if int(mon.get("transform", 0)) % 2 == 1:
        w, h = h, w
    return x, y, w, h


def pick_monitor(monitors: list[dict], cx: float, cy: float) -> dict:
    """Select the monitor containing `(cx, cy)`, falling back to the focused monitor."""
    for mon in monitors:
        mx, my, mw, mh = monitor_logical_rect(mon)
        if mx <= cx < mx + mw and my <= cy < my + mh:
            return mon
    for mon in monitors:
        if mon.get("focused"):
            return mon
    return monitors[0] if monitors else {}


def find_fallback_target() -> dict[str, str]:
    """Return the most recently focused non-Quickshell client window."""
    raw = run_cmd_raw(["hyprctl", "clients", "-j"])
    if not raw:
        return {"address": "", "class": ""}
    try:
        clients = json.loads(raw)
    except Exception:
        return {"address": "", "class": ""}

    candidates = [
        c
        for c in clients
        if c.get("address")
        and "quickshell" not in (c.get("class") or "").lower()
        and int(c.get("focusHistoryID", -1)) >= 0
    ]
    if not candidates:
        return {"address": "", "class": ""}
    candidates.sort(key=lambda c: int(c.get("focusHistoryID", 9999)))
    top = candidates[0]
    return {
        "address": str(top.get("address", "")),
        "class": str(top.get("class", "")),
    }


def extract_url_host(text: str) -> str:
    """Extract readable domain/host for URL entries."""
    candidate = text.strip()
    if candidate.lower().startswith("www.") or BARE_DOMAIN_RE.match(candidate) or LOCALHOST_URL_RE.match(candidate):
        if "://" not in candidate:
            candidate = "https://" + candidate
    if candidate.lower().startswith("mailto:"):
        return candidate.split("@", 1)[-1]
    try:
        parsed = urllib.parse.urlparse(candidate)
        host = parsed.netloc or ""
        if host.lower().startswith("www."):
            host = host[4:]
        return host
    except Exception:
        return ""


def _is_emoji_codepoint(cp: int) -> bool:
    """Return True if Unicode codepoint is an emoji or common symbol pictograph."""
    return (
        0x1F300 <= cp <= 0x1FAFF
        or 0x2600 <= cp <= 0x27BF
        or 0x1F1E6 <= cp <= 0x1F1FF
        or 0x2300 <= cp <= 0x23FF
        or 0x2B00 <= cp <= 0x2BFF
        or cp in (0x203C, 0x2049, 0x2122, 0x2139, 0x2194, 0x2195, 0x21A9, 0x21AA, 0x24C2, 0x25AA, 0x25AB, 0x25B6, 0x25C0, 0x25FB, 0x25FC, 0x25FD, 0x25FE, 0x3030, 0x303D, 0x3297, 0x3299)
    )


def _is_emoji_modifier(cp: int) -> bool:
    """Return True if codepoint is ZWJ, variation selector, or keycap mark."""
    return cp in (0x200D, 0xFE0E, 0xFE0F, 0x20E3) or (0x1F3FB <= cp <= 0x1F3FF)


def is_pure_emoji(text: str) -> bool:
    """Check whether `text` consists exclusively of emojis, joiners, and whitespace."""
    if not text or len(text) > 96:
        return False
    has_emoji = False
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        cp = ord(ch)
        if ch.isspace():
            i += 1
            continue
        # Keycap sequence like 1️⃣, #️⃣, *️⃣
        if ch in "0123456789#*" and (
            (i + 1 < n and ord(text[i + 1]) == 0x20E3)
            or (i + 2 < n and ord(text[i + 1]) == 0xFE0F and ord(text[i + 2]) == 0x20E3)
        ):
            has_emoji = True
            i += 3 if (i + 1 < n and ord(text[i + 1]) == 0xFE0F) else 2
            continue
        if _is_emoji_codepoint(cp):
            has_emoji = True
            i += 1
            continue
        if _is_emoji_modifier(cp):
            i += 1
            continue
        return False
    return has_emoji


def classify_entry(cleaned: str) -> tuple[str, str, str]:
    """Classify a clipboard preview into `(category, kind, host)`."""
    if URL_SCHEME_RE.match(cleaned) or MAILTO_RE.match(cleaned) or WWW_URL_RE.match(cleaned) or LOCALHOST_URL_RE.match(cleaned) or BARE_DOMAIN_RE.match(cleaned):
        return "links", "url", extract_url_host(cleaned)

    if is_pure_emoji(cleaned):
        return "emojis", "emoji", ""

    if COLOR_RE.match(cleaned):
        return "others", "color", ""

    if NUMBER_RE.match(cleaned) and any(ch.isdigit() for ch in cleaned):
        return "numbers", "number", ""

    if EMAIL_RE.match(cleaned):
        return "others", "email", ""

    if PATH_RE.match(cleaned):
        return "others", "path", ""

    if (
        (cleaned.startswith("{") and cleaned.endswith("}"))
        or (cleaned.startswith("[") and cleaned.endswith("]"))
        or (cleaned.startswith("<") and cleaned.endswith(">") and len(cleaned) > 3)
        or CODE_RE.match(cleaned)
        or "=>" in cleaned
        or " | " in cleaned
    ):
        return "others", "code", ""

    return "texts", "text", ""


def format_binary_entry(clip_id: str, raw_line: str, details: str) -> dict:
    """Build display metadata for binary/image cliphist entries under `others`."""
    tokens = details.split()
    size_str = ""
    fmt_str = ""
    dims_str = ""
    mime = ""

    i = 0
    while i < len(tokens):
        tok = tokens[i]
        if i + 1 < len(tokens) and tokens[i + 1] in ("B", "KiB", "MiB", "GiB", "KB", "MB"):
            size_str = f"{tok} {tokens[i + 1]}"
            i += 2
            continue
        low = tok.lower()
        if low in ("png", "jpg", "jpeg", "webp", "gif", "bmp", "tiff", "svg", "avif"):
            fmt_str = low.upper()
            mime = "image/jpeg" if low in ("jpg", "jpeg") else ("image/svg+xml" if low == "svg" else f"image/{low}")
        elif re.match(r"^\d+x\d+$", low):
            dims_str = low.replace("x", "×")
        i += 1

    parts = []
    if fmt_str:
        parts.append(f"Image · {fmt_str}")
    else:
        parts.append("Binary item")
    if dims_str:
        parts.append(dims_str)
    if size_str:
        parts.append(f"({size_str})")

    return {
        "id": clip_id,
        "raw": raw_line,
        "preview": " ".join(parts),
        "category": "others",
        "kind": "binary",
        "host": size_str or "binary",
        "mime": mime,
        "isBinary": True,
    }


def get_all_history(raw_cliphist: str) -> list[dict]:
    """Parse ALL `cliphist list` entries and categorize into texts, links, numbers, emojis, others."""
    items: list[dict] = []
    for line in raw_cliphist.splitlines():
        if not line or "\t" not in line:
            continue
        clip_id, preview = line.split("\t", 1)
        cleaned = preview.strip()
        if not cleaned:
            continue

        bin_match = BINARY_RE.match(cleaned)
        if bin_match:
            items.append(format_binary_entry(clip_id, line, bin_match.group(1)))
            continue

        category, kind, host = classify_entry(cleaned)
        items.append(
            {
                "id": clip_id,
                "raw": line,
                "preview": cleaned,
                "category": category,
                "kind": kind,
                "host": host,
                "mime": "",
                "isBinary": False,
            }
        )
    return items


def _count_categories(items: list[dict]) -> dict[str, int]:
    """Count items per Quick Paste category."""
    counts = {"all": len(items), "texts": 0, "links": 0, "numbers": 0, "emojis": 0, "others": 0}
    for item in items:
        cat = item.get("category", "others")
        if cat in counts:
            counts[cat] += 1
    return counts


def _update_cached_items(items: list[dict]) -> None:
    """Persist updated items and counts into existing `STATE_FILE` when present."""
    if not STATE_FILE.exists():
        return
    try:
        existing = json.loads(STATE_FILE.read_text(encoding="utf-8"))
        existing["items"] = items
        existing["counts"] = _count_categories(items)
        existing["timestamp"] = time.time()
        atomic_write_json(STATE_FILE, existing)
    except Exception:
        pass


def build_state_payload(
    cx: float,
    cy: float,
    mx: float,
    my: float,
    mw: float,
    mh: float,
    reserved: list,
    screen_name: str,
    target: dict[str, str],
    items: list[dict],
) -> dict:
    """Assemble serialized Quick Paste state with category counts."""
    return {
        "timestamp": time.time(),
        "cursorX": cx,
        "cursorY": cy,
        "localX": cx - mx,
        "localY": cy - my,
        "screenName": screen_name,
        "monWidth": mw,
        "monHeight": mh,
        "reserved": [float(v) for v in reserved[:4]],
        "targetClass": target.get("class", ""),
        "counts": _count_categories(items),
        "items": items,
    }


def prepare() -> None:
    """Capture cursor coordinates, monitor bounds, target window, and all categorized clips."""
    clipboard.ensure_daemon()

    procs = {
        "cursor": subprocess.Popen(
            ["hyprctl", "cursorpos"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True
        ),
        "monitors": subprocess.Popen(
            ["hyprctl", "monitors", "-j"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True
        ),
        "active": subprocess.Popen(
            ["hyprctl", "activewindow", "-j"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True
        ),
        "cliphist": subprocess.Popen(
            ["cliphist", "list"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True
        ),
    }

    outputs: dict[str, str] = {}
    for key, proc in procs.items():
        try:
            out, _ = proc.communicate(timeout=1.5)
            outputs[key] = out or ""
        except Exception:
            proc.kill()
            outputs[key] = ""

    cx, cy = parse_cursor_pos(outputs["cursor"])

    try:
        monitors = json.loads(outputs["monitors"]) if outputs["monitors"] else []
    except Exception:
        monitors = []

    mon = pick_monitor(monitors, cx, cy)
    mx, my, mw, mh = monitor_logical_rect(mon) if mon else (0.0, 0.0, 1920.0, 1080.0)
    reserved = mon.get("reserved", [0, 0, 0, 0]) if isinstance(mon.get("reserved"), list) else [0, 0, 0, 0]
    while len(reserved) < 4:
        reserved.append(0)

    target = {"address": "", "class": ""}
    try:
        active = json.loads(outputs["active"]) if outputs["active"] else {}
        cls = str(active.get("class") or "")
        addr = str(active.get("address") or "")
        if addr and "quickshell" not in cls.lower():
            target = {"address": addr, "class": cls}
    except Exception:
        pass

    if not target["address"]:
        target = find_fallback_target()

    items = get_all_history(outputs["cliphist"])
    atomic_write_json(TARGET_FILE, target)
    atomic_write_json(
        STATE_FILE,
        build_state_payload(
            cx=cx,
            cy=cy,
            mx=mx,
            my=my,
            mw=mw,
            mh=mh,
            reserved=reserved,
            screen_name=str(mon.get("name", "")),
            target=target,
            items=items,
        ),
    )


def delete_entry(raw_line: str) -> int:
    """Delete one cliphist entry and refresh the cached state JSON in-place."""
    try:
        subprocess.run(
            ["cliphist", "delete"],
            input=raw_line.encode("utf-8"),
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=1.5,
            check=False,
        )
    except Exception:
        return 1

    raw_list = run_cmd_raw(["cliphist", "list"], timeout=1.5)
    _update_cached_items(get_all_history(raw_list))
    return 0


def wipe_history() -> int:
    """Clear all cliphist entries and reset cached Quick Paste state."""
    try:
        subprocess.run(
            ["cliphist", "wipe"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=2.0,
            check=False,
        )
    except Exception:
        return 1

    _update_cached_items([])
    return 0


def load_target() -> dict[str, str]:
    """Read target window metadata saved during --prepare, with fallback lookup."""
    if TARGET_FILE.exists():
        try:
            data = json.loads(TARGET_FILE.read_text(encoding="utf-8"))
            if isinstance(data, dict) and data.get("address"):
                return {
                    "address": str(data.get("address", "")),
                    "class": str(data.get("class", "")),
                }
        except Exception:
            pass
    return find_fallback_target()


def set_wayland_clipboard(data: bytes, mime: str = "") -> None:
    """Populate Wayland clipboard (and primary selection for text) without hanging pipes."""
    commands = [["wl-copy", "--type", mime] if mime else ["wl-copy"]]
    if not mime:
        commands.append(["wl-copy", "--primary"])
    for args in commands:
        try:
            subprocess.run(
                args,
                input=data,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=1.5,
                check=False,
            )
        except Exception:
            pass


def paste_entry(raw_line: str, mime: str = "") -> int:
    """Decode cliphist entry, restore target focus, and inject paste shortcut."""
    try:
        res = subprocess.run(
            ["cliphist", "decode"],
            input=raw_line.encode("utf-8"),
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            timeout=2.0,
            check=True,
        )
        decoded = res.stdout
    except Exception:
        return 1

    if not decoded:
        return 1

    detected_mime = mime
    if not detected_mime:
        m = BINARY_RE.match(raw_line.split("\t", 1)[1].strip()) if "\t" in raw_line else None
        if m:
            info = format_binary_entry("", raw_line, m.group(1))
            detected_mime = info.get("mime", "")

    set_wayland_clipboard(decoded, detected_mime)

    target = load_target()
    addr = target.get("address", "")
    cls = target.get("class", "").lower()

    # Wait briefly so the overlay unmaps and releases keyboard focus.
    time.sleep(0.06)

    if addr:
        subprocess.run(
            ["hyprctl", "dispatch", f'hl.dsp.focus({{ window = "address:{addr}" }})'],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
        time.sleep(0.07)

    mods = "CTRL,SHIFT" if cls in TERMINAL_CLASSES else "CTRL"
    subprocess.run(
        ["hyprctl", "dispatch", f'hl.dsp.send_shortcut({{ mods = "{mods}", key = "v" }})'],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Hyprconf Quick Paste helper")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--prepare", action="store_true", help="Snapshot cursor and all categorized clipboard items")
    group.add_argument("--paste", metavar="RAW_LINE", help="Decode cliphist entry and paste into target window")
    group.add_argument("--delete", metavar="RAW_LINE", help="Delete one cliphist entry from history")
    group.add_argument("--wipe", action="store_true", help="Clear all cliphist clipboard history")
    args = parser.parse_args()

    if args.prepare:
        prepare()
        return 0
    if args.delete is not None:
        return delete_entry(args.delete)
    if args.wipe:
        return wipe_history()
    return paste_entry(args.paste)


if __name__ == "__main__":
    raise SystemExit(main())
