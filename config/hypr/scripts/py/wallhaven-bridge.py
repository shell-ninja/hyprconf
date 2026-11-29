#!/usr/bin/env python3
"""
wallhaven-bridge.py — High-performance Wallhaven API bridge for Quickshell Dynamic Island.
Handles searching, parallel caching of thumbnails, and downloading/applying wallpapers.
"""

import sys
import os
import re
import json
import shutil
import argparse
import hashlib
import subprocess
from concurrent.futures import ThreadPoolExecutor
import requests

USER_AGENT = "QuickshellWallpaperPanel/1.0"
WALLHAVEN_API_BASE = "https://wallhaven.cc/api/v1"
USER_STATE_DIR = os.path.expanduser("~/.local/share/hyprconf")
LOCAL_CACHE_DIR = os.path.join(USER_STATE_DIR, ".cache")
CACHE_DIR = LOCAL_CACHE_DIR if os.path.isdir(USER_STATE_DIR) else os.path.expanduser("~/.hyprconf/hypr/.cache")
THUMB_CACHE_DIR = os.path.expanduser("~/.cache/quickshell-wallpaper-panel/thumbnails")
STREAM_CACHE_DIR = os.path.join(CACHE_DIR, "stream")
WALLPAPER_SAVE_DIR = os.path.join(USER_STATE_DIR, "wallhaven")
LEGACY_WALLHAVEN_DIR = os.path.expanduser("~/.hyprconf/hypr/Wallpaper/wallhaven")


def ensure_wallhaven_storage():
    """Keep Wallhaven downloads in ~/.local/share/hyprconf/wallhaven and expose via ~/.hyprconf/hypr/Wallpaper/wallhaven."""
    os.makedirs(THUMB_CACHE_DIR, exist_ok=True)
    os.makedirs(STREAM_CACHE_DIR, exist_ok=True)
    os.makedirs(WALLPAPER_SAVE_DIR, exist_ok=True)

    parent = os.path.dirname(LEGACY_WALLHAVEN_DIR)
    if os.path.isdir(parent):
        if os.path.isdir(LEGACY_WALLHAVEN_DIR) and not os.path.islink(LEGACY_WALLHAVEN_DIR):
            for entry in os.listdir(LEGACY_WALLHAVEN_DIR):
                src = os.path.join(LEGACY_WALLHAVEN_DIR, entry)
                dst = os.path.join(WALLPAPER_SAVE_DIR, entry)
                if os.path.isfile(src) and not os.path.exists(dst):
                    try:
                        shutil.move(src, dst)
                    except Exception:
                        pass
            try:
                if not os.listdir(LEGACY_WALLHAVEN_DIR):
                    os.rmdir(LEGACY_WALLHAVEN_DIR)
                    os.symlink(WALLPAPER_SAVE_DIR, LEGACY_WALLHAVEN_DIR)
            except Exception:
                pass
        elif not os.path.exists(LEGACY_WALLHAVEN_DIR) or os.path.islink(LEGACY_WALLHAVEN_DIR):
            try:
                cur_target = os.readlink(LEGACY_WALLHAVEN_DIR) if os.path.islink(LEGACY_WALLHAVEN_DIR) else ""
                if cur_target != WALLPAPER_SAVE_DIR:
                    if os.path.islink(LEGACY_WALLHAVEN_DIR):
                        os.unlink(LEGACY_WALLHAVEN_DIR)
                    os.symlink(WALLPAPER_SAVE_DIR, LEGACY_WALLHAVEN_DIR)
            except Exception:
                pass


ensure_wallhaven_storage()


def _extract_wallhaven_id(text: str) -> str:
    if not text:
        return ""
    m = re.search(r"wallhaven-([a-z0-9]{5,10})", os.path.basename(str(text)), re.IGNORECASE)
    return m.group(1).lower() if m else ""


def _wallpaper_config_paths():
    paths = [
        os.path.join(USER_STATE_DIR, "wallpaper_config.json"),
        os.path.join(LOCAL_CACHE_DIR, "wallpaper_config.json"),
        os.path.expanduser("~/.hyprconf/hypr/.cache/wallpaper_config.json"),
    ]
    seen = []
    for p in paths:
        rp = os.path.realpath(p) if os.path.exists(p) else p
        if rp not in seen:
            seen.append(p)
    return seen


def _read_wallpaper_config() -> dict:
    for p in _wallpaper_config_paths():
        if os.path.isfile(p):
            try:
                with open(p, "r", encoding="utf-8") as f:
                    d = json.load(f)
                if isinstance(d, dict):
                    return d
            except Exception:
                pass
    return {}


def _write_wallpaper_config(updates: dict):
    p = os.path.join(USER_STATE_DIR, "wallpaper_config.json")
    if not os.path.isdir(USER_STATE_DIR):
        p = os.path.join(CACHE_DIR, "wallpaper_config.json")
    try:
        os.makedirs(os.path.dirname(p), exist_ok=True)
        cur = _read_wallpaper_config()
        cur.update(updates)
        with open(p, "w", encoding="utf-8") as f:
            json.dump(cur, f, indent=2)
    except Exception:
        pass


def download_thumb(url, item_id):
    """Download thumbnail and return local file path or original url on failure."""
    if not url:
        return ""
    digest = hashlib.sha1(url.encode()).hexdigest()[:10]
    local_path = os.path.join(THUMB_CACHE_DIR, f"wh_{item_id}_{digest}.jpg")
    if os.path.exists(local_path) and os.path.getsize(local_path) > 1000:
        return local_path

    try:
        r = requests.get(url, headers={"User-Agent": USER_AGENT}, timeout=8)
        if r.status_code == 200 and len(r.content) > 1000:
            with open(local_path, "wb") as f:
                f.write(r.content)
            return local_path
    except Exception:
        pass
    return url


def search_wallhaven(query="", sorting="toplist", categories="110", resolution="all", page=1):
    """Query Wallhaven API, download thumbnails in parallel, and return item list."""
    query_clean = str(query or "").strip()

    # Categories: fallback to 110 if all toggles off or empty
    cat_str = str(categories).strip() if categories else "110"
    if cat_str in ("000", ""):
        cat_str = "110"

    # Sorting normalization
    sort_raw = str(sorting or "").strip().lower()
    if query_clean:
        # Text searches default to relevance unless user explicitly picked another mode
        if sort_raw in ("toplist", "relevance", ""):
            sort_mode = "relevance"
        elif sort_raw in ("latest", "new"):
            sort_mode = "date_added"
        elif sort_raw in ("hot", "views", "favorites", "random"):
            sort_mode = sort_raw
        else:
            sort_mode = "relevance"
    else:
        # Browse mode without search query
        if sort_raw in ("latest", "new"):
            sort_mode = "date_added"
        elif sort_raw in ("hot", "views", "favorites", "random", "toplist"):
            sort_mode = sort_raw
        else:
            sort_mode = "toplist"

    params = {
        "q": query_clean,
        "sorting": sort_mode,
        "categories": cat_str,
        "purity": "100",  # Strict SFW
        "page": page or 1
    }

    # Only limit to monthly top range when browsing Toplist with NO text query
    if sort_mode == "toplist" and not query_clean:
        params["topRange"] = "1M"

    # Resolution handling
    if resolution:
        res_clean = str(resolution).strip().lower()
        if res_clean not in ("all", "all res", ""):
            if "21:9" in res_clean or "ultrawide" in res_clean:
                params["ratios"] = "21x9"
            elif "4k" in res_clean:
                params["atleast"] = "3840x2160"
            elif "1440p" in res_clean:
                params["atleast"] = "2560x1440"
            elif "1080p" in res_clean:
                params["atleast"] = "1920x1080"
            elif "x" in res_clean:
                params["resolutions"] = resolution.strip()

    headers = {"User-Agent": USER_AGENT}
    try:
        r = requests.get(f"{WALLHAVEN_API_BASE}/search", headers=headers, params=params, timeout=12)
        if r.status_code != 200:
            sys.stderr.write(f"Wallhaven API returned status code {r.status_code}\n")
            return []
        data = r.json().get("data", [])

        # Smart fallback: if a text search returned 0 results with restrictive categories (e.g. 100),
        # retry across all categories (111) so user query doesn't produce an empty result due to toggles.
        if not data and query_clean and cat_str != "111":
            retry_params = dict(params)
            retry_params["categories"] = "111"
            r2 = requests.get(f"{WALLHAVEN_API_BASE}/search", headers=headers, params=retry_params, timeout=12)
            if r2.status_code == 200:
                data = r2.json().get("data", [])

        if not data:
            return []

        raw_items = []
        for x in data:
            if str(x.get("purity", "")).lower() != "sfw":
                continue
            item_id = str(x.get("id", ""))
            full_url = x.get("path", "")
            thumbs = x.get("thumbs", {})
            thumb_url = thumbs.get("large") or thumbs.get("small") or thumbs.get("original") or full_url
            raw_items.append({
                "id": item_id,
                "title": f"wallhaven-{item_id}",
                "path": full_url,
                "url": full_url,
                "thumb": thumb_url
            })

        # Download thumbnails concurrently with ThreadPoolExecutor
        def fetch_item_thumb(item):
            local_thumb = download_thumb(item["thumb"], item["id"])
            source_uri = ("file://" + local_thumb) if local_thumb.startswith("/") else local_thumb
            item["source"] = source_uri
            return item

        with ThreadPoolExecutor(max_workers=8) as executor:
            items = list(executor.map(fetch_item_thumb, raw_items))

        return items
    except Exception as e:
        sys.stderr.write(f"Search error: {e}\n")
        return []


def download_and_apply(url, variant=""):
    """Download Wallhaven wallpaper into persistent user state and set it via Wallpaper.sh."""
    if not url:
        return False
    ensure_wallhaven_storage()
    remote_url = ""
    if url.startswith("file://"):
        local_path = url[7:]
    elif url.startswith("/"):
        local_path = url
    else:
        remote_url = url
        # Download full wallpaper into persistent ~/.local/share/hyprconf/wallhaven
        filename = os.path.basename(url.split("?")[0])
        local_path = os.path.join(WALLPAPER_SAVE_DIR, filename)
        if not (os.path.exists(local_path) and os.path.getsize(local_path) > 10000):
            try:
                subprocess.run(
                    ["notify-send", "-a", "Hyprconf", "Wallhaven", f"Downloading {filename}..."],
                    check=False
                )
                r = requests.get(url, headers={"User-Agent": USER_AGENT}, timeout=30)
                if r.status_code == 200 and len(r.content) > 10000:
                    with open(local_path, "wb") as f:
                        f.write(r.content)
                else:
                    subprocess.run(
                        ["notify-send", "-a", "Hyprconf", "Wallhaven Error", f"Download failed (HTTP {r.status_code})"],
                        check=False
                    )
                    return False
            except Exception as e:
                sys.stderr.write(f"Download error: {e}\n")
                subprocess.run(
                    ["notify-send", "-a", "Hyprconf", "Wallhaven Error", f"Download error: {e}"],
                    check=False
                )
                return False

    wh_id = _extract_wallhaven_id(local_path) or _extract_wallhaven_id(remote_url)
    meta = {
        "last_wallpaper": os.path.realpath(local_path),
        "last_wallpaper_name": os.path.splitext(os.path.basename(local_path))[0],
    }
    if wh_id:
        meta["wallhaven_id"] = wh_id
    if remote_url:
        meta["wallhaven_url"] = remote_url
    _write_wallpaper_config(meta)

    # Apply through Wallpaper.sh
    script_path = os.path.expanduser("~/.hyprconf/hypr/scripts/sh/Wallpaper.sh")
    cmd = ["bash", script_path]
    if variant:
        cmd.extend(["--variant", variant])
    cmd.append(local_path)
    subprocess.run(cmd)

    subprocess.run(
        ["notify-send", "-a", "Hyprconf", "Wallpaper Set", f"Applied: {os.path.basename(local_path)}"],
        check=False
    )
    print(f"SUCCESS: {local_path}")
    return True


def restore_wallhaven(url="", wallhaven_id="", apply_wall=False, variant=""):
    """Locate or re-download the saved Wallhaven (or custom) wallpaper and return local path."""
    ensure_wallhaven_storage()
    cfg = _read_wallpaper_config()

    saved_url = (url or cfg.get("wallhaven_url") or "").strip()
    saved_last = str(cfg.get("last_wallpaper") or "").strip()
    saved_name = str(cfg.get("last_wallpaper_name") or "").strip()

    # Check symlink target & .wallpaper sentinel as additional clues
    cache_link = os.path.join(CACHE_DIR, "current_wallpaper.png")
    if os.path.islink(cache_link):
        link_target = os.readlink(cache_link)
        if not saved_name:
            saved_name = os.path.splitext(os.path.basename(link_target))[0]
        if not saved_last:
            saved_last = link_target

    sentinel = os.path.join(CACHE_DIR, ".wallpaper")
    if not saved_name and os.path.isfile(sentinel):
        try:
            saved_name = open(sentinel, "r", encoding="utf-8").read().strip()
        except Exception:
            pass

    wh_id = (
        wallhaven_id.strip().lower()
        or str(cfg.get("wallhaven_id") or "").strip().lower()
        or _extract_wallhaven_id(saved_url)
        or _extract_wallhaven_id(saved_last)
        or _extract_wallhaven_id(saved_name)
    )

    # 1. Search local & backup directories before attempting network fetch
    candidates = []
    if saved_last:
        candidates.append(saved_last)
    if saved_url:
        candidates.append(os.path.join(WALLPAPER_SAVE_DIR, os.path.basename(saved_url.split("?")[0])))

    search_dirs = [
        WALLPAPER_SAVE_DIR,
        LEGACY_WALLHAVEN_DIR,
        os.path.expanduser("~/.hyprconf/hypr/Wallpaper"),
        os.path.expanduser(f"~/.backup_hyprconf-{os.getenv('USER', '')}/.hyprconf/hypr/Wallpaper/wallhaven"),
        os.path.expanduser(f"~/.backup_hyprconf-{os.getenv('USER', '')}/.hyprconf/hypr/Wallpaper"),
    ]
    names_to_match = [n for n in (f"wallhaven-{wh_id}" if wh_id else "", saved_name) if n]
    for sdir in search_dirs:
        if not os.path.isdir(sdir):
            continue
        for fn in os.listdir(sdir):
            stem, ext = os.path.splitext(fn)
            if ext.lower() in (".jpg", ".jpeg", ".png", ".webp"):
                if stem in names_to_match or (saved_last and fn == os.path.basename(saved_last)):
                    candidates.append(os.path.join(sdir, fn))

    local_path = ""
    for c in candidates:
        if c and os.path.isfile(c) and os.path.getsize(c) > 10000:
            # Copy into persistent WALLPAPER_SAVE_DIR if it was rescued from backup/legacy dir
            if wh_id and os.path.dirname(os.path.realpath(c)) != os.path.realpath(WALLPAPER_SAVE_DIR):
                dest = os.path.join(WALLPAPER_SAVE_DIR, os.path.basename(c))
                try:
                    if not os.path.exists(dest):
                        shutil.copy2(c, dest)
                    local_path = dest
                except Exception:
                    local_path = c
            else:
                local_path = c
            break

    # 2. If missing locally, re-download from Wallhaven URL or API by wallhaven_id
    if not local_path and (saved_url or wh_id):
        dl_url = saved_url
        if not dl_url and wh_id:
            try:
                api_res = requests.get(
                    f"{WALLHAVEN_API_BASE}/w/{wh_id}",
                    headers={"User-Agent": USER_AGENT},
                    timeout=10,
                )
                if api_res.status_code == 200:
                    dl_url = api_res.json().get("data", {}).get("path", "")
            except Exception:
                dl_url = ""

        if dl_url:
            fname = os.path.basename(dl_url.split("?")[0]) or f"wallhaven-{wh_id}.jpg"
            dest = os.path.join(WALLPAPER_SAVE_DIR, fname)
            try:
                r = requests.get(dl_url, headers={"User-Agent": USER_AGENT}, timeout=25)
                if r.status_code == 200 and len(r.content) > 10000:
                    with open(dest, "wb") as f:
                        f.write(r.content)
                    local_path = dest
                    saved_url = dl_url
            except Exception:
                pass

    if not local_path or not os.path.isfile(local_path):
        return ""

    meta = {
        "last_wallpaper": os.path.realpath(local_path),
        "last_wallpaper_name": os.path.splitext(os.path.basename(local_path))[0],
    }
    if wh_id:
        meta["wallhaven_id"] = wh_id
    if saved_url:
        meta["wallhaven_url"] = saved_url
    _write_wallpaper_config(meta)

    if apply_wall:
        script_path = os.path.expanduser("~/.hyprconf/hypr/scripts/sh/Wallpaper.sh")
        cmd = ["bash", script_path]
        if variant:
            cmd.extend(["--variant", variant])
        cmd.append(local_path)
        subprocess.run(cmd)

    return local_path


def main():
    parser = argparse.ArgumentParser(description="Wallhaven Quickshell Bridge")
    sub = parser.add_subparsers(dest="action")

    # Search
    p_search = sub.add_parser("search")
    p_search.add_argument("query_pos", nargs="?", default="", help="Optional positional query")
    p_search.add_argument("--query", default="")
    p_search.add_argument("--sorting", default="")
    p_search.add_argument("--categories", default="110")
    p_search.add_argument("--resolution", default="all")
    p_search.add_argument("--page", type=int, default=1)

    # Apply
    p_apply = sub.add_parser("apply")
    p_apply.add_argument("--url", required=True)
    p_apply.add_argument("--variant", default="")

    # Restore
    p_restore = sub.add_parser("restore")
    p_restore.add_argument("--url", default="")
    p_restore.add_argument("--id", default="")
    p_restore.add_argument("--variant", default="")
    p_restore.add_argument("--no-apply", action="store_true")

    args = parser.parse_args()

    if args.action == "search":
        q = (args.query or args.query_pos or "").strip()
        results = search_wallhaven(
            query=q,
            sorting=args.sorting,
            categories=args.categories,
            resolution=args.resolution,
            page=args.page
        )
        print(json.dumps(results))
    elif args.action == "apply":
        ok = download_and_apply(args.url, variant=args.variant)
        sys.exit(0 if ok else 1)
    elif args.action == "restore":
        path = restore_wallhaven(
            url=args.url,
            wallhaven_id=args.id,
            apply_wall=not args.no_apply,
            variant=args.variant,
        )
        if path:
            print(path)
            sys.exit(0)
        sys.exit(1)
    else:
        parser.print_help()


if __name__ == "__main__":
    main()
