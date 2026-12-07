#!/usr/bin/env python3
"""ide-scan.py — Fast installed IDE detector, live Hyprland window & metadata scanner."""

from __future__ import annotations

import glob
import json
import os
import re
import shutil
import sqlite3
import subprocess
import sys
import time
import urllib.parse
import xml.etree.ElementTree as ET
from pathlib import Path

HOME = Path(os.environ.get("HOME") or Path.home())
APPS_CACHE_PATHS = [
    HOME / ".local" / "share" / "hyprconf" / ".cache" / "apps.json",
    HOME / ".hyprconf" / "hypr" / ".cache" / "apps.json",
]
HISTORY_PATH = HOME / ".local" / "share" / "hyprconf" / ".cache" / "ide_history.json"
TAGS_LUA_PATH = HOME / ".hyprconf" / "hypr" / "configs" / "tags.lua"
WRULES_LUA_PATH = HOME / ".hyprconf" / "hypr" / "configs" / "wrules.lua"
KEYBIND_PATHS = [
    HOME / ".local" / "share" / "hyprconf" / "keybinds.lua",
    HOME / ".hyprconf" / "hypr" / "configs" / "keybinds-updated.lua",
]

IDE_DEFS = [
    {
        "id": "vscode",
        "name": "VS Code",
        "tagline": "Microsoft Code Editor",
        "family": "vscode",
        "cmds": ["code", "code-insiders", "code-oss"],
        "classes": ["code", "vscode", "code-url-handler", "code-oss", "code - insiders"],
        "config_globs": [".config/Code", ".config/Code - Insiders", ".config/Code - OSS"],
        "meta_dirs": ["/opt/visual-studio-code", "/usr/share/code", "/usr/lib/code"],
        "pkg_hints": ["visual-studio-code-bin", "code"],
    },
    {
        "id": "vscodium",
        "name": "VSCodium",
        "tagline": "Open Source VS Code",
        "family": "vscode",
        "cmds": ["codium", "vscodium"],
        "classes": ["codium", "codium-url-handler", "vscodium"],
        "config_globs": [".config/VSCodium", ".vscode-oss"],
        "meta_dirs": ["/opt/vscodium-bin", "/usr/share/vscodium", "/usr/lib/codium"],
        "pkg_hints": ["vscodium-bin", "vscodium"],
    },
    {
        "id": "antigravity",
        "name": "Antigravity",
        "tagline": "AI Agentic Code Editor",
        "family": "vscode",
        "cmds": ["antigravity-ide", "antigravity"],
        "classes": ["antigravity-ide", "antigravity"],
        "config_globs": [".config/antigravity", ".config/Antigravity", ".antigravity-ide"],
        "meta_dirs": ["/opt/antigravity-ide", "/opt/antigravity", "/usr/share/antigravity-ide"],
        "pkg_hints": ["antigravity-ide", "antigravity"],
    },
    {
        "id": "cursor",
        "name": "Cursor",
        "tagline": "AI-First Code Editor",
        "family": "vscode",
        "cmds": ["cursor"],
        "classes": ["cursor", "cursor-url-handler"],
        "config_globs": [".config/Cursor"],
        "meta_dirs": ["/opt/cursor", "/usr/share/cursor"],
        "pkg_hints": ["cursor-bin", "cursor"],
    },
    {
        "id": "zed",
        "name": "Zed",
        "tagline": "High-Performance GPU Editor",
        "family": "zed",
        "cmds": ["zed", "zed-editor", "zedit"],
        "classes": ["zed", "dev.zed.zed", "zed-editor"],
        "config_globs": [".config/zed"],
        "meta_dirs": ["/usr/share/zed"],
        "pkg_hints": ["zed"],
    },
    {
        "id": "windsurf",
        "name": "Windsurf",
        "tagline": "Agentic AI IDE",
        "family": "vscode",
        "cmds": ["windsurf"],
        "classes": ["windsurf"],
        "config_globs": [".config/Windsurf"],
        "meta_dirs": ["/opt/windsurf", "/usr/share/windsurf"],
        "pkg_hints": ["windsurf"],
    },
    {
        "id": "sublime",
        "name": "Sublime Text",
        "tagline": "Lightweight Native Editor",
        "family": "sublime",
        "cmds": ["subl", "sublime_text"],
        "classes": ["sublime_text", "subl"],
        "config_globs": [".config/sublime-text", ".config/sublime-text-3"],
        "meta_dirs": ["/opt/sublime_text"],
        "pkg_hints": ["sublime-text-4", "sublime-text"],
    },
    {
        "id": "idea",
        "name": "IntelliJ IDEA",
        "tagline": "JetBrains Java & Kotlin IDE",
        "family": "jetbrains",
        "cmds": ["idea"],
        "classes": ["jetbrains-idea", "jetbrains-idea-ce"],
        "config_globs": [".config/JetBrains/IntelliJIdea*"],
        "meta_dirs": ["/opt/intellij-idea-ultimate-edition", "/opt/intellij-idea-community-edition", "/usr/share/intellijidea"],
        "pkg_hints": ["intellij-idea-ultimate-edition", "intellij-idea-community-edition"],
    },
    {
        "id": "pycharm",
        "name": "PyCharm",
        "tagline": "JetBrains Python IDE",
        "family": "jetbrains",
        "cmds": ["pycharm"],
        "classes": ["jetbrains-pycharm", "jetbrains-pycharm-ce"],
        "config_globs": [".config/JetBrains/PyCharm*"],
        "meta_dirs": ["/opt/pycharm-professional", "/opt/pycharm-community"],
        "pkg_hints": ["pycharm-professional", "pycharm-community-edition"],
    },
    {
        "id": "webstorm",
        "name": "WebStorm",
        "tagline": "JetBrains JS & Web IDE",
        "family": "jetbrains",
        "cmds": ["webstorm"],
        "classes": ["jetbrains-webstorm"],
        "config_globs": [".config/JetBrains/WebStorm*"],
        "meta_dirs": ["/opt/webstorm"],
        "pkg_hints": ["webstorm"],
    },
    {
        "id": "clion",
        "name": "CLion",
        "tagline": "JetBrains C & C++ IDE",
        "family": "jetbrains",
        "cmds": ["clion"],
        "classes": ["jetbrains-clion"],
        "config_globs": [".config/JetBrains/CLion*"],
        "meta_dirs": ["/opt/clion"],
        "pkg_hints": ["clion"],
    },
    {
        "id": "rider",
        "name": "Rider",
        "tagline": "JetBrains .NET & Game IDE",
        "family": "jetbrains",
        "cmds": ["rider"],
        "classes": ["jetbrains-rider"],
        "config_globs": [".config/JetBrains/Rider*"],
        "meta_dirs": ["/opt/rider"],
        "pkg_hints": ["rider"],
    },
    {
        "id": "rustrover",
        "name": "RustRover",
        "tagline": "JetBrains Rust IDE",
        "family": "jetbrains",
        "cmds": ["rustrover"],
        "classes": ["jetbrains-rustrover"],
        "config_globs": [".config/JetBrains/RustRover*"],
        "meta_dirs": ["/opt/rustrover"],
        "pkg_hints": ["rustrover"],
    },
    {
        "id": "goland",
        "name": "GoLand",
        "tagline": "JetBrains Go IDE",
        "family": "jetbrains",
        "cmds": ["goland"],
        "classes": ["jetbrains-goland"],
        "config_globs": [".config/JetBrains/GoLand*"],
        "meta_dirs": ["/opt/goland"],
        "pkg_hints": ["goland"],
    },
    {
        "id": "datagrip",
        "name": "DataGrip",
        "tagline": "JetBrains Database IDE",
        "family": "jetbrains",
        "cmds": ["datagrip"],
        "classes": ["jetbrains-datagrip"],
        "config_globs": [".config/JetBrains/DataGrip*"],
        "meta_dirs": ["/opt/datagrip"],
        "pkg_hints": ["datagrip"],
    },
    {
        "id": "phpstorm",
        "name": "PhpStorm",
        "tagline": "JetBrains PHP IDE",
        "family": "jetbrains",
        "cmds": ["phpstorm"],
        "classes": ["jetbrains-phpstorm"],
        "config_globs": [".config/JetBrains/PhpStorm*"],
        "meta_dirs": ["/opt/phpstorm"],
        "pkg_hints": ["phpstorm"],
    },
    {
        "id": "android-studio",
        "name": "Android Studio",
        "tagline": "Official Android IDE",
        "family": "jetbrains",
        "cmds": ["android-studio"],
        "classes": ["jetbrains-studio", "android-studio"],
        "config_globs": [".config/Google/AndroidStudio*", ".config/JetBrains/AndroidStudio*"],
        "meta_dirs": ["/opt/android-studio"],
        "pkg_hints": ["android-studio"],
    },
    {
        "id": "neovide",
        "name": "Neovide",
        "tagline": "No-Nonsense Neovim GUI",
        "family": "neovim",
        "cmds": ["neovide"],
        "classes": ["neovide"],
        "config_globs": [".config/nvim"],
        "meta_dirs": [],
        "pkg_hints": ["neovide"],
    },
]

CLI_IDE_DEFS = [
    {
        "id": "nvim",
        "name": "Neovim",
        "tagline": "Hyperextensible Vim-based CLI IDE",
        "family": "neovim",
        "is_cli": True,
        "cmds": ["nvim"],
        "icon_cands": ["nvim", "neovim", "io.neovim.nvim"],
        "classes": [],
        "config_globs": [".config/nvim"],
        "meta_dirs": [],
        "pkg_hints": ["neovim"],
    },
    {
        "id": "helix",
        "name": "Helix",
        "tagline": "Post-modern Modal CLI Editor",
        "family": "helix",
        "is_cli": True,
        "cmds": ["hx", "helix"],
        "icon_cands": ["helix", "com.helix_editor.Helix"],
        "classes": [],
        "config_globs": [".config/helix"],
        "meta_dirs": [],
        "pkg_hints": ["helix"],
    },
    {
        "id": "lvim",
        "name": "LunarVim",
        "tagline": "IDE Layer for Neovim",
        "family": "neovim",
        "is_cli": True,
        "cmds": ["lvim"],
        "icon_cands": ["lvim", "nvim", "neovim"],
        "classes": [],
        "config_globs": [".config/lvim"],
        "meta_dirs": [],
        "pkg_hints": ["lunarvim"],
    },
    {
        "id": "vim",
        "name": "Vim",
        "tagline": "Ubiquitous Modal CLI Editor",
        "family": "vim",
        "is_cli": True,
        "cmds": ["vim"],
        "icon_cands": ["vim", "org.vim.Vim", "gvim"],
        "classes": [],
        "config_globs": [".vim", ".config/vim"],
        "meta_dirs": [],
        "pkg_hints": ["vim"],
    },
    {
        "id": "emacs",
        "name": "Emacs",
        "tagline": "Extensible Computing Environment",
        "family": "emacs",
        "is_cli": False,
        "cmds": ["emacs"],
        "icon_cands": ["emacs", "org.gnu.emacs"],
        "classes": ["emacs"],
        "config_globs": [".config/emacs", ".emacs.d"],
        "meta_dirs": [],
        "pkg_hints": ["emacs", "emacs-wayland"],
    },
    {
        "id": "micro",
        "name": "Micro",
        "tagline": "Modern Terminal Text Editor",
        "family": "micro",
        "is_cli": True,
        "cmds": ["micro"],
        "icon_cands": ["micro"],
        "classes": [],
        "config_globs": [".config/micro"],
        "meta_dirs": [],
        "pkg_hints": ["micro"],
    },
    {
        "id": "kakoune",
        "name": "Kakoune",
        "tagline": "Modal Code Editor",
        "family": "kakoune",
        "is_cli": True,
        "cmds": ["kak"],
        "icon_cands": ["kak", "kakoune"],
        "classes": [],
        "config_globs": [".config/kak"],
        "meta_dirs": [],
        "pkg_hints": ["kakoune"],
    },
]


def short_path(p: Path | str) -> str:
    s = str(p)
    home_str = str(HOME)
    if s == home_str:
        return "~"
    if s.startswith(home_str + "/"):
        return "~" + s[len(home_str):]
    return s


def format_relative(ts: float | None) -> str:
    if not ts or ts <= 0:
        return "Not yet tracked"
    diff = max(0, int(time.time() - ts))
    if diff < 60:
        return "Just now"
    if diff < 3600:
        return f"{diff // 60}m ago"
    if diff < 86400:
        return f"{diff // 3600}h ago"
    return f"{diff // 86400}d ago"


def load_apps_cache() -> list[dict]:
    for p in APPS_CACHE_PATHS:
        if p.exists():
            try:
                data = json.loads(p.read_text(encoding="utf-8"))
                if isinstance(data, list):
                    return data
            except Exception:
                pass
    return []


def load_history() -> dict:
    if HISTORY_PATH.exists():
        try:
            d = json.loads(HISTORY_PATH.read_text(encoding="utf-8"))
            if isinstance(d, dict):
                return d
        except Exception:
            pass
    return {}


def save_history(data: dict) -> None:
    HISTORY_PATH.parent.mkdir(parents=True, exist_ok=True)
    HISTORY_PATH.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def record_launch(ide_id: str) -> None:
    if not ide_id:
        return
    hist = load_history()
    cur = hist.get(ide_id, {})
    count = int(cur.get("count", 0)) + 1 if isinstance(cur, dict) else 1
    hist[ide_id] = {"count": count, "last_ts": time.time()}
    save_history(hist)


def get_hyprland_clients() -> list[dict]:
    if not os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        return []
    try:
        out = subprocess.check_output(
            ["hyprctl", "clients", "-j"], text=True, stderr=subprocess.DEVNULL, timeout=0.45
        )
        data = json.loads(out)
        return data if isinstance(data, list) else []
    except Exception:
        return []


def get_ide_workspace_rule(ide_def: dict) -> str:
    """Inspect Hyprland tags/wrules cleanly to show target workspace if pinned."""
    has_ide_tag = False
    try:
        if TAGS_LUA_PATH.exists():
            tags_txt = TAGS_LUA_PATH.read_text(encoding="utf-8", errors="ignore")
            for cls in ide_def["classes"]:
                if cls.lower() in tags_txt.lower() or ("jetbrains-" in cls.lower() and "jetbrains-" in tags_txt.lower()):
                    has_ide_tag = True
                    break
        if has_ide_tag and WRULES_LUA_PATH.exists():
            wr_txt = WRULES_LUA_PATH.read_text(encoding="utf-8", errors="ignore")
            m = re.search(r'tag\s*=\s*"ide".*?workspace\s*=\s*"([^"]+)"', wr_txt)
            if m:
                return f"Workspace {m.group(1)}"
    except Exception:
        pass
    return "Active Workspace"


def resolve_app_entry(ide_def: dict, cmd_name: str, bin_path: str, apps_cache: list[dict]) -> dict:
    name_low = ide_def["name"].lower()
    cmd_low = cmd_name.lower()
    for a in apps_cache:
        ex = (a.get("exec") or "").lower()
        nm = (a.get("name") or "").lower()
        ic = (a.get("icon") or "").lower()
        tokens = set(re.split(r"[\s/\"']+", ex))
        if cmd_low in tokens or nm == name_low or ic == cmd_low or any(c == ic for c in ide_def["cmds"]):
            return a

    icon_cands = []
    for c in [*(ide_def.get("icon_cands") or []), *ide_def["cmds"], ide_def["id"]]:
        if c and c not in icon_cands:
            icon_cands.append(c)

    icon_dirs = [
        HOME / ".local/share/icons/kora/apps/scalable",
        HOME / ".local/share/icons/hicolor/scalable/apps",
        HOME / ".local/share/icons/hicolor/128x128/apps",
        Path("/usr/share/icons/kora/apps/scalable"),
        Path("/usr/share/icons/hicolor/scalable/apps"),
        Path("/usr/share/icons/hicolor/256x256/apps"),
        Path("/usr/share/icons/hicolor/128x128/apps"),
        Path("/usr/share/icons/hicolor/64x64/apps"),
        Path("/usr/share/icons/hicolor/48x48/apps"),
        Path("/usr/share/pixmaps"),
    ]

    for base in icon_dirs:
        if not base.exists():
            continue
        for icon_cand in icon_cands:
            for ext in (".svg", ".png"):
                cand = base / f"{icon_cand}{ext}"
                if cand.exists():
                    return {"icon_path": f"file://{cand}", "exec": bin_path}
    return {}


def get_active_keybind() -> str:
    for kb_path in KEYBIND_PATHS:
        if not kb_path.exists():
            continue
        try:
            txt = kb_path.read_text(encoding="utf-8", errors="ignore")
            vars_map = {"mainMod": "Super", "ctrl": "Ctrl", "alt": "Alt", "shift": "Shift"}
            for m in re.finditer(r'local\s+(mainMod|ctrl|alt|shift)\s*=\s*"([^"]+)"', txt):
                val = m.group(2).strip().upper()
                pretty = {"SUPER": "Super", "CTRL": "Ctrl", "CONTROL": "Ctrl", "ALT": "Alt", "SHIFT": "Shift"}.get(val, val.title())
                vars_map[m.group(1)] = pretty
            for line in txt.splitlines():
                if "ide.sh" not in line or line.strip().startswith("--"):
                    continue
                m = re.search(r'hl\.bind\(\s*(.+?)\s*,', line)
                if m:
                    expr = m.group(1).strip()
                    expr = re.sub(r'\b(mainMod|ctrl|alt|shift)\b', lambda x: vars_map.get(x.group(1), x.group(1)), expr)
                    expr = expr.replace('"', "").replace("..", " ")
                    tokens = [t.strip() for t in re.split(r'\s*\+\s*', expr) if t.strip()]
                    if tokens:
                        return " + ".join(tokens)
        except Exception:
            pass
    return "Super + C"


def detect_version(ide_def: dict, bin_path: str) -> str:
    real_bin = Path(bin_path).resolve()
    search_roots = []
    if real_bin.parent.name == "bin":
        search_roots.append(real_bin.parent.parent)
    for d in ide_def.get("meta_dirs", []):
        search_roots.append(Path(d))

    seen = set()
    for root in search_roots:
        if root in seen or not root.exists():
            continue
        seen.add(root)
        # Prefer ideVersion in product.json when present (e.g. Antigravity 2.9.0)
        prod = root / "resources/app/product.json"
        if prod.exists():
            try:
                pd = json.loads(prod.read_text(encoding="utf-8", errors="ignore"))
                iv = str(pd.get("ideVersion") or "").strip()
                if iv:
                    return iv
            except Exception:
                pass
        pkg = root / "resources/app/package.json"
        if pkg.exists():
            try:
                d = json.loads(pkg.read_text(encoding="utf-8", errors="ignore"))
                v = str(d.get("version") or "").strip()
                if v:
                    return v
            except Exception:
                pass
        pi = root / "product-info.json"
        if pi.exists():
            try:
                d = json.loads(pi.read_text(encoding="utf-8", errors="ignore"))
                ddir = str(d.get("dataDirectoryName") or "")
                m = re.search(r'(\d+\.\d+(?:\.\d+)*)$', ddir)
                if m:
                    return m.group(1)
                v = str(d.get("version") or "").strip()
                if v:
                    return v
            except Exception:
                pass
        bt = root / "build.txt"
        if bt.exists():
            try:
                v = bt.read_text(encoding="utf-8", errors="ignore").strip().splitlines()[0]
                if v:
                    return v
            except Exception:
                pass

    # Fast Arch pacman -Q query for known package names (skip subprocess if not Arch)
    if shutil.which("pacman"):
        for pkg in ide_def.get("pkg_hints", []):
            try:
                out = subprocess.check_output(
                    ["pacman", "-Q", pkg], text=True, stderr=subprocess.DEVNULL, timeout=0.25
                ).strip()
                parts = out.split()
                if len(parts) >= 2:
                    return parts[1].split("-")[0]
            except Exception:
                pass
    return ""


def find_config_dirs(ide_def: dict) -> list[Path]:
    found = []
    for pattern in ide_def.get("config_globs", []):
        matches = sorted(
            (Path(p) for p in glob.glob(str(HOME / pattern))),
            key=lambda p: p.stat().st_mtime if p.exists() else 0,
            reverse=True,
        )
        for m in matches:
            if m.exists() and m not in found:
                found.append(m)
    return found


def uri_to_path(uri: str) -> Path | None:
    if not uri or not uri.startswith("file://"):
        return None
    raw = urllib.parse.unquote(uri[len("file://"):])
    return Path(raw) if raw else None


def read_vscode_recents(cfg_dirs: list[Path], limit: int = 5) -> list[dict]:
    results = []
    seen = set()
    for d in cfg_dirs:
        db = d / "User" / "globalStorage" / "state.vscdb"
        if not db.exists():
            continue
        try:
            con = sqlite3.connect(f"file:{db}?mode=ro", uri=True, timeout=0.35)
            row = con.execute(
                "SELECT value FROM ItemTable WHERE key='history.recentlyOpenedPathsList'"
            ).fetchone()
            con.close()
            if not row or not row[0]:
                continue
            entries = json.loads(row[0]).get("entries", [])
            for ent in entries:
                uri = ent.get("folderUri") or (ent.get("workspace") or {}).get("configPath") or ent.get("fileUri")
                p = uri_to_path(uri or "")
                if not p or str(p) in seen or not p.exists():
                    continue
                seen.add(str(p))
                results.append({
                    "name": ent.get("label") or p.name or str(p),
                    "path": str(p),
                    "short_path": short_path(p),
                })
                if len(results) >= limit:
                    return results
        except Exception:
            pass
    return results


def read_jetbrains_recents(cfg_dirs: list[Path], limit: int = 5) -> list[dict]:
    results = []
    seen = set()
    for d in cfg_dirs:
        xml_file = d / "options" / "recentProjects.xml"
        if not xml_file.exists():
            continue
        try:
            root = ET.parse(xml_file).getroot()
            for entry in root.findall(".//option[@name='additionalInfo']/map/entry"):
                key = entry.get("key") or ""
                if not key:
                    continue
                expanded = key.replace("$USER_HOME$", str(HOME))
                p = Path(expanded)
                if str(p) in seen or not p.exists():
                    continue
                seen.add(str(p))
                results.append({
                    "name": p.name or str(p),
                    "path": str(p),
                    "short_path": short_path(p),
                })
                if len(results) >= limit:
                    return results
        except Exception:
            pass
    return results


def read_zed_recents(limit: int = 5) -> list[dict]:
    db = HOME / ".local" / "share" / "zed" / "db" / "0-global" / "db.sqlite"
    if not db.exists():
        return []
    results = []
    seen = set()
    try:
        con = sqlite3.connect(f"file:{db}?mode=ro", uri=True, timeout=0.35)
        rows = con.execute(
            "SELECT paths FROM workspaces ORDER BY timestamp DESC LIMIT 12"
        ).fetchall()
        con.close()
        for (raw,) in rows:
            if not raw:
                continue
            first = raw.splitlines()[0].strip()
            p = Path(first)
            if str(p) in seen or not p.exists():
                continue
            seen.add(str(p))
            results.append({
                "name": p.name or str(p),
                "path": str(p),
                "short_path": short_path(p),
            })
            if len(results) >= limit:
                break
    except Exception:
        pass
    return results


def get_recent_projects(ide_def: dict, cfg_dirs: list[Path]) -> list[dict]:
    fam = ide_def.get("family", "")
    if fam == "vscode":
        return read_vscode_recents(cfg_dirs)
    if fam == "jetbrains":
        return read_jetbrains_recents(cfg_dirs)
    if fam == "zed":
        return read_zed_recents()
    return []


def match_running_windows(ide_def: dict, clients: list[dict]) -> list[dict]:
    class_set = {c.lower() for c in ide_def["classes"]}
    matches = []
    for cl in clients:
        cls = str(cl.get("class") or cl.get("initialClass") or "").lower()
        if not cls:
            continue
        matched = cls in class_set
        if not matched and ide_def["id"] == "android-studio" and "studio" in cls and "obs" not in cls:
            matched = True
        if not matched:
            continue
        raw_title = str(cl.get("title") or ide_def["name"]).strip()
        ws = (cl.get("workspace") or {}).get("id")
        addr = str(cl.get("address") or "")
        fhid = cl.get("focusHistoryID", 999)
        matches.append({
            "address": addr,
            "title": raw_title,
            "workspace_id": ws if ws is not None else "?",
            "focused": fhid == 0,
        })
    return matches


def scan_ides(include_cli: bool = False, fast: bool = False) -> dict:
    apps_cache = load_apps_cache()
    history = load_history()
    clients = [] if fast else get_hyprland_clients()

    defs = list(IDE_DEFS)
    if include_cli:
        defs.extend(CLI_IDE_DEFS)

    ides = []
    total_windows = 0
    running_ide_count = 0

    for ide_def in defs:
        chosen_cmd = None
        bin_path = None
        for c in ide_def["cmds"]:
            resolved = shutil.which(c)
            if resolved:
                chosen_cmd = c
                bin_path = resolved
                break
        if not chosen_cmd or not bin_path:
            continue

        is_cli = bool(ide_def.get("is_cli", False))
        app_entry = resolve_app_entry(ide_def, chosen_cmd, bin_path, apps_cache)
        exec_cmd = f"kitty -e {chosen_cmd}" if is_cli else str(app_entry.get("exec") or bin_path)

        hist_entry = history.get(ide_def["id"], {})
        last_ts = float(hist_entry.get("last_ts", 0)) if isinstance(hist_entry, dict) else 0.0
        launch_count = int(hist_entry.get("count", 0)) if isinstance(hist_entry, dict) else 0

        if fast:
            windows = []
            recents = []
            cfg_dirs = []
            version = ""
            workspace_rule = ""
        else:
            cfg_dirs = find_config_dirs(ide_def)
            windows = match_running_windows(ide_def, clients)
            recents = get_recent_projects(ide_def, cfg_dirs)
            version = detect_version(ide_def, bin_path)
            workspace_rule = get_ide_workspace_rule(ide_def)

        if windows:
            running_ide_count += 1
            total_windows += len(windows)

        ides.append({
            "id": ide_def["id"],
            "name": ide_def["name"],
            "tagline": ide_def["tagline"],
            "family": ide_def["family"],
            "is_cli": is_cli,
            "cmd": chosen_cmd,
            "bin_path": bin_path,
            "exec_cmd": exec_cmd,
            "icon_path": str(app_entry.get("icon_path") or ""),
            "version": version,
            "config_dir": short_path(cfg_dirs[0]) if cfg_dirs else "Not initialized",
            "workspace_rule": workspace_rule,
            "running_windows": windows,
            "running_count": len(windows),
            "recent_projects": recents,
            "launch_count": launch_count,
            "last_ts": last_ts,
            "last_used_label": format_relative(last_ts),
        })

    # Prefer active running IDEs first, GUI IDEs before CLI unless more recently used, then definition order
    ides.sort(key=lambda item: (
        0 if item["running_count"] > 0 else 1,
        1 if (item["is_cli"] and item["last_ts"] <= 0) else 0,
        -item["last_ts"],
        -item["launch_count"],
    ))

    return {
        "ides": ides,
        "summary": {
            "installed": len(ides),
            "running_ides": running_ide_count,
            "running_windows": total_windows,
            "keybind": "" if fast else get_active_keybind(),
        },
    }


def focus_window(address: str) -> int:
    if not address:
        return 1
    cmd = f'hl.dsp.focus({{ window = "address:{address}" }})'
    res = subprocess.run(["hyprctl", "dispatch", cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return res.returncode


def main() -> int:
    args = sys.argv[1:]
    if "--record" in args:
        idx = args.index("--record")
        if idx + 1 < len(args):
            record_launch(args[idx + 1])
            return 0
        return 1

    if "--focus" in args:
        idx = args.index("--focus")
        if idx + 1 < len(args):
            return focus_window(args[idx + 1])
        return 1

    is_menu = "--menu" in args
    include_cli = is_menu or ("--include-cli" in args)
    fast = is_menu or ("--fast" in args)

    payload = scan_ides(include_cli=include_cli, fast=fast)
    if "--list" in args:
        for item in payload["ides"]:
            print(f"{item['name']}|{item['cmd']}")
        return 0

    print(json.dumps(payload))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
