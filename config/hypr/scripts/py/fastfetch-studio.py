#!/usr/bin/env python3
"""
fastfetch-studio.py — Backend manager for Hyprconf Settings Fastfetch Studio.
Manages user presets (~/.local/share/fastfetch/presets), images, ASCII art,
active fastfetch selection, wallpaper-sync lock protection, and live ANSI preview.
"""

import html
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HOME = Path(os.environ.get("HOME", str(Path.home())))
FF_ROOT = HOME / ".local" / "share" / "fastfetch"
PRESETS_DIR = FF_ROOT / "presets"
IMAGES_DIR = FF_ROOT / "images"
ASCII_DIR = FF_ROOT / "ascii"
CONFIG_LINK = HOME / ".config" / "fastfetch" / "config.jsonc"
HYPRCONF_STATE = HOME / ".local" / "share" / "hyprconf"
CACHE_DIR = HYPRCONF_STATE / ".cache"
LOCKS_FILE = HYPRCONF_STATE / "fastfetch_locks.json"

IMAGE_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".svg", ".ico", ".icon"}

DEFAULT_TEMPLATE = """{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {
        "source": "arch",
        "padding": { "top": 1, "right": 2 }
    },
    "display": {
        "separator": "  ->  "
    },
    "modules": [
        "title",
        "separator",
        "os",
        "kernel",
        "uptime",
        "packages",
        "shell",
        "terminal",
        "wm",
        "cpu",
        "memory",
        "disk",
        "break",
        "colors"
    ]
}
"""


def ensure_dirs():
    PRESETS_DIR.mkdir(parents=True, exist_ok=True)
    IMAGES_DIR.mkdir(parents=True, exist_ok=True)
    ASCII_DIR.mkdir(parents=True, exist_ok=True)
    LOCKS_FILE.parent.mkdir(parents=True, exist_ok=True)


def safe_name(name: str, allow_ext: bool = False) -> str:
    base = Path(str(name).strip()).name
    if not allow_ext and base.endswith(".jsonc"):
        base = base[:-6]
    cleaned = re.sub(r"[^A-Za-z0-9._-]", "_", base).strip("._")
    return cleaned


def strip_jsonc(text: str) -> str:
    """Remove // line comments, /* */ block comments, and trailing commas outside JSON strings."""
    out = []
    n = len(text)
    i = 0
    in_str = False
    while i < n:
        ch = text[i]
        if in_str:
            out.append(ch)
            if ch == "\\" and i + 1 < n:
                out.append(text[i + 1])
                i += 2
                continue
            if ch == '"':
                in_str = False
            i += 1
            continue

        if ch == '"':
            in_str = True
            out.append(ch)
            i += 1
            continue

        if ch == "/" and i + 1 < n:
            nxt = text[i + 1]
            if nxt == "/":
                i += 2
                while i < n and text[i] not in ("\r", "\n"):
                    i += 1
                continue
            if nxt == "*":
                i += 2
                while i + 1 < n and not (text[i] == "*" and text[i + 1] == "/"):
                    if text[i] == "\n":
                        out.append("\n")
                    i += 1
                i += 2
                continue

        out.append(ch)
        i += 1

    no_comments = "".join(out)
    # Remove trailing commas before } or ] outside strings
    res = []
    m = len(no_comments)
    j = 0
    in_str = False
    while j < m:
        ch = no_comments[j]
        if in_str:
            res.append(ch)
            if ch == "\\" and j + 1 < m:
                res.append(no_comments[j + 1])
                j += 2
                continue
            if ch == '"':
                in_str = False
            j += 1
            continue
        if ch == '"':
            in_str = True
            res.append(ch)
            j += 1
            continue
        if ch == ",":
            k = j + 1
            while k < m and no_comments[k] in " \t\r\n":
                k += 1
            if k < m and no_comments[k] in ("}", "]"):
                j += 1
                continue
        res.append(ch)
        j += 1
    return "".join(res)


def parse_jsonc_file(path: Path):
    raw = path.read_text(encoding="utf-8", errors="replace")
    try:
        parsed = json.loads(strip_jsonc(raw))
        return raw, parsed, True, ""
    except Exception as e:
        return raw, None, False, str(e)


def read_locks() -> list:
    if not LOCKS_FILE.exists():
        return []
    try:
        data = json.loads(LOCKS_FILE.read_text(encoding="utf-8"))
        locked = data.get("locked", [])
        return sorted({str(x) for x in locked if x})
    except Exception:
        return []


def write_locks(locked: list):
    ensure_dirs()
    clean = sorted({str(x) for x in locked if x})
    LOCKS_FILE.write_text(json.dumps({"locked": clean}, indent=2) + "\n", encoding="utf-8")


def get_active_preset() -> str:
    ff_cache = CACHE_DIR / "ffconfig"
    if ff_cache.exists():
        val = ff_cache.read_text(encoding="utf-8", errors="replace").strip()
        if val.endswith(".jsonc"):
            val = val[:-6]
        if (PRESETS_DIR / f"{val}.jsonc").exists():
            return val
    if CONFIG_LINK.exists() or CONFIG_LINK.is_symlink():
        try:
            target = Path(os.path.realpath(CONFIG_LINK))
            if target.suffix == ".jsonc":
                return target.stem
        except Exception:
            pass
    presets = sorted(p.stem for p in PRESETS_DIR.glob("*.jsonc"))
    return presets[0] if presets else ""


def classify_logo(parsed: dict):
    if not isinstance(parsed, dict):
        return "unknown", "", ""
    logo = parsed.get("logo")
    if logo is None:
        return "distro", "auto", ""
    if isinstance(logo, str):
        src = logo
        ltype = ""
    elif isinstance(logo, dict):
        src = str(logo.get("source", ""))
        ltype = str(logo.get("type", ""))
    else:
        return "distro", "auto", ""

    if ltype == "none":
        return "none", "", "none"
    if "/fastfetch/images/" in src or any(src.lower().endswith(ext) for ext in IMAGE_EXTS):
        return "image", Path(src).name, ltype or "kitty"
    if "/fastfetch/ascii/" in src:
        return "ascii", Path(src).name, ltype or "file"
    if src:
        return "distro", src, ltype or "auto"
    return "distro", "auto", ltype or "auto"


def resolve_user_path(src: str) -> str:
    if not src:
        return ""
    if src.startswith("~/"):
        return str(HOME / src[2:])
    return os.path.expandvars(src)


def cmd_state():
    ensure_dirs()
    active = get_active_preset()
    locked = set(read_locks())

    presets = []
    for p in sorted(PRESETS_DIR.glob("*.jsonc"), key=lambda x: x.stem.lower()):
        _, parsed, valid, err = parse_jsonc_file(p)
        logo_mode, logo_label, logo_type = classify_logo(parsed)
        mod_count = len(parsed.get("modules", [])) if isinstance(parsed, dict) and isinstance(parsed.get("modules"), list) else 0
        presets.append({
            "name": p.stem,
            "path": str(p),
            "active": p.stem == active,
            "locked": p.stem in locked,
            "valid": valid,
            "error": err,
            "logo_mode": logo_mode,
            "logo_label": logo_label,
            "logo_type": logo_type,
            "module_count": mod_count,
        })

    images = []
    for img in sorted(IMAGES_DIR.iterdir(), key=lambda x: x.name.lower()):
        if img.is_file() and (img.suffix.lower() in IMAGE_EXTS or not img.suffix):
            images.append({
                "name": img.name,
                "path": str(img),
                "url": img.as_uri(),
                "size_kb": max(1, round(img.stat().st_size / 1024)),
            })

    ascii_files = []
    for af in sorted(ASCII_DIR.iterdir(), key=lambda x: x.name.lower()):
        if af.is_file():
            txt = af.read_text(encoding="utf-8", errors="replace")
            ascii_files.append({
                "name": af.name,
                "path": str(af),
                "lines": len(txt.splitlines()),
                "preview": "\n".join(txt.splitlines()[:14]),
            })

    print(json.dumps({
        "active": active,
        "ff_root": str(FF_ROOT),
        "presets": presets,
        "images": images,
        "ascii": ascii_files,
        "locked": sorted(locked),
    }))


def cmd_get_preset(name: str):
    ensure_dirs()
    pname = safe_name(name)
    p = PRESETS_DIR / f"{pname}.jsonc"
    if not p.exists():
        print(json.dumps({"ok": False, "error": f"Preset not found: {pname}"}))
        return
    raw, parsed, valid, err = parse_jsonc_file(p)
    locks = set(read_locks())
    print(json.dumps({
        "ok": True,
        "name": pname,
        "path": str(p),
        "active": pname == get_active_preset(),
        "locked": pname in locks,
        "raw": raw,
        "parsed": parsed,
        "valid": valid,
        "error": err,
    }))


def cmd_save_preset(name: str, raw_override: str = None):
    ensure_dirs()
    pname = safe_name(name)
    if not pname:
        print(json.dumps({"ok": False, "error": "Invalid preset name"}))
        return
    raw = raw_override if raw_override is not None else sys.stdin.read()
    try:
        parsed = json.loads(strip_jsonc(raw))
    except Exception as e:
        print(json.dumps({"ok": False, "error": f"JSONC syntax error: {e}"}))
        return

    target = PRESETS_DIR / f"{pname}.jsonc"
    target.write_text(raw if raw.endswith("\n") else raw + "\n", encoding="utf-8")

    locks = read_locks()
    if pname not in locks:
        locks.append(pname)
        write_locks(locks)

    print(json.dumps({"ok": True, "name": pname, "parsed": parsed, "locked": True}))


def cmd_activate(name: str):
    ensure_dirs()
    pname = safe_name(name)
    target = PRESETS_DIR / f"{pname}.jsonc"
    if not target.exists():
        print(json.dumps({"ok": False, "error": f"Preset not found: {pname}"}))
        return

    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    (CACHE_DIR / "ffconfig").write_text(pname + "\n", encoding="utf-8")
    (CACHE_DIR / "ffconfig.fish").write_text(f"set -g ffconfig {pname}\n", encoding="utf-8")

    CONFIG_LINK.parent.mkdir(parents=True, exist_ok=True)
    if CONFIG_LINK.exists() or CONFIG_LINK.is_symlink():
        CONFIG_LINK.unlink(missing_ok=True)
    CONFIG_LINK.symlink_to(target)

    if shutil.which("fish"):
        subprocess.Popen(
            ["fish", "-c", f"set -U ffconfig '{pname}'"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )

    print(json.dumps({"ok": True, "active": pname}))


def cmd_create_preset(new_name: str, copy_from: str = ""):
    ensure_dirs()
    pname = safe_name(new_name)
    if not pname:
        print(json.dumps({"ok": False, "error": "Invalid preset name"}))
        return
    target = PRESETS_DIR / f"{pname}.jsonc"
    if target.exists():
        print(json.dumps({"ok": False, "error": f"Preset '{pname}' already exists"}))
        return

    content = DEFAULT_TEMPLATE
    if copy_from:
        src_p = PRESETS_DIR / f"{safe_name(copy_from)}.jsonc"
        if src_p.exists():
            content = src_p.read_text(encoding="utf-8", errors="replace")

    target.write_text(content, encoding="utf-8")
    locks = read_locks()
    if pname not in locks:
        locks.append(pname)
        write_locks(locks)

    print(json.dumps({"ok": True, "name": pname}))


def cmd_rename_preset(old_name: str, new_name: str):
    ensure_dirs()
    old_p = safe_name(old_name)
    new_p = safe_name(new_name)
    src = PRESETS_DIR / f"{old_p}.jsonc"
    dst = PRESETS_DIR / f"{new_p}.jsonc"
    if not src.exists():
        print(json.dumps({"ok": False, "error": f"Preset not found: {old_p}"}))
        return
    if not new_p or dst.exists():
        print(json.dumps({"ok": False, "error": f"Cannot rename to '{new_p}'"}))
        return

    was_active = get_active_preset() == old_p
    src.rename(dst)
    locks = read_locks()
    if old_p in locks:
        locks = [new_p if x == old_p else x for x in locks]
        write_locks(locks)
    if was_active:
        cmd_activate(new_p)
        return
    print(json.dumps({"ok": True, "name": new_p}))


def cmd_delete_preset(name: str):
    ensure_dirs()
    pname = safe_name(name)
    target = PRESETS_DIR / f"{pname}.jsonc"
    if not target.exists():
        print(json.dumps({"ok": False, "error": f"Preset not found: {pname}"}))
        return
    remaining = [p.stem for p in sorted(PRESETS_DIR.glob("*.jsonc")) if p.stem != pname]
    if not remaining:
        print(json.dumps({"ok": False, "error": "Cannot delete the last preset"}))
        return
    was_active = get_active_preset() == pname
    target.unlink()
    locks = [x for x in read_locks() if x != pname]
    write_locks(locks)
    if was_active:
        cmd_activate(remaining[0])
        return
    print(json.dumps({"ok": True, "deleted": pname}))


def cmd_set_lock(name: str, state: str):
    pname = safe_name(name)
    locked_bool = str(state).lower() in ("1", "true", "yes", "on")
    locks = [x for x in read_locks() if x != pname]
    if locked_bool:
        locks.append(pname)
    write_locks(locks)
    print(json.dumps({"ok": True, "name": pname, "locked": locked_bool}))


def cmd_import_image(src_arg: str):
    ensure_dirs()
    raw_path = src_arg.strip()
    if raw_path.startswith("file://"):
        raw_path = raw_path[7:]
        # Basic percent decoding
        from urllib.parse import unquote
        raw_path = unquote(raw_path)
    src = Path(os.path.expanduser(raw_path))
    if not src.is_file():
        print(json.dumps({"ok": False, "error": f"File not found: {raw_path}"}))
        return
    fname = safe_name(src.name, allow_ext=True)
    if not fname:
        print(json.dumps({"ok": False, "error": "Invalid filename"}))
        return
    dst = IMAGES_DIR / fname
    shutil.copy2(src, dst)
    print(json.dumps({"ok": True, "name": fname, "path": str(dst), "url": dst.as_uri()}))


def cmd_delete_image(name: str):
    ensure_dirs()
    fname = safe_name(name, allow_ext=True)
    target = IMAGES_DIR / fname
    if target.is_file():
        target.unlink()
        print(json.dumps({"ok": True, "deleted": fname}))
    else:
        print(json.dumps({"ok": False, "error": f"Image not found: {fname}"}))


def cmd_get_ascii(name: str):
    ensure_dirs()
    fname = safe_name(name, allow_ext=True)
    target = ASCII_DIR / fname
    if not target.is_file():
        print(json.dumps({"ok": False, "error": f"ASCII file not found: {fname}"}))
        return
    print(json.dumps({"ok": True, "name": fname, "content": target.read_text(encoding="utf-8", errors="replace")}))


def cmd_save_ascii(name: str, content_override: str = None):
    ensure_dirs()
    fname = safe_name(name, allow_ext=True)
    if not fname:
        print(json.dumps({"ok": False, "error": "Invalid filename"}))
        return
    content = content_override if content_override is not None else sys.stdin.read()
    (ASCII_DIR / fname).write_text(content, encoding="utf-8")
    print(json.dumps({"ok": True, "name": fname}))


def cmd_delete_ascii(name: str):
    ensure_dirs()
    fname = safe_name(name, allow_ext=True)
    target = ASCII_DIR / fname
    if target.is_file():
        target.unlink()
        print(json.dumps({"ok": True, "deleted": fname}))
    else:
        print(json.dumps({"ok": False, "error": f"ASCII file not found: {fname}"}))


# ── ANSI SGR -> Qt RichText HTML converter ────────────────────────────────────
ANSI_BASIC_16 = {
    30: "#2e3440", 31: "#ef4444", 32: "#10b981", 33: "#f59e0b",
    34: "#3b82f6", 35: "#c084fc", 36: "#06b6d4", 37: "#e5e7eb",
    90: "#6b7280", 91: "#f87171", 92: "#34d399", 93: "#fbbf24",
    94: "#60a5fa", 95: "#d8b4fe", 96: "#22d3ee", 97: "#ffffff",
}
ANSI_BG_16 = {k + 10: v for k, v in ANSI_BASIC_16.items()}
ANSI_RE = re.compile(r"\x1b\[([0-9;]*)m|\x1b\][^\x07]*\x07|\x1b\[[0-9;?]*[A-Za-z]")


def ansi_to_html(raw: str, default_fg: str = "#e5e7eb") -> str:
    fg = None
    bg = None
    bold = False
    italic = False
    parts = []
    pos = 0

    def emit_span(chunk: str):
        if not chunk:
            return
        esc = html.escape(chunk)
        styles = []
        if fg:
            styles.append(f"color:{fg}")
        if bg:
            styles.append(f"background-color:{bg}")
        if bold:
            styles.append("font-weight:bold")
        if italic:
            styles.append("font-style:italic")
        if styles:
            parts.append(f'<span style="{";".join(styles)}">{esc}</span>')
        else:
            parts.append(esc)

    for m in ANSI_RE.finditer(raw):
        if m.start() > pos:
            emit_span(raw[pos:m.start()])
        pos = m.end()
        sgr = m.group(1)
        if sgr is None:
            continue
        codes = [int(c) if c else 0 for c in sgr.split(";")]
        i = 0
        while i < len(codes):
            c = codes[i]
            if c == 0:
                fg = None
                bg = None
                bold = False
                italic = False
            elif c == 1:
                bold = True
            elif c == 3:
                italic = True
            elif c == 22:
                bold = False
            elif c == 23:
                italic = False
            elif c == 39:
                fg = None
            elif c == 49:
                bg = None
            elif c in ANSI_BASIC_16:
                fg = ANSI_BASIC_16[c]
            elif c in ANSI_BG_16:
                bg = ANSI_BG_16[c]
            elif c in (38, 48) and i + 1 < len(codes):
                is_fg = (c == 38)
                mode = codes[i + 1]
                if mode == 2 and i + 4 < len(codes):
                    col = f"#{codes[i+2]:02x}{codes[i+3]:02x}{codes[i+4]:02x}"
                    if is_fg:
                        fg = col
                    else:
                        bg = col
                    i += 4
                elif mode == 5 and i + 2 < len(codes):
                    i += 2
            i += 1

    if pos < len(raw):
        emit_span(raw[pos:])

    return f'<span style="color:{default_fg}; white-space:pre;">{"".join(parts)}</span>'


def cmd_preview(name: str, draft_raw: str = None, ascii_override_name: str = None, ascii_override_text: str = None):
    ensure_dirs()
    pname = safe_name(name)
    preset_path = PRESETS_DIR / f"{pname}.jsonc"
    if draft_raw is None and not preset_path.exists():
        print(json.dumps({"ok": False, "error": f"Preset not found: {pname}"}))
        return

    raw_text = draft_raw if draft_raw is not None else preset_path.read_text(encoding="utf-8", errors="replace")
    try:
        parsed = json.loads(strip_jsonc(raw_text))
        valid, err = True, ""
    except Exception as e:
        print(json.dumps({
            "ok": True,
            "name": pname,
            "valid": False,
            "error": f"JSONC syntax error: {e}",
            "keep_previous": True,
        }))
        return

    logo_mode, logo_label, logo_type = classify_logo(parsed)

    image_url = ""
    ascii_html = ""
    if logo_mode == "image" and isinstance(parsed, dict):
        logo_cfg = parsed.get("logo", {})
        src = resolve_user_path(str(logo_cfg.get("source", "")))
        p = Path(src)
        if not p.exists():
            p = IMAGES_DIR / Path(src).name
        if p.exists():
            image_url = p.as_uri()
    elif logo_mode == "ascii" and isinstance(parsed, dict):
        logo_cfg = parsed.get("logo", {})
        src = resolve_user_path(str(logo_cfg.get("source", "")))
        p = Path(src)
        if not p.exists():
            p = ASCII_DIR / Path(src).name
        ascii_raw = None
        if ascii_override_name and ascii_override_text is not None and p.name == ascii_override_name:
            ascii_raw = ascii_override_text
        elif p.exists():
            ascii_raw = p.read_text(encoding="utf-8", errors="replace")
        if ascii_raw is not None:
            c1 = ""
            colors_map = logo_cfg.get("color", {})
            if isinstance(colors_map, dict) and "1" in colors_map:
                c1_raw = str(colors_map["1"])
                m2 = re.match(r"38;2;(\d+);(\d+);(\d+)", c1_raw)
                if m2:
                    c1 = f"#{int(m2.group(1)):02x}{int(m2.group(2)):02x}{int(m2.group(3)):02x}"
            ascii_html = ansi_to_html(ascii_raw, default_fg=c1 or "#a5b4fc")

    tmp_path = None
    try:
        run_cfg = preset_path
        if draft_raw is not None:
            tf = tempfile.NamedTemporaryFile("w", suffix=".jsonc", delete=False, encoding="utf-8")
            tf.write(raw_text)
            tf.close()
            tmp_path = Path(tf.name)
            run_cfg = tmp_path

        out = subprocess.check_output(
            ["fastfetch", "--config", str(run_cfg), "--logo-type", "none"],
            text=True,
            stderr=subprocess.STDOUT,
            timeout=5,
        )
        lines = [ansi_to_html(line) for line in out.rstrip("\n").splitlines()]
        modules_html = "<br/>".join(lines)
    except Exception as e:
        modules_html = f'<span style="color:#ef4444">Fastfetch preview failed: {html.escape(str(e))}</span>'
    finally:
        if tmp_path is not None:
            tmp_path.unlink(missing_ok=True)

    print(json.dumps({
        "ok": True,
        "name": pname,
        "valid": valid,
        "error": err,
        "keep_previous": False,
        "parsed": parsed,
        "logo_mode": logo_mode,
        "logo_label": logo_label,
        "logo_type": logo_type,
        "image_url": image_url,
        "ascii_html": ascii_html,
        "modules_html": modules_html,
    }))


if __name__ == "__main__":
    args = sys.argv[1:]
    cmd = args[0] if args else "state"
    if cmd == "state":
        cmd_state()
    elif cmd == "get-preset" and len(args) > 1:
        cmd_get_preset(args[1])
    elif cmd == "save-preset" and len(args) > 1:
        raw_arg = args[3] if (len(args) > 3 and args[2] == "--content") else None
        cmd_save_preset(args[1], raw_arg)
    elif cmd == "activate" and len(args) > 1:
        cmd_activate(args[1])
    elif cmd == "create-preset" and len(args) > 1:
        cmd_create_preset(args[1], args[2] if len(args) > 2 else "")
    elif cmd == "rename-preset" and len(args) > 2:
        cmd_rename_preset(args[1], args[2])
    elif cmd == "delete-preset" and len(args) > 1:
        cmd_delete_preset(args[1])
    elif cmd == "set-lock" and len(args) > 2:
        cmd_set_lock(args[1], args[2])
    elif cmd == "import-image" and len(args) > 1:
        cmd_import_image(args[1])
    elif cmd == "delete-image" and len(args) > 1:
        cmd_delete_image(args[1])
    elif cmd == "get-ascii" and len(args) > 1:
        cmd_get_ascii(args[1])
    elif cmd == "save-ascii" and len(args) > 1:
        txt_arg = args[3] if (len(args) > 3 and args[2] == "--content") else None
        cmd_save_ascii(args[1], txt_arg)
    elif cmd == "delete-ascii" and len(args) > 1:
        cmd_delete_ascii(args[1])
    elif cmd == "preview" and len(args) > 1:
        draft_arg = None
        asc_name_arg = None
        asc_text_arg = None
        idx = 2
        while idx < len(args):
            if args[idx] == "--content" and idx + 1 < len(args):
                draft_arg = args[idx + 1]
                idx += 2
            elif args[idx] == "--ascii" and idx + 2 < len(args):
                asc_name_arg = args[idx + 1]
                asc_text_arg = args[idx + 2]
                idx += 3
            else:
                idx += 1
        cmd_preview(args[1], draft_arg, asc_name_arg, asc_text_arg)
    else:
        print(json.dumps({"ok": False, "error": f"Unknown command: {' '.join(args)}"}))
