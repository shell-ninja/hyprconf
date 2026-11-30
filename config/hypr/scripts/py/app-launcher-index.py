#!/usr/bin/env python3
"""
app-launcher-index.py — Fast Desktop Entry Indexer with Icon Resolution
Scans XDG application directories, resolves desktop entries, locates vector SVG
icons from the active icon theme, and outputs cached JSON for Quickshell Launcher.
"""

import os
import sys
import re
import time
import json
import hashlib
import tempfile
import configparser
from pathlib import Path

HOME = Path(os.getenv("HOME", str(Path.home())))
CACHE_DIR = HOME / ".hyprconf" / "hypr" / ".cache"
CACHE_FILE = CACHE_DIR / "apps.json"
CACHE_META_FILE = CACHE_DIR / "apps.meta.json"


def _discover_app_dirs():
    """Return ordered, deduplicated XDG + Flatpak + Snap application directories."""
    xdg_home = Path(os.getenv("XDG_DATA_HOME", str(HOME / ".local" / "share")))
    raw_dirs = [
        xdg_home / "applications",
        HOME / ".local" / "share" / "applications",
        HOME / ".local" / "share" / "flatpak" / "exports" / "share" / "applications",
    ]
    for data_dir in os.getenv("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":"):
        d = data_dir.strip()
        if d:
            raw_dirs.append(Path(d) / "applications")
    raw_dirs.extend([
        Path("/usr/local/share/applications"),
        Path("/usr/share/applications"),
        Path("/var/lib/flatpak/exports/share/applications"),
        Path("/var/lib/snapd/desktop/applications"),
    ])

    seen = set()
    ordered = []
    for p in raw_dirs:
        if not p.is_dir():
            continue
        try:
            key = str(p.resolve())
        except Exception:
            key = str(p)
        if key not in seen:
            seen.add(key)
            ordered.append(p)
    return ordered


def _scan_desktop_sources():
    """Scan existing app dirs and build a fast fingerprint covering adds, deletes, and edits."""
    app_dirs = _discover_app_dirs()
    entries = []
    hasher = hashlib.sha256()

    for app_dir in app_dirs:
        try:
            dir_st = os.stat(app_dir)
            hasher.update(f"D:{app_dir}:{dir_st.st_mtime_ns}\n".encode())
        except OSError:
            continue

        dir_entries = []
        try:
            with os.scandir(app_dir) as it:
                for de in it:
                    if de.name.endswith(".desktop") and (de.is_file() or de.is_symlink()):
                        try:
                            st = de.stat()
                            dir_entries.append((de.name, Path(de.path), st.st_mtime_ns, st.st_size))
                        except OSError:
                            continue
                    elif de.is_dir(follow_symlinks=False):
                        try:
                            sub_st = de.stat(follow_symlinks=False)
                            hasher.update(f"S:{de.path}:{sub_st.st_mtime_ns}\n".encode())
                            with os.scandir(de.path) as sub_it:
                                for sde in sub_it:
                                    if sde.name.endswith(".desktop") and (sde.is_file() or sde.is_symlink()):
                                        try:
                                            sst = sde.stat()
                                            rel_id = f"{de.name}-{sde.name}"
                                            dir_entries.append((rel_id, Path(sde.path), sst.st_mtime_ns, sst.st_size))
                                        except OSError:
                                            continue
                        except OSError:
                            continue
        except OSError:
            continue

        dir_entries.sort(key=lambda item: item[0])
        for app_id, path, mtime_ns, size in dir_entries:
            entries.append((app_id, path))
            hasher.update(f"F:{app_id}:{mtime_ns}:{size}\n".encode())

    # Include icon theme config mtime so icon theme switches invalidate cached icon_path
    for gtk_cfg in (
        HOME / ".config" / "gtk-3.0" / "settings.ini",
        HOME / ".config" / "gtk-4.0" / "settings.ini",
    ):
        try:
            if gtk_cfg.exists():
                hasher.update(f"G:{gtk_cfg}:{gtk_cfg.stat().st_mtime_ns}\n".encode())
        except OSError:
            pass

    return hasher.hexdigest(), entries


def _atomic_write_text(path: Path, content: str):
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=path.parent, prefix=f".{path.stem}_", suffix=".tmp")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write(content)
        f.flush()
        os.fsync(f.fileno())
    os.replace(tmp, path)


def resolve_icon(icon_name, theme=None):
    if not icon_name:
        return ""
    if os.path.isabs(icon_name) and os.path.exists(icon_name):
        return f"file://{icon_name}"

    if theme is not None:
        base = os.path.splitext(icon_name)[0]
        info = theme.lookup_icon(base, 48, 0)
        if info:
            return f"file://{info.get_filename()}"
        info = theme.lookup_icon(icon_name, 48, 0)
        if info:
            return f"file://{info.get_filename()}"

    return ""


def build_app_index(entries=None, fingerprint=None):
    import gi
    gi.require_version("Gtk", "3.0")
    from gi.repository import Gtk

    if entries is None or fingerprint is None:
        fingerprint, entries = _scan_desktop_sources()

    theme = Gtk.IconTheme.get_default()

    apps = []
    seen = set()

    for app_id, entry_path in entries:
        if app_id in seen:
            continue

        cp = configparser.ConfigParser(interpolation=None, strict=False)
        try:
            cp.read(str(entry_path), encoding="utf-8")
            if not cp.has_section("Desktop Entry"):
                continue

            sec = cp["Desktop Entry"]
            if sec.getboolean("NoDisplay", fallback=False) or sec.getboolean("Hidden", fallback=False):
                continue
            if sec.get("Type", "Application") != "Application":
                continue

            name = sec.get("Name", "").strip()
            exec_cmd = sec.get("Exec", "").strip()
            if not name or not exec_cmd:
                continue

            # Strip field codes like %u, %U, %f, %F, %i, %c, %k
            clean_exec = re.sub(r"%[a-zA-Z]", "", exec_cmd).strip()

            is_term = sec.getboolean("Terminal", fallback=False)
            if is_term:
                clean_exec = f"kitty -e {clean_exec}"

            icon_name = sec.get("Icon", "").strip()
            icon_path = resolve_icon(icon_name, theme)
            comment = sec.get("Comment", "").strip()
            generic_name = sec.get("GenericName", "").strip()
            categories = [c.strip() for c in sec.get("Categories", "").split(";") if c.strip()]

            seen.add(app_id)
            apps.append({
                "id": app_id,
                "name": name,
                "generic_name": generic_name,
                "comment": comment or generic_name,
                "exec": clean_exec,
                "icon": icon_name,
                "icon_path": icon_path,
                "categories": categories,
                "search_key": f"{name} {generic_name} {comment} {clean_exec} {' '.join(categories)}".lower()
            })
        except Exception:
            pass

    # Sort alphabetically by name
    apps.sort(key=lambda x: x["name"].lower())

    payload = json.dumps(apps, indent=2)
    _atomic_write_text(CACHE_FILE, payload)
    _atomic_write_text(CACHE_META_FILE, json.dumps({"fingerprint": fingerprint, "updated": time.time()}))

    return apps, payload


def main():
    force_refresh = "--refresh" in sys.argv
    fingerprint, entries = _scan_desktop_sources()

    if not force_refresh and CACHE_FILE.exists() and CACHE_META_FILE.exists():
        try:
            age = time.time() - CACHE_FILE.stat().st_mtime
            meta = json.loads(CACHE_META_FILE.read_text(encoding="utf-8"))
            if age < 3600 and meta.get("fingerprint") == fingerprint:
                content = CACHE_FILE.read_text(encoding="utf-8")
                if content.strip():
                    print(content)
                    return
        except Exception:
            pass

    _, payload = build_app_index(entries=entries, fingerprint=fingerprint)
    print(payload)


if __name__ == "__main__":
    main()
