#!/usr/bin/env python3
"""
hypr-colors.py — Autonomous Theme Extractor & Desktop Color Synchronizer.
Extracts vibrant obsidian palettes directly from wallpapers using Pillow,
synchronizes Theme.qml, qmldir, and colors.json across all Quickshell subprojects,
and triggers live reloads for Hyprland, Kitty, and Qt/KDE apps.
"""

import json
import os
import re
import sys
import fcntl
import colorsys
import subprocess
from pathlib import Path
from PIL import Image

HOME = os.getenv("HOME", str(Path.home()))
LOCAL_CACHE = Path(HOME) / ".local" / "share" / "hyprconf" / ".cache"
CACHE_DIR = LOCAL_CACHE if (LOCAL_CACHE.exists() or LOCAL_CACHE.parent.exists()) else (Path(HOME) / ".hyprconf" / "hypr" / ".cache")
LEGACY_CACHE = Path(HOME) / ".hyprconf" / "hypr" / ".cache"
CURRENT_WALLPAPER = LOCAL_CACHE / "current_wallpaper.png"


def resolve_current_wallpaper():
    for candidate in (LOCAL_CACHE / "current_wallpaper.png", LEGACY_CACHE / "current_wallpaper.png"):
        if candidate.exists():
            try:
                return str(candidate.resolve())
            except Exception:
                return str(candidate)
    return None
SCRIPTS_DIR = Path(HOME) / ".hyprconf/hypr/scripts"
COLORS_SH = SCRIPTS_DIR / "sh/colors.sh"
QS_DIR = Path(HOME) / ".hyprconf/quickshell"


def get_lock_file() -> Path:
    """Return a user-isolated lock path to prevent multi-user permission collisions."""
    runtime_dir = os.environ.get("XDG_RUNTIME_DIR")
    if runtime_dir and Path(runtime_dir).is_dir():
        return Path(runtime_dir) / "hypr_colors_sync.lock"
    uid = os.getuid()
    tmp_path = Path(f"/tmp/hypr_colors_sync_{uid}.lock")
    try:
        tmp_path.touch(exist_ok=True)
        return tmp_path
    except Exception:
        fallback = CACHE_DIR / "hypr_colors_sync.lock"
        fallback.parent.mkdir(parents=True, exist_ok=True)
        return fallback


def rgb_to_hex(r, g, b):
    return f"#{int(max(0, min(255, r))):02x}{int(max(0, min(255, g))):02x}{int(max(0, min(255, b))):02x}"


ALL_VARIANTS = ("vibrant", "muted", "expressive", "warm", "cool", "pastel", "original")


def hex_to_rgb(hex_str):
    h = str(hex_str).lstrip("#")
    if len(h) != 6:
        return (22, 24, 32)
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hls_to_hex(h, l, s):
    r, g, b = colorsys.hls_to_rgb(
        h % 1.0,
        max(0.0, min(1.0, l)),
        max(0.0, min(1.0, s)),
    )
    return rgb_to_hex(round(r * 255), round(g * 255), round(b * 255))


def blend_rgb(rgb_a, rgb_b, t):
    t = max(0.0, min(1.0, t))
    return tuple(round(rgb_a[i] * (1.0 - t) + rgb_b[i] * t) for i in range(3))


def blend_hex(hex_a, hex_b, t):
    return rgb_to_hex(*blend_rgb(hex_to_rgb(hex_a), hex_to_rgb(hex_b), t))


def relative_luminance(hex_str):
    def _lin(c):
        v = c / 255.0
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4

    r, g, b = hex_to_rgb(hex_str)
    return 0.2126 * _lin(r) + 0.7152 * _lin(g) + 0.0722 * _lin(b)


def contrast_ratio(hex_a, hex_b):
    la = relative_luminance(hex_a)
    lb = relative_luminance(hex_b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def pick_on_color(bg_hex, dark_hex, light_hex):
    return dark_hex if contrast_ratio(bg_hex, dark_hex) >= contrast_ratio(bg_hex, light_hex) else light_hex


def hue_diff(h1, h2):
    d = abs((h1 % 1.0) - (h2 % 1.0))
    return min(d, 1.0 - d)


def lerp_hue(h_from, h_to, t):
    d = ((h_to % 1.0) - (h_from % 1.0) + 0.5) % 1.0 - 0.5
    return (h_from + d * t) % 1.0


def tint_color(hex_str, lum_factor=1.15):
    """Adjust color luminance while keeping hue and saturation."""
    try:
        r, g, b = hex_to_rgb(hex_str)
        hls_h, hls_l, hls_s = colorsys.rgb_to_hls(r / 255.0, g / 255.0, b / 255.0)
        new_l = max(0.0, min(1.0, hls_l * lum_factor))
        return hls_to_hex(hls_h, new_l, hls_s)
    except Exception:
        return hex_str


def _extract_image_clusters(wallpaper_path):
    """Extract distinct chromatic clusters from a wallpaper sorted by prominence."""
    img = Image.open(wallpaper_path).convert("RGB")
    img.thumbnail((320, 320))
    colors_list = img.getcolors(maxcolors=200000)
    if not colors_list:
        q = img.convert("P", palette=Image.ADAPTIVE, colors=64)
        pal = q.getpalette()[:192]
        colors_list = []
        for count, idx in q.getcolors(maxcolors=256):
            colors_list.append((count, (pal[idx * 3], pal[idx * 3 + 1], pal[idx * 3 + 2])))

    # 1. Cluster image pixels into 24 distinct hue sectors (15 deg each)
    sectors = {}
    for count, (r, g, b) in colors_list:
        h, l, s = colorsys.rgb_to_hls(r / 255.0, g / 255.0, b / 255.0)
        if s >= 0.08 and 0.08 <= l <= 0.92:
            bin_idx = int(h * 24) % 24
            if bin_idx not in sectors:
                sectors[bin_idx] = {"pixels": 0, "samples": []}
            sectors[bin_idx]["pixels"] += count
            sectors[bin_idx]["samples"].append((count, r, g, b, h, l, s))

    # 2. Extract distinct color clusters with ~25 deg minimum separation
    distinct_clusters = []
    for _, data in sorted(sectors.items(), key=lambda x: x[1]["pixels"], reverse=True):
        data["samples"].sort(key=lambda x: x[6] * (x[0] ** 0.4), reverse=True)
        top = data["samples"][0]
        h = top[4]
        if any(hue_diff(h, prev["h"]) < 0.07 for prev in distinct_clusters):
            continue
        distinct_clusters.append({
            "h": top[4],
            "l": top[5],
            "s": top[6],
            "rgb": (top[1], top[2], top[3]),
            "pixels": data["pixels"],
        })

    if not distinct_clusters:
        distinct_clusters = [{
            "h": 0.60,
            "l": 0.56,
            "s": 0.70,
            "rgb": (92, 148, 250),
            "pixels": 1000,
        }]

    return distinct_clusters


def _derive_palette_from_clusters(distinct_clusters, variant="vibrant"):
    """Build foreground-matched dark UI, semantic, and ANSI tokens from image clusters."""
    dom_cluster = distinct_clusters[0]
    dom_h = dom_cluster["h"]
    var = (variant or "vibrant").lower()

    # 3. Derive Primary, Secondary, and chosen tonal hue based on requested variant
    if var == "original":
        h, l, s = dom_cluster["h"], dom_cluster["l"], dom_cluster["s"]
        primary = hls_to_hex(h, min(0.72, max(0.55, l)), min(0.92, max(0.28, s)))

        sec_cluster = distinct_clusters[1] if len(distinct_clusters) > 1 else dom_cluster
        sh, sl, ss = sec_cluster["h"], sec_cluster["l"], sec_cluster["s"]
        if hue_diff(sh, h) < 0.06:
            sh = (h + 0.14) % 1.0
        secondary = hls_to_hex(sh, min(0.70, max(0.53, sl)), min(0.88, max(0.28, ss)))
        chosen_hue = h

    elif var == "muted":
        h = dom_cluster["h"]
        primary = hls_to_hex(h, 0.58, min(0.45, max(0.24, dom_cluster["s"] * 1.05)))

        sec_cluster = distinct_clusters[1] if len(distinct_clusters) > 1 else dom_cluster
        sh = sec_cluster["h"]
        if hue_diff(sh, h) < 0.06:
            sh = (h + 0.12) % 1.0
        secondary = hls_to_hex(sh, 0.54, min(0.40, max(0.22, sec_cluster["s"] * 0.95)))
        chosen_hue = h

    elif var == "expressive":
        expr_cands = [c for c in distinct_clusters if hue_diff(c["h"], dom_h) >= 0.16]
        target_cluster = expr_cands[0] if expr_cands else (distinct_clusters[1] if len(distinct_clusters) > 1 else dom_cluster)
        h = target_cluster["h"]
        if target_cluster == dom_cluster and len(distinct_clusters) == 1:
            h = (dom_h + 0.33) % 1.0
        primary = hls_to_hex(h, 0.63, min(0.95, max(0.68, target_cluster["s"] * 2.1)))

        sec_h = (h + 0.12) % 1.0
        secondary = hls_to_hex(sec_h, 0.60, 0.72)
        chosen_hue = h

    elif var == "warm":
        warm_sorted = sorted(distinct_clusters, key=lambda c: hue_diff(c["h"], 0.08))
        warm_cluster = warm_sorted[0]
        h = warm_cluster["h"]
        if hue_diff(h, 0.08) > 0.28:
            h = 0.08
        primary = hls_to_hex(h, 0.63, min(0.95, max(0.68, warm_cluster["s"] * 2.2)))

        sec_h = (h + 0.07) % 1.0
        secondary = hls_to_hex(sec_h, 0.60, 0.72)
        chosen_hue = h

    elif var == "cool":
        cool_sorted = sorted(distinct_clusters, key=lambda c: hue_diff(c["h"], 0.58))
        cool_cluster = cool_sorted[0]
        h = cool_cluster["h"]
        if hue_diff(h, 0.58) > 0.28:
            h = 0.58
        primary = hls_to_hex(h, 0.63, min(0.95, max(0.68, cool_cluster["s"] * 2.2)))

        sec_h = (h + 0.10) % 1.0
        secondary = hls_to_hex(sec_h, 0.60, 0.72)
        chosen_hue = h

    elif var == "pastel":
        fs_cands = [c for c in distinct_clusters if hue_diff(c["h"], dom_h) >= 0.18]
        target_cluster = fs_cands[0] if fs_cands else (distinct_clusters[1] if len(distinct_clusters) > 1 else dom_cluster)
        h = target_cluster["h"]
        primary = hls_to_hex(h, 0.75, min(0.68, max(0.45, target_cluster["s"] * 1.55)))

        sec_h = (h + 0.09) % 1.0
        secondary = hls_to_hex(sec_h, 0.71, 0.50)
        chosen_hue = h

    else:
        vib_cluster = sorted(distinct_clusters, key=lambda c: c["s"] * 2.0 + (c["pixels"] ** 0.15), reverse=True)[0]
        h = vib_cluster["h"]
        primary = hls_to_hex(h, 0.62, min(0.96, max(0.70, vib_cluster["s"] * 2.2)))

        sec_cluster = distinct_clusters[1] if len(distinct_clusters) > 1 else vib_cluster
        sh = sec_cluster["h"]
        if hue_diff(sh, h) < 0.08:
            sh = (h + 0.12) % 1.0
        secondary = hls_to_hex(sh, 0.60, min(0.92, max(0.64, sec_cluster["s"] * 1.9)))
        chosen_hue = h

    # 3b. Derive a distinct 3rd accent from remaining wallpaper clusters or split-complement
    pr, pg, pb = hex_to_rgb(primary)
    sr, sg, sb = hex_to_rgb(secondary)
    prim_h = colorsys.rgb_to_hls(pr / 255.0, pg / 255.0, pb / 255.0)[0]
    sec_h = colorsys.rgb_to_hls(sr / 255.0, sg / 255.0, sb / 255.0)[0]
    tert_cands = [c for c in distinct_clusters if hue_diff(c["h"], prim_h) >= 0.11 and hue_diff(c["h"], sec_h) >= 0.11]
    if tert_cands:
        th = tert_cands[0]["h"]
        ts = min(0.75, max(0.42, tert_cands[0]["s"] * 1.6))
    else:
        th = (chosen_hue + 0.42) % 1.0
        ts = 0.58 if var not in ("muted", "pastel") else 0.44
    tertiary = hls_to_hex(th, 0.66 if var != "pastel" else 0.74, ts)

    # 4. Foreground-matched dark tonal scale directly anchored to chosen_hue
    fg_hue = chosen_hue
    fg_sat = 0.14 if var in ("muted", "pastel") else 0.22
    foreground = hls_to_hex(fg_hue, 0.93, fg_sat)
    inactive_tab_fg = hls_to_hex(fg_hue, 0.72, fg_sat * 0.85)

    dark_sat = 0.20 if var == "muted" else (0.24 if var == "pastel" else 0.30)
    background = hls_to_hex(fg_hue, 0.095, dark_sat)
    surface = hls_to_hex(fg_hue, 0.135, max(0.16, dark_sat - 0.03))
    color0 = hls_to_hex(fg_hue, 0.195, max(0.14, dark_sat - 0.07))
    muted = hls_to_hex(fg_hue, 0.48, 0.18 if var != "muted" else 0.13)

    # 5. Contrast-guaranteed foreground text on primary/secondary/error surfaces
    accent = primary
    on_primary = pick_on_color(primary, background, foreground)
    on_secondary = pick_on_color(secondary, background, foreground)
    error = hls_to_hex(lerp_hue(0.975, chosen_hue, 0.08), 0.66, 0.80 if var != "muted" else 0.60)
    on_error = pick_on_color(error, background, foreground)

    # 6. Harmonized ANSI palette (distinct semantic terminal colors gently aligned with palette)
    ansi_sat = 0.62 if var == "muted" else (0.64 if var == "pastel" else 0.78)
    ansi_hi_sat = min(0.92, ansi_sat + 0.06)

    color1 = error
    color9 = hls_to_hex(lerp_hue(0.975, chosen_hue, 0.08), 0.73, ansi_hi_sat)

    green_h = lerp_hue(0.39, chosen_hue, 0.10)
    color2 = hls_to_hex(green_h, 0.66, ansi_sat * 0.90)
    color10 = hls_to_hex(green_h, 0.73, ansi_hi_sat * 0.92)

    yellow_h = lerp_hue(0.11, chosen_hue, 0.08)
    color3 = hls_to_hex(yellow_h, 0.70, ansi_sat)
    color11 = hls_to_hex(yellow_h, 0.77, ansi_hi_sat)

    blue_h = prim_h if 0.52 <= prim_h <= 0.72 else lerp_hue(0.60, chosen_hue, 0.14)
    color4 = primary if 0.52 <= prim_h <= 0.72 else hls_to_hex(blue_h, 0.67, ansi_sat)
    color12 = tint_color(color4, 1.10) if relative_luminance(color4) < 0.45 else color4

    mag_h = sec_h if 0.73 <= sec_h <= 0.95 else lerp_hue(0.79, chosen_hue, 0.14)
    color5 = secondary if 0.73 <= sec_h <= 0.95 else hls_to_hex(mag_h, 0.68, ansi_sat)
    color13 = tint_color(color5, 1.10) if relative_luminance(color5) < 0.45 else color5

    cyan_h = prim_h if 0.45 <= prim_h < 0.52 else (sec_h if 0.45 <= sec_h < 0.52 else lerp_hue(0.50, chosen_hue, 0.14))
    color6 = primary if 0.45 <= prim_h < 0.52 else hls_to_hex(cyan_h, 0.67, ansi_sat * 0.92)
    color14 = tint_color(color6, 1.10) if relative_luminance(color6) < 0.45 else color6

    color15 = hls_to_hex(fg_hue, 0.97, 0.22)

    colors = {
        "primary": primary,
        "secondary": secondary,
        "tertiary": tertiary,
        "accent": accent,
        "surface": surface,
        "background": background,
        "foreground": foreground,
        "on_primary": on_primary,
        "on_secondary": on_secondary,
        "on_surface": foreground,
        "error": error,
        "on_error": on_error,
        "muted": muted,
        "color0": color0,
        "color1": color1,
        "color2": color2,
        "color3": color3,
        "color4": color4,
        "color5": color5,
        "color6": color6,
        "color7": foreground,
        "color8": muted,
        "color9": color9,
        "color10": color10,
        "color11": color11,
        "color12": color12,
        "color13": color13,
        "color14": color14,
        "color15": color15,
        "cursor": foreground,
        "cursor_text_color": background,
        "selection_foreground": foreground,
        "selection_background": color0,
        "active_border_color": primary,
        "inactive_border_color": color0,
        "url_color": primary,
        "active_tab_foreground": on_primary,
        "active_tab_background": primary,
        "inactive_tab_foreground": inactive_tab_fg,
        "inactive_tab_background": color0,
        "cursor_trail_color": primary,
        "variant": var,
    }
    return colors


def extract_wallpaper_palette(wallpaper_path, variant="vibrant"):
    """Extract a harmonized obsidian color scheme directly from a wallpaper."""
    try:
        distinct_clusters = _extract_image_clusters(wallpaper_path)
        return _derive_palette_from_clusters(distinct_clusters, variant=variant)
    except Exception as e:
        print(f"Warning: Failed to extract palette from {wallpaper_path}: {e}", file=sys.stderr)
        return None


def _build_preview_payload(wallpaper_path, distinct_clusters, variant):
    palette = _derive_palette_from_clusters(distinct_clusters, variant=variant)
    raw_swatches = [
        rgb_to_hex(*c["rgb"])
        for c in distinct_clusters[:6]
    ]
    swatches = [
        {"color": palette["background"], "label": "BG"},
        {"color": palette["surface"], "label": "Surface"},
        {"color": palette["primary"], "label": "Primary"},
        {"color": palette["secondary"], "label": "Secondary"},
        {"color": palette["tertiary"], "label": "Accent"},
        {"color": palette["foreground"], "label": "FG"},
    ]
    return {
        "variant": palette["variant"],
        "background": palette["background"],
        "surface": palette["surface"],
        "color0": palette["color0"],
        "muted": palette["muted"],
        "primary": palette["primary"],
        "secondary": palette["secondary"],
        "tertiary": palette["tertiary"],
        "accent": palette["accent"],
        "foreground": palette["foreground"],
        "error": palette["error"],
        "swatches": swatches,
        "wallpaper_colors": raw_swatches,
    }


def extract_wallpaper_preview(wallpaper_path, variant="vibrant", all_variants=False):
    """Fast read-only palette preview payload for UI wallpaper browsers."""
    try:
        distinct_clusters = _extract_image_clusters(wallpaper_path)
        if all_variants:
            variants_map = {}
            for var_name in ALL_VARIANTS:
                variants_map[var_name] = _build_preview_payload(wallpaper_path, distinct_clusters, var_name)
            return {
                "path": str(wallpaper_path),
                "variants": variants_map,
            }
        payload = _build_preview_payload(wallpaper_path, distinct_clusters, variant or "vibrant")
        payload["path"] = str(wallpaper_path)
        return payload
    except Exception as e:
        fb = get_fallback_colors()
        return {
            "path": str(wallpaper_path),
            "variant": (variant or "vibrant").lower(),
            "error_msg": str(e),
            "background": fb["background"],
            "surface": fb["surface"],
            "primary": fb["primary"],
            "secondary": fb["secondary"],
            "tertiary": fb.get("tertiary", fb["secondary"]),
            "foreground": fb["foreground"],
            "swatches": [
                {"color": fb["background"], "label": "BG"},
                {"color": fb["surface"], "label": "Surface"},
                {"color": fb["primary"], "label": "Primary"},
                {"color": fb["secondary"], "label": "Secondary"},
                {"color": fb.get("tertiary", fb["secondary"]), "label": "Accent"},
                {"color": fb["foreground"], "label": "FG"},
            ],
            "wallpaper_colors": [],
        }


def get_fallback_colors():
    """Default obsidian dark theme colors when no wallpaper is available."""
    colors_file = QS_DIR / "colors.json"
    if colors_file.exists():
        try:
            return json.loads(colors_file.read_text())
        except Exception:
            pass

    return {
        "primary": "#58a6ff",
        "secondary": "#8980f5",
        "tertiary": "#4ad9c8",
        "accent": "#58a6ff",
        "surface": "#1e222d",
        "background": "#161922",
        "foreground": "#eceff6",
        "on_primary": "#161922",
        "on_secondary": "#161922",
        "on_surface": "#eceff6",
        "error": "#f4637d",
        "on_error": "#161922",
        "muted": "#6c7388",
    }


def generate_hypr_lua(colors, dual_tone=None):
    """Write hypr/theme.lua so Hyprland window borders stay synchronized."""
    theme_file = Path(HOME) / ".hyprconf/hypr/theme.lua"
    legacy_noctalia = Path(HOME) / ".hyprconf/hypr/noctalia.lua"
    legacy_config_noctalia = Path(HOME) / ".config/hypr/noctalia.lua"

    if dual_tone is None:
        dual_tone = get_dual_tone_border()

    active_border_expr = "{ colors = {primary, tertiary}, angle = 45 }" if dual_tone else "primary"
    group_border_expr = "{ colors = {primary, secondary}, angle = 45 }" if dual_tone else "primary"

    def strip_hash(h):
        return str(h).lstrip("#")

    content = f"""-- Auto-generated by hypr-colors.py

local primary = "rgb({strip_hash(colors.get('primary', '#67aae4'))})"
local tertiary = "rgb({strip_hash(colors.get('tertiary', colors.get('secondary', '#e96779')))})"
local surface = "rgb({strip_hash(colors.get('surface', '#161f27'))})"
local inactive_border = "rgb({strip_hash(colors.get('inactive_border_color', colors.get('color0', '#1d293f')))})"
local on_surface = "rgb({strip_hash(colors.get('on_surface', '#f2f2f3'))})"
local secondary = "rgb({strip_hash(colors.get('secondary', '#5c60d6'))})"
local on_secondary = "rgb({strip_hash(colors.get('on_secondary', '#1f1825'))})"
local error = "rgb({strip_hash(colors.get('error', '#fd4663'))})"
local on_error = "rgb({strip_hash(colors.get('on_error', '#1f1825'))})"

local function apply_theme()
    hl.config({{
        general = {{
            col = {{
                active_border = {active_border_expr},
                inactive_border = inactive_border,
            }},
        }},
        group = {{
            col = {{
                border_active = {group_border_expr},
                border_inactive = inactive_border,
                border_locked_active = error,
                border_locked_inactive = inactive_border,
            }},

            groupbar = {{
                col = {{
                    active = secondary,
                    inactive = surface,
                    locked_active = error,
                    locked_inactive = surface,
                }},
                text_color = on_secondary,
                text_color_inactive = on_surface,
                text_color_locked_active = on_error,
                text_color_locked_inactive = on_surface,
            }},
        }},
    }})
end

return {{
    colors = {{
        primary = primary,
        tertiary = tertiary,
        surface = surface,
        inactive_border = inactive_border,
        on_surface = on_surface,
        secondary = secondary,
        on_secondary = on_secondary,
        error = error,
        on_error = on_error,
    }},
    apply_theme = apply_theme
}}
"""
    try:
        theme_file.parent.mkdir(parents=True, exist_ok=True)
        theme_file.write_text(content)
        legacy_noctalia.unlink(missing_ok=True)
        legacy_config_noctalia.unlink(missing_ok=True)
        print(f"Hyprland theme updated: {theme_file}")
    except Exception as e:
        print(f"Warning: Failed writing theme.lua: {e}", file=sys.stderr)


def generate_kitty_conf(colors):
    """Write kitty/themes/theme.conf so Kitty stays synchronized."""
    theme_file = Path(HOME) / ".hyprconf/kitty/themes/theme.conf"
    colors_kitty = Path(HOME) / ".hyprconf/kitty/colors-kitty.conf"
    noctalia_file = Path(HOME) / ".hyprconf/kitty/themes/noctalia.conf"
    lines = []
    for i in range(16):
        key = f"color{i}"
        val = colors.get(key, "#f2f2f3")
        lines.append(f"{key} {val}")
    lines.append("")
    for k in [
        ("cursor", colors.get("cursor", "#f2f2f3")),
        ("cursor_text_color", colors.get("cursor_text_color", colors.get("background", "#161f27"))),
        ("background", colors.get("background", "#161f27")),
        ("foreground", colors.get("foreground", "#f2f2f3")),
        ("selection_foreground", colors.get("selection_foreground", "#afb3b6")),
        ("selection_background", colors.get("selection_background", colors.get("color0", "#1d2a34"))),
        ("active_border_color", colors.get("primary", "#67aae4")),
        ("inactive_border_color", colors.get("color0", "#1d2a34")),
        ("url_color", colors.get("primary", "#67aae4")),
        ("active_tab_foreground", colors.get("on_primary", "#1f1825")),
        ("active_tab_background", colors.get("primary", "#67aae4")),
        ("inactive_tab_foreground", colors.get("inactive_tab_foreground", "#afb3b6")),
        ("inactive_tab_background", colors.get("color0", "#1d2a34")),
        ("cursor_trail_color", colors.get("cursor_trail_color", colors.get("primary", "#67aae4"))),
    ]:
        lines.append(f"{k[0]:24} {k[1]}")
    content = "\n".join(lines) + "\n"
    try:
        theme_file.parent.mkdir(parents=True, exist_ok=True)
        theme_file.write_text(content)
        colors_kitty.parent.mkdir(parents=True, exist_ok=True)
        colors_kitty.write_text(content)
        noctalia_file.unlink(missing_ok=True)
        print(f"Kitty theme updated: {theme_file}")
    except Exception as e:
        print(f"Warning: Failed writing kitty theme.conf: {e}", file=sys.stderr)


def reload_kitty_instances(theme_file: Path):
    """Broadcast new colors to all running Kitty instances via UNIX domain sockets."""
    import glob
    sockets = set()
    xdg_runtime = os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
    if os.path.isdir(xdg_runtime):
        sockets.update(glob.glob(f"{xdg_runtime}/kitty*"))
    sockets.update(glob.glob("/tmp/kitty*"))

    active_sockets = []
    theme_str = str(theme_file)

    for sock in sockets:
        if not os.path.exists(sock):
            continue
        try:
            res = subprocess.run(
                ["kitty", "@", "--to", f"unix:{sock}", "set-colors", "--all", "--configured", theme_str],
                capture_output=True,
                text=True,
                timeout=1
            )
            if res.returncode == 0:
                active_sockets.append(sock)
            elif "connection refused" in res.stderr.lower():
                try:
                    os.remove(sock)
                except OSError:
                    pass
        except Exception:
            pass

    for sock in active_sockets:
        try:
            subprocess.run(
                ["kitty", "@", "--to", f"unix:{sock}", "load-config"],
                capture_output=True,
                timeout=1
            )
        except Exception:
            pass

    subprocess.run("pkill -SIGUSR1 -x kitty 2>/dev/null || true", shell=True)
    subprocess.run("killall -SIGUSR1 kitty 2>/dev/null || true", shell=True)


def generate_starship_theme(colors):
    """Write wallpaper palette into starship.toml if starship is installed/configured."""
    starship_conf = Path(HOME) / ".config/starship.toml"
    if not starship_conf.exists():
        return
    try:
        content = starship_conf.read_text(encoding="utf-8")
        palette_block = f"""# >>> NOCTALIA STARSHIP PALETTE >>>
# Noctalia Starship Palette
# Generated by hypr-colors.py - do not edit manually

[palettes.noctalia]
# Standard colors
blue      = "{colors.get('primary', '#67aae4')}"
red       = "{colors.get('error', colors.get('color1', '#fd4663'))}"
green     = "{colors.get('color2', '#6795e4')}"
yellow    = "{colors.get('color3', '#8072ee')}"
cyan      = "{colors.get('secondary', '#6ee7bb')}"
magenta   = "{colors.get('tertiary', '#e96eed')}"
white     = "{colors.get('foreground', '#f2f2f3')}"
black     = "{colors.get('background', '#1a2538')}"

# Extended palette (Catppuccin-compatible names)
rosewater = "{colors.get('accent', colors.get('primary', '#8072ee'))}"
flamingo  = "{colors.get('error', colors.get('color1', '#fd4663'))}"
pink      = "{colors.get('tertiary', '#93b3ec')}"
mauve     = "{colors.get('tertiary', '#93b3ec')}"
maroon    = "{colors.get('error', colors.get('color1', '#fd4663'))}"
peach     = "{colors.get('accent', '#8072ee')}"
teal      = "{colors.get('secondary', '#a196e9')}"
sky       = "{colors.get('secondary', '#a196e9')}"
sapphire  = "{colors.get('primary', '#a968ce')}"
lavender  = "{colors.get('primary', '#93b3ec')}"

# Text shades
text      = "{colors.get('foreground', '#f2f2f3')}"
subtext1  = "{colors.get('foreground', '#f2f2f3')}"
subtext0  = "{colors.get('muted', '#616771')}"

# Surface shades
overlay2  = "{colors.get('muted', '#616771')}"
overlay1  = "{colors.get('muted', '#616771')}"
overlay0  = "{colors.get('surface', '#1a2538')}"
surface2  = "{colors.get('surface', '#1a2538')}"
surface1  = "{colors.get('surface', '#1a2538')}"
surface0  = "{colors.get('background', '#131c2a')}"
base      = "{colors.get('background', '#131c2a')}"
mantle    = "{colors.get('background', '#131c2a')}"
crust     = "{colors.get('background', '#131c2a')}"
# <<< NOCTALIA STARSHIP PALETTE <<<"""

        pattern = r"# >>> NOCTALIA STARSHIP PALETTE >>>.*?# <<< NOCTALIA STARSHIP PALETTE <<<"
        if re.search(pattern, content, flags=re.DOTALL):
            new_content = re.sub(pattern, palette_block, content, flags=re.DOTALL)
        else:
            new_content = content.rstrip() + "\n\n" + palette_block + "\n"
        starship_conf.write_text(new_content, encoding="utf-8")
        print(f"Starship theme updated: {starship_conf}")
    except Exception as e:
        print(f"Warning: Failed updating starship.toml: {e}", file=sys.stderr)


def _read_hypr_visual_prefs():
    """Read live opacity & blur settings from Hyprland configs.lua / decoration.lua."""
    configs_lua = Path(HOME) / ".hyprconf/hypr/configs/configs.lua"
    deco_lua = Path(HOME) / ".hyprconf/hypr/configs/decoration.lua"
    opacity_act = 0.95
    blur_size = 4
    blur_enabled = True

    if configs_lua.is_file():
        try:
            txt = configs_lua.read_text(encoding="utf-8", errors="ignore")
            m_op = re.search(r"^\s*opacity_act\s*=\s*([0-9.]+)", txt, re.MULTILINE)
            if m_op:
                opacity_act = max(0.55, min(1.0, float(m_op.group(1))))
            m_bs = re.search(r"^\s*blur_size\s*=\s*([0-9.]+)", txt, re.MULTILINE)
            if m_bs:
                blur_size = max(0, int(round(float(m_bs.group(1)))))
        except Exception:
            pass

    if deco_lua.is_file():
        try:
            txt = deco_lua.read_text(encoding="utf-8", errors="ignore")
            m_be = re.search(r"blur\s*=\s*\{[^}]*?enabled\s*=\s*(true|false)", txt, re.DOTALL)
            if m_be:
                blur_enabled = (m_be.group(1) == "true")
        except Exception:
            pass

    if blur_size <= 0:
        blur_enabled = False
    return opacity_act, blur_enabled, blur_size


def generate_kvantum_theme(colors):
    """Generate dynamic Obsidian Glass Kvantum theme matching wallpaper palette, opacity, and blur."""
    repo_kv_dir = Path("/main/Code/shell-ninja/hyprconf-qs/config/Kvantum/Hyprconf")
    live_kv_dir = Path(HOME) / ".hyprconf/Kvantum/Hyprconf"
    cfg_kv_dir = Path(HOME) / ".config/Kvantum/Hyprconf"

    kv_tpl_path = live_kv_dir / "Hyprconf.kvconfig.tpl"
    if not kv_tpl_path.is_file():
        kv_tpl_path = repo_kv_dir / "Hyprconf.kvconfig.tpl"
    svg_tpl_path = live_kv_dir / "Hyprconf.svg.tpl"
    if not svg_tpl_path.is_file():
        svg_tpl_path = repo_kv_dir / "Hyprconf.svg.tpl"

    if not kv_tpl_path.is_file() or not svg_tpl_path.is_file():
        return

    bg = colors.get("background", "#11141c")
    surface = colors.get("surface", "#1a1f29")
    prim = colors.get("primary", "#00e5ff")
    sec = colors.get("secondary", prim)
    tert = colors.get("tertiary", sec)
    acc = colors.get("accent", prim)
    fg = colors.get("foreground", "#e9f0f1")
    on_prim = colors.get("on_primary", "#11141c")
    muted = colors.get("muted", "#7f8c9a")
    err = colors.get("error", "#f87171")
    c0 = colors.get("color0", surface)
    c2 = colors.get("color2", sec)

    bg_deep = blend_hex(bg, "#06070a", 0.35)
    bg_win = bg
    surf_raised = blend_hex(surface, c0, 0.55)
    rim_subtle = blend_hex(surface, acc, 0.14)
    rim_mid = blend_hex(muted, acc, 0.25)
    rim_bright = blend_hex(muted, fg, 0.35)
    fg_soft = blend_hex(fg, surface, 0.18)
    hl_inactive = blend_hex(surface, acc, 0.48)

    opacity_act, blur_enabled, blur_size = _read_hypr_visual_prefs()
    win_alpha = round(max(0.72, min(0.88, opacity_act - 0.10)), 2)
    menu_alpha = round(max(0.68, min(0.82, win_alpha - 0.06)), 2)
    reduce_win_op = 0
    reduce_menu_op = 8
    popup_blur_r = max(3, min(10, int(round(blur_size * 1.5)))) if blur_enabled else 4

    tokens = {
        "{BG_DEEP}": bg_deep,
        "{BG_WIN}": bg_win,
        "{SURFACE}": surface,
        "{SURFACE_BTN}": blend_hex(bg_win, surface, 0.65),
        "{SURFACE_RAISED}": surf_raised,
        "{RIM_SUBTLE}": rim_subtle,
        "{RIM_MID}": rim_mid,
        "{RIM_BRIGHT}": rim_bright,
        "{PRIMARY}": prim,
        "{SECONDARY}": sec,
        "{TERTIARY}": tert,
        "{SUCCESS}": c2,
        "{ERROR}": err,
        "{HIGHLIGHT}": acc,
        "{HIGHLIGHT_INACTIVE}": hl_inactive,
        "{ON_PRIMARY}": on_prim,
        "{FG}": fg,
        "{FG_SOFT}": fg_soft,
        "{FG_FOCUS}": blend_hex(fg, acc, 0.20),
        "{FG_PRESS}": blend_hex(fg, prim, 0.32),
        "{FG_DISABLED}": f"{fg}78",
        "{ALT_BASE_ALPHA}": f"{blend_hex(surface, acc, 0.18)}26",
        "{LINK}": blend_hex(acc, fg, 0.18),
        "{LINK_VISITED}": muted,
        "{TRANSLUCENT_WINDOWS}": "true",
        "{BLURRING}": "true",
        "{POPUP_BLURRING}": "true",
        "{BLUR_TRANSLUCENT}": "true",
        "{REDUCE_WIN_OPACITY}": str(reduce_win_op),
        "{REDUCE_MENU_OPACITY}": str(reduce_menu_op),
        "{MENU_BLUR_RADIUS}": str(popup_blur_r),
        "{TOOLTIP_BLUR_RADIUS}": str(popup_blur_r),
        "{WIN_FILL_OPACITY}": f"{win_alpha:.2f}",
        "{MENU_FILL_OPACITY}": f"{menu_alpha:.2f}",
    }

    try:
        kv_out = kv_tpl_path.read_text(encoding="utf-8")
        svg_out = svg_tpl_path.read_text(encoding="utf-8")
        for k, v in tokens.items():
            kv_out = kv_out.replace(k, v)
            svg_out = svg_out.replace(k, v)

        main_cfg = "[General]\ntheme=Hyprconf\n\n[Icons]\ntheme=kora\n"
        for target_dir, root_dir in (
            (live_kv_dir, Path(HOME) / ".hyprconf/Kvantum"),
            (cfg_kv_dir, Path(HOME) / ".config/Kvantum"),
        ):
            target_dir.mkdir(parents=True, exist_ok=True)
            (target_dir / "Hyprconf.kvconfig").write_text(kv_out, encoding="utf-8")
            (target_dir / "Hyprconf.svg").write_text(svg_out, encoding="utf-8")
            (root_dir / "kvantum.kvconfig").write_text(main_cfg, encoding="utf-8")
    except Exception as e:
        print(f"Warning: Failed generating Kvantum theme: {e}", file=sys.stderr)


def generate_qt6ct_colors(colors):
    """Write qt5ct/qt6ct colors for Qt apps and Dolphin integration."""
    src = Path(HOME) / ".hyprconf/qt6ct/colors/theme.conf"
    src_legacy = Path(HOME) / ".hyprconf/qt6ct/colors/noctalia.conf"

    bg = colors.get("background", "#161f27")
    fg = colors.get("foreground", "#f2f2f3")
    prim = colors.get("primary", "#67aae4")
    sec = colors.get("secondary", "#5c60d6")
    c0 = colors.get("color0", "#1d2a34")

    row = f"{fg}, {bg}, #ffffff, #cacaca, #9f9f9f, #b8b8b8, {fg}, #ffffff, {fg}, {bg}, {bg}, {bg}, {prim}, {bg}, {sec}, {prim}, {c0}, {bg}, {c0}, {fg}, {fg}, {prim}"
    content = f"""[ColorScheme]
# Generated by hypr-colors.py
active_colors={row}
disabled_colors={row}
inactive_colors={row}
"""
    try:
        src.parent.mkdir(parents=True, exist_ok=True)
        src.write_text(content)
        src_legacy.unlink(missing_ok=True)
        for ver in ("qt6ct", "qt5ct"):
            dst_dir = Path(HOME) / ".config" / ver / "colors"
            dst_dir.mkdir(parents=True, exist_ok=True)
            dst = dst_dir / "theme.conf"
            dst.write_text(content)
            (dst_dir / "noctalia.conf").unlink(missing_ok=True)
            conf_file = Path(HOME) / ".config" / ver / f"{ver}.conf"
            if conf_file.is_file():
                cfg_txt = conf_file.read_text(encoding="utf-8", errors="ignore")
                uses_kvantum = bool(re.search(r"^style=kvantum", cfg_txt, re.MULTILINE | re.IGNORECASE))
                changed = False
                if uses_kvantum:
                    # Let Kvantum's translucent [GeneralColors] palette drive Qt views without opaque qt6ct override
                    if re.search(r"^custom_palette=true$", cfg_txt, re.MULTILINE):
                        cfg_txt = re.sub(r"^custom_palette=true$", "custom_palette=false", cfg_txt, flags=re.MULTILINE)
                        changed = True
                elif re.search(r"^color_scheme_path=\s*(?:$|.*(?:theme|noctalia)\.conf$)", cfg_txt, re.MULTILINE):
                    cfg_txt = re.sub(
                        r"^color_scheme_path=.*$",
                        f"color_scheme_path={dst}",
                        cfg_txt,
                        flags=re.MULTILINE,
                    )
                    changed = True
                if changed:
                    conf_file.write_text(cfg_txt, encoding="utf-8")
    except Exception as e:
        print(f"Warning: Failed writing qt6ct colors: {e}", file=sys.stderr)


def _hex_to_kde_rgb(hex_str: str) -> str:
    r, g, b = hex_to_rgb(hex_str)
    return f"{r},{g},{b}"


def _hex_to_kde_rgba(hex_str: str, alpha_255: int) -> str:
    r, g, b = hex_to_rgb(hex_str)
    a = max(0, min(255, int(alpha_255)))
    return f"{r},{g},{b},{a}"


def generate_kdeglobals_colors(colors):
    """Write KDE KColorScheme groups into ~/.config/kdeglobals so Dolphin/KF6 views match wallpaper palette."""
    import configparser

    kdeglobals = Path(HOME) / ".config/kdeglobals"
    bg = colors.get("background", "#11141c")
    surface = colors.get("surface", "#1a1f29")
    prim = colors.get("primary", "#00e5ff")
    sec = colors.get("secondary", prim)
    acc = colors.get("accent", prim)
    fg = colors.get("foreground", "#e9f0f1")
    on_prim = colors.get("on_primary", "#11141c")
    muted = colors.get("muted", "#7f8c9a")
    err = colors.get("error", "#f87171")
    pos = colors.get("color2", "#34d399")

    alt_tint = blend_hex(surface, acc, 0.20)
    win_alt = blend_hex(bg, surface, 0.55)
    hover_col = blend_hex(surface, acc, 0.50)

    sections = {
        "Colors:View": {
            "BackgroundNormal": _hex_to_kde_rgb(bg),
            "BackgroundAlternate": _hex_to_kde_rgba(alt_tint, 38),
            "ForegroundNormal": _hex_to_kde_rgb(fg),
            "ForegroundInactive": _hex_to_kde_rgb(muted),
            "ForegroundActive": _hex_to_kde_rgb(acc),
            "ForegroundLink": _hex_to_kde_rgb(prim),
            "ForegroundVisited": _hex_to_kde_rgb(sec),
            "ForegroundNegative": _hex_to_kde_rgb(err),
            "ForegroundPositive": _hex_to_kde_rgb(pos),
            "ForegroundNeutral": _hex_to_kde_rgb(sec),
            "DecorationFocus": _hex_to_kde_rgb(acc),
            "DecorationHover": _hex_to_kde_rgb(hover_col),
        },
        "Colors:Window": {
            "BackgroundNormal": _hex_to_kde_rgb(bg),
            "BackgroundAlternate": _hex_to_kde_rgb(win_alt),
            "ForegroundNormal": _hex_to_kde_rgb(fg),
            "ForegroundInactive": _hex_to_kde_rgb(muted),
            "ForegroundActive": _hex_to_kde_rgb(acc),
            "DecorationFocus": _hex_to_kde_rgb(acc),
            "DecorationHover": _hex_to_kde_rgb(hover_col),
        },
        "Colors:Button": {
            "BackgroundNormal": _hex_to_kde_rgb(surface),
            "BackgroundAlternate": _hex_to_kde_rgb(alt_tint),
            "ForegroundNormal": _hex_to_kde_rgb(fg),
            "ForegroundInactive": _hex_to_kde_rgb(muted),
            "ForegroundActive": _hex_to_kde_rgb(acc),
            "DecorationFocus": _hex_to_kde_rgb(acc),
            "DecorationHover": _hex_to_kde_rgb(hover_col),
        },
        "Colors:Selection": {
            "BackgroundNormal": _hex_to_kde_rgb(acc),
            "BackgroundAlternate": _hex_to_kde_rgb(prim),
            "ForegroundNormal": _hex_to_kde_rgb(on_prim),
            "ForegroundInactive": _hex_to_kde_rgb(on_prim),
            "ForegroundActive": _hex_to_kde_rgb(on_prim),
            "DecorationFocus": _hex_to_kde_rgb(acc),
            "DecorationHover": _hex_to_kde_rgb(prim),
        },
        "Colors:Tooltip": {
            "BackgroundNormal": _hex_to_kde_rgb(blend_hex(bg, "#06070a", 0.35)),
            "BackgroundAlternate": _hex_to_kde_rgb(bg),
            "ForegroundNormal": _hex_to_kde_rgb(fg),
            "ForegroundInactive": _hex_to_kde_rgb(muted),
            "DecorationFocus": _hex_to_kde_rgb(acc),
            "DecorationHover": _hex_to_kde_rgb(hover_col),
        },
    }

    try:
        kdeglobals.parent.mkdir(parents=True, exist_ok=True)
        cp = configparser.ConfigParser(interpolation=None)
        cp.optionxform = str
        if kdeglobals.is_file():
            cp.read(kdeglobals, encoding="utf-8")
        if not cp.has_section("General"):
            cp.add_section("General")
        cp.set("General", "ColorScheme", "Hyprconf")
        for sec_name, kv in sections.items():
            if not cp.has_section(sec_name):
                cp.add_section(sec_name)
            for k, v in kv.items():
                cp.set(sec_name, k, v)
        with kdeglobals.open("w", encoding="utf-8") as f:
            cp.write(f, space_around_delimiters=False)

        # Write standalone KColorScheme file so KColorSchemeManager in Dolphin/KDE apps
        # selects "Hyprconf" instead of falling back to Breeze Dark (#1d1f22 / #3daee9).
        cs_dir = Path(HOME) / ".local/share/color-schemes"
        cs_dir.mkdir(parents=True, exist_ok=True)
        cp_cs = configparser.ConfigParser(interpolation=None)
        cp_cs.optionxform = str
        cp_cs.add_section("General")
        cp_cs.set("General", "ColorScheme", "Hyprconf")
        cp_cs.set("General", "Name", "Hyprconf")
        cp_cs.add_section("KDE")
        cp_cs.set("KDE", "contrast", "4")
        for sec_name, kv in sections.items():
            cp_cs.add_section(sec_name)
            for k, v in kv.items():
                cp_cs.set(sec_name, k, v)
        with (cs_dir / "Hyprconf.colors").open("w", encoding="utf-8") as f:
            cp_cs.write(f, space_around_delimiters=False)

        # Ensure Dolphin uses Hyprconf color scheme cleanly (dolphinrc may have headerless preamble)
        if subprocess.run(["which", "kwriteconfig6"], capture_output=True).returncode == 0:
            subprocess.run(
                ["kwriteconfig6", "--file", "dolphinrc", "--group", "UiSettings", "--key", "ColorScheme", "Hyprconf"],
                capture_output=True,
                timeout=3,
            )
    except Exception as e:
        print(f"Warning: Failed writing kdeglobals colors: {e}", file=sys.stderr)


def get_gnome_accent_name(hex_color):
    """Map primary hex color to nearest GNOME accent-color enum."""
    try:
        h_str = str(hex_color).lstrip("#")
        r, g, b = tuple(int(h_str[i:i+2], 16) for i in (0, 2, 4))
        h, l, s = colorsys.rgb_to_hls(r / 255.0, g / 255.0, b / 255.0)
        if s < 0.15:
            return "slate"
        if h < 0.04 or h >= 0.96:
            return "red"
        elif h < 0.12:
            return "orange"
        elif h < 0.20:
            return "yellow"
        elif h < 0.44:
            return "green"
        elif h < 0.54:
            return "teal"
        elif h < 0.68:
            return "blue"
        elif h < 0.82:
            return "purple"
        else:
            return "pink"
    except Exception:
        return "blue"


def generate_gtk_theme(colors):
    """Write dynamic obsidian theme.css for GTK3 and GTK4."""
    primary = colors.get("primary", "#658aad")
    secondary = colors.get("secondary", "#5f8eb4")
    background = colors.get("background", "#0e1115")
    surface = colors.get("surface", "#171d20")
    foreground = colors.get("foreground", "#f2f2f3")
    on_primary = colors.get("on_primary", "#181d25")
    error = colors.get("error", "#fd4663")
    on_error = colors.get("on_error", "#181d25")
    sec_dark = tint_color(secondary, 0.4)

    gtk3_content = f"""/*
 * GTK Colors (GTK3)
 * Generated by hypr-colors.py
 * stylelint-disable at-rule-no-unknown
 */

@define-color accent_color {primary};
@define-color accent_bg_color {primary};
@define-color accent_fg_color {on_primary};

@define-color destructive_bg_color {error};
@define-color destructive_fg_color {on_error};

@define-color error_bg_color {error};
@define-color error_fg_color {on_error};

@define-color window_bg_color {background};
@define-color window_fg_color {foreground};

@define-color view_bg_color {background};
@define-color view_fg_color {foreground};

@define-color headerbar_bg_color {surface};
@define-color headerbar_fg_color {foreground};
@define-color headerbar_backdrop_color @window_bg_color;

@define-color popover_bg_color {surface};
@define-color popover_fg_color {foreground};

@define-color card_bg_color {surface};
@define-color card_fg_color {foreground};

@define-color dialog_bg_color {background};
@define-color dialog_fg_color {foreground};

@define-color overview_bg_color {surface};
@define-color overview_fg_color {foreground};

@define-color sidebar_bg_color {surface};
@define-color sidebar_fg_color {foreground};
@define-color sidebar_backdrop_color @window_bg_color;
@define-color sidebar_border_color @window_bg_color;

@define-color secondary_sidebar_bg_color {background};
@define-color secondary_sidebar_fg_color {foreground};

/* Focused selection states */
@define-color theme_selected_bg_color @accent_bg_color;
@define-color theme_selected_fg_color @accent_fg_color;

/* Backdrop/unfocused states */
@define-color theme_unfocused_fg_color @window_fg_color;
@define-color theme_unfocused_text_color @view_fg_color;
@define-color theme_unfocused_bg_color @window_bg_color;
@define-color theme_unfocused_base_color @window_bg_color;
@define-color theme_unfocused_selected_bg_color @accent_bg_color;
@define-color theme_unfocused_selected_fg_color @accent_fg_color;
"""

    gtk4_content = f"""/*
 * GTK Colors (GTK4)
 * Generated by hypr-colors.py
 * stylelint-disable at-rule-no-unknown
 */

@define-color accent_color {primary};
@define-color accent_bg_color {primary};
@define-color accent_fg_color {on_primary};

@define-color destructive_bg_color {error};
@define-color destructive_fg_color {on_error};

@define-color error_bg_color {error};
@define-color error_fg_color {on_error};

@define-color window_bg_color {background};
@define-color window_fg_color {foreground};

@define-color view_bg_color {background};
@define-color view_fg_color {foreground};

@define-color headerbar_bg_color {background};
@define-color headerbar_fg_color {foreground};
@define-color headerbar_backdrop_color @window_bg_color;

@define-color popover_bg_color {surface};
@define-color popover_fg_color {foreground};

@define-color card_bg_color {surface};
@define-color card_fg_color {foreground};

@define-color dialog_bg_color {background};
@define-color dialog_fg_color {foreground};

@define-color overview_bg_color {surface};
@define-color overview_fg_color {foreground};

@define-color sidebar_bg_color {surface};
@define-color sidebar_fg_color {foreground};
@define-color sidebar_backdrop_color @window_bg_color;
@define-color sidebar_border_color @window_bg_color;

@define-color secondary_sidebar_bg_color {background};
@define-color secondary_sidebar_fg_color {foreground};

/* Focused selection states */
@define-color theme_selected_bg_color @accent_bg_color;
@define-color theme_selected_fg_color @accent_fg_color;

/* Backdrop/unfocused states */
@define-color theme_unfocused_fg_color @window_fg_color;
@define-color theme_unfocused_text_color @view_fg_color;
@define-color theme_unfocused_bg_color @window_bg_color;
@define-color theme_unfocused_base_color @window_bg_color;
@define-color theme_unfocused_selected_bg_color @accent_bg_color;
@define-color theme_unfocused_selected_fg_color @accent_fg_color;

:root {{
    --accent-color: {primary};
    --accent-bg-color: {primary}; 
    --accent-fg-color: {on_primary};

    --destructive-bg-color: {error};
    --destructive-fg-color: {on_error};

    --error-bg-color: {error};
    --error-fg-color: {on_error};
    --error-color: {error};

    --window-bg-color: {background};
    --window-fg-color: {foreground};

    --view-bg-color: {background};
    --view-fg-color: {foreground};

    --headerbar-bg-color: {background};
    --headerbar-fg-color: {foreground};
    --headerbar-backdrop-color: @window_bg_color;

    --popover-bg-color: {surface};
    --popover-fg-color: {foreground};

    --card-bg-color: {surface};
    --card-fg-color: {foreground};

    --dialog-bg-color: {background};
    --dialog-fg-color: {foreground};

    --overview-bg-color: {surface};
    --overview-fg-color: {foreground};

    --sidebar-bg-color: {surface};
    --sidebar-fg-color: {foreground};
    --sidebar-backdrop-color: @window_bg_color;
    --sidebar-border-color: @window_bg_color;

    --warning-bg-color: {sec_dark};
    --warning-fg-color: #f2f2f3;
    --warning-color: {secondary};

    --success-color: {primary};
    --success-bg-color: {surface};
    --success-fg-color: #f2f2f3;
    
    --shade-color: rgba(0, 0, 0, 0.36);
}}
"""

    def write_gtk_files(base_dir: Path, v3_text: str, v4_text: str):
        try:
            d3 = base_dir / "gtk-3.0"
            d4 = base_dir / "gtk-4.0"
            d3.mkdir(parents=True, exist_ok=True)
            d4.mkdir(parents=True, exist_ok=True)
            (d3 / "theme.css").write_text(v3_text)
            (d4 / "theme.css").write_text(v4_text)

            # Clean up old noctalia.css and legacy colors.css
            (d3 / "noctalia.css").unlink(missing_ok=True)
            (d4 / "noctalia.css").unlink(missing_ok=True)
            (d3 / "colors.css").unlink(missing_ok=True)
            (d4 / "colors.css").unlink(missing_ok=True)

            main_css3 = d3 / "gtk.css"
            import_str = '@import url("theme.css");\n'
            if not main_css3.exists() or main_css3.read_text().strip() != import_str.strip():
                main_css3.write_text(import_str)

            main_css4 = d4 / "gtk.css"
            if not main_css4.exists() or main_css4.read_text().strip() != import_str.strip():
                main_css4.write_text(import_str)
        except Exception as e:
            print(f"Warning: Failed writing GTK theme in {base_dir}: {e}", file=sys.stderr)

    write_gtk_files(Path(HOME) / ".hyprconf", gtk3_content, gtk4_content)
    if (Path(HOME) / ".config").exists():
        write_gtk_files(Path(HOME) / ".config", gtk3_content, gtk4_content)

    print("GTK3 and GTK4 themes updated: theme.css")


def reload_gtk(colors):
    """Notify running GTK3 and GTK4 apps to reload CSS styles and apply accent-color."""
    try:
        accent_name = get_gnome_accent_name(colors.get("primary", "#658aad"))
        subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "accent-color", accent_name], capture_output=True, timeout=2)
        subprocess.run("killall -HUP xsettingsd 2>/dev/null || true", shell=True, timeout=2)
        subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", "adw-gtk3"], capture_output=True, timeout=2)
        subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", "adw-gtk3-dark"], capture_output=True, timeout=2)
    except Exception as e:
        print(f"Warning: Failed reloading GTK theme: {e}", file=sys.stderr)


def generate_browser_ntp_theme(colors):
    """Sync Chromium-based and Firefox-based minimal New Tab theme CSS with GTK background."""
    css_content = f"""/* Auto-generated by hypr-colors.py */
:root {{
  --bg: {colors.get("background", "#11171f")};
  --surface: {colors.get("surface", "#19212c")};
  --primary: {colors.get("primary", "#6c86ac")};
  --secondary: {colors.get("secondary", "#7366a9")};
  --fg: {colors.get("foreground", "#e9ecf1")};
  --muted: {colors.get("muted", "#647690")};
  color-scheme: dark;
}}
"""
    targets = [
        Path(HOME) / ".local/share/hyprconf/browser-ntp/chromium/theme.css",
        Path(HOME) / ".local/share/hyprconf/browser-ntp/firefox/colors.css",
        Path(HOME) / ".local/share/hyprconf/brave-ntp/theme.css",
    ]
    for target in targets:
        if not target.parent.exists():
            continue
        tmp_file = target.parent / f".{target.name}.tmp"
        try:
            tmp_file.write_text(css_content)
            os.replace(tmp_file, target)
        except Exception as e:
            print(f"Warning: Failed writing browser NTP theme ({target}): {e}", file=sys.stderr)



def generate_btop_theme(colors):
    """Write btop/themes/theme.theme so btop stays synchronized."""
    theme_file = Path(HOME) / ".hyprconf/btop/themes/theme.theme"
    noctalia_file = Path(HOME) / ".hyprconf/btop/themes/noctalia.theme"

    bg = colors.get("background", "#0e1315")
    fg = colors.get("foreground", "#f2f2f3")
    prim = colors.get("primary", "#48bbf2")
    sec = colors.get("secondary", "#676fac")
    c0 = colors.get("color0", "#171d20")
    muted = colors.get("muted", "#6b6372")
    error = colors.get("error", "#fd4663")

    content = f"""# btop theme generated by hypr-colors.py

theme[main_bg]="{bg}"
theme[main_fg]="{fg}"
theme[title]="{prim}"
theme[hi_fg]="{sec}"
theme[selected_bg]="{c0}"
theme[selected_fg]="{fg}"
theme[inactive_fg]="{muted}"
theme[proc_misc]="{sec}"
theme[cpu_box]="{muted}"
theme[mem_box]="{muted}"
theme[net_box]="{muted}"
theme[proc_box]="{muted}"
theme[div_line]="{muted}"
theme[temp_start]="{prim}"
theme[temp_mid]="{sec}"
theme[temp_end]="{error}"
theme[cpu_start]="{prim}"
theme[cpu_mid]="{sec}"
theme[cpu_end]="{error}"
theme[free_start]="{prim}"
theme[free_mid]="{sec}"
theme[free_end]="{sec}"
theme[cached_start]="{prim}"
theme[cached_mid]="{sec}"
theme[cached_end]="{sec}"
theme[available_start]="{prim}"
theme[available_mid]="{sec}"
theme[available_end]="{sec}"
theme[used_start]="{prim}"
theme[used_mid]="{sec}"
theme[used_end]="{error}"
theme[download_start]="{prim}"
theme[download_mid]="{sec}"
theme[download_end]="{sec}"
theme[upload_start]="{prim}"
theme[upload_mid]="{sec}"
theme[upload_end]="{sec}"
"""
    try:
        theme_file.parent.mkdir(parents=True, exist_ok=True)
        theme_file.write_text(content)
        noctalia_file.unlink(missing_ok=True)
        config_themes = Path(HOME) / ".config/btop/themes"
        if config_themes.exists() and not config_themes.is_symlink():
            (config_themes / "theme.theme").write_text(content)
            (config_themes / "noctalia.theme").unlink(missing_ok=True)
        print(f"Btop theme updated: {theme_file}")
    except Exception as e:
        print(f"Warning: Failed writing btop theme: {e}", file=sys.stderr)


def generate_neovim_theme(colors):
    """Write nvim/lua/matugen.lua with base16 palette and Telescope/MiniPick highlights."""
    theme_file = Path(HOME) / ".hyprconf/nvim/lua/matugen.lua"

    bg = colors.get("background", "#0e1315")
    surface = colors.get("surface", "#171d20")
    c0 = colors.get("color0", "#1d293f")
    muted = colors.get("muted", "#6b6372")
    muted_light = colors.get("inactive_tab_foreground", "#afb1b6")
    fg = colors.get("foreground", "#f2f2f3")
    white = colors.get("color15", "#ffffff")
    error = colors.get("error", "#fd4663")
    prim = colors.get("primary", "#48bbf2")
    sec = colors.get("secondary", "#676fac")

    prim_bright = tint_color(prim, 1.25)
    sec_bright = tint_color(sec, 1.25)
    sec_warm = tint_color(sec, 1.15)
    sec_light = tint_color(sec, 1.35)

    content = f"""-- Auto-generated by hypr-colors.py
local M = {{}}

function M.setup()
  require('base16-colorscheme').setup({{
    base00 = '{bg}',
    base01 = '{surface}',
    base02 = '{c0}',
    base03 = '{muted}',
    base04 = '{muted_light}',
    base05 = '{fg}',
    base06 = '{fg}',
    base07 = '{white}',
    base08 = '{error}',
    base09 = '{sec_warm}',
    base0A = '{sec}',
    base0B = '{prim}',
    base0C = '{sec_light}',
    base0D = '{prim_bright}',
    base0E = '{sec_bright}',
    base0F = '{sec_light}',
  }})

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         {{ fg = '{fg}',          bg = '{bg}' }})
  hi('TelescopeBorder',         {{ fg = '{muted}',       bg = '{bg}' }})
  hi('TelescopePromptNormal',   {{ fg = '{fg}',          bg = '{bg}' }})
  hi('TelescopePromptBorder',   {{ fg = '{muted}',       bg = '{bg}' }})
  hi('TelescopePromptPrefix',   {{ fg = '{prim}',        bg = '{bg}' }})
  hi('TelescopePromptCounter',  {{ fg = '{muted_light}', bg = '{bg}' }})
  hi('TelescopePromptTitle',    {{ fg = '{bg}',          bg = '{prim}' }})
  hi('TelescopePreviewTitle',   {{ fg = '{bg}',          bg = '{sec}' }})
  hi('TelescopeResultsTitle',   {{ fg = '{bg}',          bg = '{sec_warm}' }})
  hi('TelescopeSelection',      {{ fg = '{fg}',          bg = '{c0}' }})
  hi('TelescopeSelectionCaret', {{ fg = '{prim}',        bg = '{c0}' }})
  hi('TelescopeMatching',       {{ fg = '{prim}',        bold = true }})

  -- mini.pick
  hi('MiniPickNormal',          {{ fg = '{fg}',          bg = '{bg}' }})
  hi('MiniPickBorder',          {{ fg = '{muted}',       bg = '{bg}' }})
  hi('MiniPickPrompt',          {{ fg = '{fg}',          bg = '{bg}' }})
  hi('MiniPickPromptPrefix',    {{ fg = '{prim}',        bg = '{bg}' }})
  hi('MiniPickBorderText',      {{ fg = '{bg}',          bg = '{prim}' }})
  hi('MiniPickMatchCurrent',    {{ fg = '{fg}',          bg = '{c0}' }})
  hi('MiniPickPromptCaret',     {{ fg = '{prim}',        bg = '{c0}' }})
  hi('MiniPickMatchRanges',     {{ fg = '{prim}',        bold = true }})
end

-- Register a signal handler for SIGUSR1 (hypr-colors.py live updates).
-- The handler re-requires this module, which re-runs the code below, so the
-- previous handle is stopped first; otherwise handlers double on every signal.
if _G.__matugen_signal then
  _G.__matugen_signal:stop()
  _G.__matugen_signal:close()
end

local signal = vim.uv.new_signal()
_G.__matugen_signal = signal
signal:start(
  'sigusr1',
  vim.schedule_wrap(function()
    package.loaded['matugen'] = nil
    require('matugen').setup()
  end)
)

return M
"""
    try:
        theme_file.parent.mkdir(parents=True, exist_ok=True)
        theme_file.write_text(content)
        config_matugen = Path(HOME) / ".config/nvim/lua/matugen.lua"
        if config_matugen.exists() and not config_matugen.is_symlink():
            config_matugen.write_text(content)
        print(f"Neovim theme updated: {theme_file}")
    except Exception as e:
        print(f"Warning: Failed writing neovim matugen.lua: {e}", file=sys.stderr)



def generate_shell_colors(colors):
    """Export colors as bash variables in colors.sh for shell scripts and gum."""
    content = [
        "#!/usr/bin/env bash",
        "# ==============================================================================",
        "# colors.sh — Dynamic System Theme Palette",
        "# Auto-generated by hypr-colors.py. Do not edit manually.",
        "# ==============================================================================",
        "",
        "# Core theme colors",
        f'primary="{colors.get("primary", "#48bbf2")}"',
        f'secondary="{colors.get("secondary", "#676fac")}"',
        f'accent="{colors.get("accent", "#48bbf2")}"',
        f'surface="{colors.get("surface", "#171d20")}"',
        f'background="{colors.get("background", "#0e1315")}"',
        f'foreground="{colors.get("foreground", "#f2f2f3")}"',
        f'on_primary="{colors.get("on_primary", "#12151c")}"',
        f'on_secondary="{colors.get("on_secondary", "#12151c")}"',
        f'on_surface="{colors.get("on_surface", "#f2f2f3")}"',
        f'error="{colors.get("error", "#fd4663")}"',
        f'on_error="{colors.get("on_error", "#181f25")}"',
        f'muted="{colors.get("muted", "#6b6372")}"',
        "",
        "# Terminal ANSI colors",
    ]

    for i in range(16):
        key = f"color{i}"
        if key in colors:
            content.append(f'{key}="{colors[key]}"')

    cursor_val = colors.get("cursor", "#f2f2f3")
    active_b = colors.get("active_border_color", colors.get("primary", "#48bbf2"))
    inactive_b = colors.get("inactive_border_color", colors.get("surface", "#171d20"))

    content.extend([
        "",
        "# UI elements",
        f'cursor="{cursor_val}"',
        f'active_border="{active_b}"',
        f'inactive_border="{inactive_b}"',
        "",
    ])

    try:
        COLORS_SH.parent.mkdir(parents=True, exist_ok=True)
        COLORS_SH.write_text("\n".join(content))
        os.chmod(COLORS_SH, 0o755)
        print(f"Shell colors generated: {COLORS_SH}")
    except Exception as e:
        print(f"Warning: Failed writing colors.sh: {e}", file=sys.stderr)



def generate_fastfetch_presets(colors):
    """Dynamically regenerate all Fastfetch presets with exact wallpaper RGB tokens."""
    def hex_to_rgb(hex_str, default=(200, 200, 200)):
        if not hex_str or not isinstance(hex_str, str):
            return default
        h = hex_str.lstrip('#')
        if len(h) != 6:
            return default
        try:
            return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
        except ValueError:
            return default

    c_prim = hex_to_rgb(colors.get("primary", "#67aae4"))
    c_sec = hex_to_rgb(colors.get("secondary", "#5c60d6"))
    c_tert = hex_to_rgb(colors.get("tertiary", "#3dbfd6"))
    c_mut = hex_to_rgb(colors.get("muted", "#6b6372"))
    c_bg = hex_to_rgb(colors.get("background", "#161f27"))
    c_fg = hex_to_rgb(colors.get("foreground", "#f2f2f3"))
    c_err = hex_to_rgb(colors.get("error", "#fd4663"))

    p_rgb = f"{c_prim[0]};{c_prim[1]};{c_prim[2]}"
    s_rgb = f"{c_sec[0]};{c_sec[1]};{c_sec[2]}"
    t_rgb = f"{c_tert[0]};{c_tert[1]};{c_tert[2]}"
    m_rgb = f"{c_mut[0]};{c_mut[1]};{c_mut[2]}"
    bg_rgb = f"{c_bg[0]};{c_bg[1]};{c_bg[2]}"
    fg_rgb = f"{c_fg[0]};{c_fg[1]};{c_fg[2]}"
    e_rgb = f"{c_err[0]};{c_err[1]};{c_err[2]}"

    p_esc = f"\\u001b[38;2;{p_rgb}m"
    s_esc = f"\\u001b[38;2;{s_rgb}m"
    t_esc = f"\\u001b[38;2;{t_rgb}m"
    m_esc = f"\\u001b[38;2;{m_rgb}m"
    fg_esc = f"\\u001b[38;2;{fg_rgb}m"
    rst = "\\u001b[0m"

    def pill(rgb_str, text):
        return f"\\u001b[38;2;{rgb_str}m\\u001b[48;2;{rgb_str};38;2;{bg_rgb}m{text}\\u001b[0m\\u001b[38;2;{rgb_str}m\\u001b[0m"

    presets = {}

    presets["ascii-art.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "source": "~/.local/share/fastfetch/ascii/cat.txt",
        "padding": {{ "top": 1, "right": 6 }},
        "color": {{ "1": "38;2;{p_rgb}" }}
    }},
    "display": {{
        "separator": " •  ",
        "color": {{ "separator": "38;2;{m_rgb}" }}
    }},
    "modules": [
        "break",
        "break",
        {{
            "type": "title",
            "color": {{
                "user": "38;2;{p_rgb}",
                "at": "38;2;{m_rgb}",
                "host": "38;2;{s_rgb}"
            }}
        }},
        "break",
        {{ "type": "os", "key": "distribution   ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "kernel", "key": "linux kernel   ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "packages", "format": "{{}} (pacman)", "key": "packages       ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "shell", "key": "unix shell     ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "terminal", "key": "terminal       ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "wm", "format": "{{}} ({{3}})", "key": "window manager ", "keyColor": "38;2;{p_rgb}" }},
        "break",
        {{ "type": "colors", "symbol": "circle" }}
    ]
}}"""

    presets["bgc.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "source": "arch",
        "color": {{ "1": "38;2;{p_rgb}", "2": "38;2;{s_rgb}" }},
        "padding": {{ "top": 2, "left": 1 }}
    }},
    "display": {{
        "separator": " ",
        "color": {{ "keys": "38;2;{p_rgb}" }}
    }},
    "modules": [
        {{ "type": "title", "format": " {s_esc}󰣇 \\u001b[1m{p_esc}ARCH LINUX {rst}{m_esc}──────────────" }},
        "break",
        {{ "type": "custom", "format": " {pill(p_rgb, '  SYSTEM ')}" }},
        {{ "type": "os", "key": " {pill(p_rgb, '󰣇 OS ')}", "format": "{{3}}" }},
        {{ "type": "kernel", "key": " {pill(p_rgb, '󰒋 KE ')}", "format": "{{2}}" }},
        {{ "type": "uptime", "key": " {pill(p_rgb, '󰔛 UP ')}", "format": "{{2}}h {{3}}m" }},
        {{ "type": "packages", "key": " {pill(p_rgb, '󰏖 PK ')}", "format": "{{1}} (pacman)" }},
        "break",
        {{ "type": "custom", "format": " {pill(s_rgb, ' 󰧨 SOFTWARE ')}" }},
        {{ "type": "wm", "key": " {pill(s_rgb, ' WM ')}", "format": "{{1}}" }},
        {{ "type": "shell", "key": " {pill(s_rgb, ' SH ')}", "format": "{{1}}" }},
        {{ "type": "terminal", "key": " {pill(s_rgb, ' TR ')}", "format": "{{5}}" }},
        {{ "type": "font", "key": " {pill(s_rgb, '󰛖 FT ')}", "format": "{{2}}" }},
        "break",
        {{ "type": "custom", "format": " {pill(t_rgb, ' 󰍛 HARDWARE ')}" }},
        {{ "type": "cpu", "key": " {pill(t_rgb, ' CP ')}", "format": "{{1}}" }},
        {{ "type": "memory", "key": " {pill(t_rgb, '󰍛 RA ')}", "format": "{{1}} / {{2}}" }},
        "break",
        {{ "type": "colors", "symbol": "circle", "block": {{ "range": [1, 6] }} }}
    ]
}}"""

    presets["catppuccin-pills.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "source": "arch",
        "padding": {{ "top": 1, "right": 2 }},
        "color": {{ "1": "38;2;{p_rgb}", "2": "38;2;{s_rgb}" }}
    }},
    "display": {{ "separator": "  " }},
    "modules": [
        "break",
        "break",
        {{
            "type": "title",
            "format": " {s_esc}󰣇 \\u001b[1m{fg_esc}{{user-name}}{rst}{m_esc}@{rst}{p_esc}{{host-name}}{rst}"
        }},
        {{
            "type": "custom",
            "format": " {m_esc}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━{rst}"
        }},
        {{ "type": "os", "key": " {pill(p_rgb, '󰣇 OS    ')}", "format": "{{3}}" }},
        {{ "type": "kernel", "key": " {pill(s_rgb, ' KERNEL')}", "format": "{{2}}" }},
        {{ "type": "uptime", "key": " {pill(t_rgb, '󰅐 UPTIME')}", "format": "{{2}}h {{3}}m" }},
        {{ "type": "packages", "key": " {pill(p_rgb, '󰏖 PKGS  ')}" }},
        {{ "type": "wm", "key": " {pill(s_rgb, ' WM    ')}", "format": "{{1}}" }},
        {{ "type": "shell", "key": " {pill(t_rgb, ' SHELL ')}", "format": "{{1}} {{4}}" }},
        {{ "type": "terminal", "key": " {pill(p_rgb, ' TERM  ')}", "format": "{{3}}" }},
        {{ "type": "terminalfont", "key": " {pill(s_rgb, ' FONT  ')}" }},
        {{ "type": "memory", "key": " {pill(t_rgb, ' RAM   ')}", "format": "{{1}} / {{2}} ({{3}})" }},
        {{ "type": "disk", "key": " {pill(p_rgb, '󰋊 DISK  ')}", "folders": "/", "format": "{{1}} / {{2}} ({{3}})" }},
        {{
            "type": "custom",
            "format": " {m_esc}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━{rst}"
        }},
        {{
            "type": "custom",
            "format": "                 {m_esc}● {rst}{p_esc}● {rst}{s_esc}● {rst}{t_esc}● {rst}{fg_esc}● {rst}"
        }}
    ]
}}"""

    presets["cyberpunk-hud.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "source": "arch",
        "padding": {{ "top": 1, "right": 2 }},
        "color": {{ "1": "38;2;{p_rgb}", "2": "38;2;{t_rgb}" }}
    }},
    "display": {{
        "separator": "  {t_esc}░{rst}  "
    }},
    "modules": [
        "break",
        "break",
        {{
            "type": "custom",
            "format": "\\u001b[1m{p_esc}▰▰▰ [ {s_esc}NETRUNNER // ARCH PROTOCOL {p_esc}] ▰▰▰{rst}"
        }},
        {{
            "type": "custom",
            "format": "{t_esc}⚡ STATUS: \\u001b[1m{p_esc}ONLINE {rst}{m_esc}│ {t_esc}SEC-LEVEL: \\u001b[38;2;{e_rgb}mMAXIMUM{rst}"
        }},
        "break",
        {{ "type": "os", "key": "{p_esc}◈ SYSTEM   {rst}", "format": "{{3}} [{{12}}]" }},
        {{ "type": "kernel", "key": "{t_esc}◈ KERNEL   {rst}", "format": "{{2}}" }},
        {{ "type": "uptime", "key": "{s_esc}◈ TIME-SYNC{rst}", "format": "{{2}}h {{3}}m ACTIVE" }},
        {{ "type": "packages", "key": "{p_esc}◈ MODULES  {rst}", "format": "{{all}} LOADED" }},
        {{ "type": "wm", "key": "{t_esc}◈ INTERFACE{rst}", "format": "{{1}} (WAYLAND)" }},
        {{ "type": "shell", "key": "{s_esc}◈ TERMINAL {rst}", "format": "{{1}} @ kitty" }},
        {{ "type": "cpu", "key": "{p_esc}◈ CPU-CORE {rst}", "format": "{{1}}" }},
        {{ "type": "memory", "key": "{t_esc}◈ RAM-POOL {rst}", "format": "{{1}} / {{2}} [{{3}}]" }},
        {{ "type": "disk", "key": "{s_esc}◈ NVME-DAT {rst}", "folders": "/", "format": "{{1}} / {{2}} [{{3}}]" }},
        "break",
        {{
            "type": "custom",
            "format": "{p_esc}▰▰▰▰{t_esc}▰▰▰▰{s_esc}▰▰▰▰{m_esc}▰▰▰▰{p_esc}▰▰{t_esc}▰▰{s_esc}▰▰{m_esc}▰▰{p_esc}▰▰▰▰{t_esc}▰▰▰▰{rst}"
        }}
    ]
}}"""

    presets["hypr.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "source": "arch",
        "padding": {{ "top": 2 }},
        "color": {{ "1": "38;2;{p_rgb}", "2": "38;2;{s_rgb}" }}
    }},
    "display": {{ "separator": " " }},
    "modules": [
        "break",
        "break",
        "break",
        {{ "type": "custom", "format": "{m_esc}  {p_esc}  {s_esc}  {t_esc}  {fg_esc}  {t_esc}  {s_esc}  {p_esc} {rst}" }},
        "break",
        {{ "type": "title", "keyWidth": 10 }},
        "break",
        {{ "type": "os", "key": " ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "kernel", "key": " ", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "packages", "format": "{{}} (pacman)", "key": " ", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "shell", "key": " ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "terminal", "key": " ", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "wm", "key": " ", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "cursor", "key": "󰇀 ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "terminalfont", "key": " ", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "uptime", "key": " ", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "datetime", "format": "{{1}}-{{3}}-{{11}}", "key": " ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "media", "key": "󰝚 ", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "player", "key": " ", "keyColor": "38;2;{t_rgb}" }},
        "break",
        {{ "type": "custom", "format": "{m_esc}  {p_esc}  {s_esc}  {t_esc}  {fg_esc}  {t_esc}  {s_esc}  {p_esc} {rst}" }},
        "break",
        "break"
    ]
}}"""

    presets["minimal.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "source": "~/.local/share/fastfetch/images/shell-ninja.png",
        "type": "kitty",
        "height": 10,
        "padding": {{ "top": 2, "left": 2 }}
    }},
    "display": {{ "separator": "    " }},
    "modules": [
        "break",
        "break",
        {{ "type": "custom", "format": "{m_esc}  {p_esc}  {s_esc}  {t_esc}  {fg_esc}  {t_esc}  {s_esc}  {p_esc} {rst}" }},
        "break",
        {{ "type": "os", "key": " ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "kernel", "key": " ", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "packages", "format": "{{}} (pacman)", "key": " ", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "shell", "key": " ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "terminal", "key": " ", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "wm", "key": " ", "keyColor": "38;2;{t_rgb}" }},
        "break",
        {{ "type": "custom", "format": "{m_esc}  {p_esc}  {s_esc}  {t_esc}  {fg_esc}  {t_esc}  {s_esc}  {p_esc} {rst}" }},
        "break"
    ]
}}"""

    presets["ninja-card.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "source": "arch",
        "padding": {{ "top": 1, "right": 2 }},
        "color": {{ "1": "38;2;{s_rgb}", "2": "38;2;{p_rgb}" }}
    }},
    "display": {{
        "separator": "  {m_esc}│{rst}  "
    }},
    "modules": [
        "break",
        {{ "type": "custom", "format": "\\u001b[1m{s_esc}󰚌 SHELL NINJA {rst}{m_esc}── {p_esc}ARCH LINUX EDITION{rst}" }},
        "break",
        {{ "type": "title", "key": " {s_esc} user{rst}", "format": "{{user-name}}" }},
        {{ "type": "os", "key": " {p_esc}󰣇 os  {rst}" }},
        {{ "type": "kernel", "key": " {t_esc} krnl{rst}" }},
        {{ "type": "uptime", "key": " {s_esc}󰅐 time{rst}" }},
        {{ "type": "packages", "key": " {p_esc}󰏖 pkgs{rst}" }},
        "break",
        {{ "type": "wm", "key": " {s_esc} wm  {rst}" }},
        {{ "type": "shell", "key": " {p_esc} sh  {rst}" }},
        {{ "type": "terminal", "key": " {t_esc} term{rst}" }},
        {{ "type": "terminalfont", "key": " {s_esc} font{rst}" }},
        "break",
        {{ "type": "cpu", "key": " {p_esc} cpu {rst}", "showPeCoreCount": true }},
        {{ "type": "memory", "key": " {t_esc}  ram{rst}" }},
        {{ "type": "disk", "key": " {s_esc}󰋊 disk{rst}", "folders": "/" }},
        "break",
        {{ "type": "custom", "format": "      {p_esc}󰮯      {s_esc}  {t_esc}  {p_esc}  {s_esc}  {t_esc}  {fg_esc} {rst}" }}
    ]
}}"""

    presets["nordic-frost.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "source": "arch",
        "padding": {{ "top": 1, "right": 2 }},
        "color": {{ "1": "38;2;{p_rgb}", "2": "38;2;{t_rgb}" }}
    }},
    "display": {{ "separator": " " }},
    "modules": [
        "break",
        "break",
        {{ "type": "custom", "format": "                     \\u001b[1m{p_esc} ARCH LINUX{rst}" }},
        {{ "type": "custom", "format": "            {m_esc}────────────── {p_esc}❄{m_esc} ──────────────{rst}" }},
        "break",
        {{ "type": "title", "key": "{p_esc}user{rst}     {m_esc}·················{rst}", "format": "{{user-name}}" }},
        {{ "type": "kernel", "key": "{t_esc}kernel{rst}   {m_esc}·················{rst}", "format": "{{2}}" }},
        {{ "type": "uptime", "key": "{s_esc}uptime{rst}   {m_esc}·················{rst}", "format": "{{2}}h {{3}}m" }},
        {{ "type": "packages", "key": "{p_esc}packages{rst} {m_esc}·················{rst}" }},
        {{ "type": "wm", "key": "{t_esc}wm{rst}       {m_esc}·················{rst}", "format": "{{1}}" }},
        {{ "type": "shell", "key": "{s_esc}shell{rst}    {m_esc}·················{rst}", "format": "{{1}} {{4}}" }},
        {{ "type": "terminal", "key": "{p_esc}terminal{rst} {m_esc}·················{rst}", "format": "{{3}}" }},
        {{ "type": "cpu", "key": "{t_esc}cpu{rst}      {m_esc}·················{rst}", "showPeCoreCount": false }},
        {{ "type": "memory", "key": "{s_esc}memory{rst}   {m_esc}·················{rst}", "format": "{{1}} / {{2}} ({{3}})" }},
        {{ "type": "disk", "key": "{p_esc}disk{rst}     {m_esc}·················{rst}", "folders": "/", "format": "{{1}} / {{2}} ({{3}})" }},
        "break",
        {{ "type": "custom", "format": "            {m_esc}────────────── {p_esc}❄{m_esc} ──────────────{rst}" }},
        {{ "type": "custom", "format": "                    {m_esc}● {rst}{p_esc}● {rst}{t_esc}● {rst}{s_esc}● {rst}{fg_esc}● {rst}" }}
    ]
}}"""

    presets["os.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "source": "arch_small",
        "padding": {{ "top": 1 }},
        "color": {{ "1": "38;2;{p_rgb}" }}
    }},
    "display": {{ "separator": "  " }},
    "modules": [
        "break",
        "title",
        {{ "type": "os", "key": "os    ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "kernel", "key": "kernel", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "host", "format": "{{5}} {{1}}", "key": "host  ", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "packages", "format": "{{}} (pacman)", "key": "pkgs  ", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "uptime", "format": "{{2}}h {{3}}m", "key": "uptime", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "memory", "key": "memory", "keyColor": "38;2;{t_rgb}" }},
        "break"
    ]
}}"""

    presets["simple.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "color": {{ "1": "38;2;{p_rgb}", "2": "38;2;{s_rgb}" }},
        "padding": {{ "top": 2 }}
    }},
    "display": {{ "separator": " -> " }},
    "modules": [
        {{ "type": "custom", "format": "┌────────────────────────────────────────────────────────────┐", "outputColor": "38;2;{m_rgb}" }},
        {{ "type": "title", "keyWidth": 10 }},
        {{ "type": "custom", "format": "└────────────────────────────────────────────────────────────┘", "outputColor": "38;2;{m_rgb}" }},
        {{ "type": "custom", "format": " {m_esc}  {p_esc}  {s_esc}  {t_esc}  {fg_esc}       {fg_esc}  {t_esc}  {s_esc}  {p_esc}  {m_esc}{rst}" }},
        {{ "type": "custom", "format": "┌────────────────────────────────────────────────────────────┐", "outputColor": "38;2;{m_rgb}" }},
        {{ "type": "os", "key": " OS", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "kernel", "key": "│ ├", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "packages", "key": "│ ├󰏖", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "shell", "key": "│ └", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "wm", "key": " DE/WM", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "lm", "key": "│ ├󰧨", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "wmtheme", "key": "│ ├󰉼", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "icons", "key": "│ ├󰀻", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "terminal", "key": "│ ├", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "wallpaper", "key": "│ └󰸉", "keyColor": "38;2;{s_rgb}" }},
        {{ "type": "host", "key": "󰌢 PC", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "cpu", "key": "│ ├󰻠", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "gpu", "key": "│ ├󰍛", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "disk", "key": "│ ├", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "memory", "key": "│ ├󰑭", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "swap", "key": "│ ├󰓡", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "uptime", "key": "│ ├󰅐", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "display", "key": "│ └󰍹", "keyColor": "38;2;{t_rgb}" }},
        {{ "type": "sound", "key": " SND", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "player", "key": "│ ├󰥠", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "media", "key": "│ └󰝚", "keyColor": "38;2;{p_rgb}" }},
        {{ "type": "custom", "format": "└────────────────────────────────────────────────────────────┘", "outputColor": "38;2;{m_rgb}" }},
        "break",
        {{ "type": "custom", "format": " {m_esc}  {p_esc}  {s_esc}  {t_esc}  {fg_esc}       {fg_esc}  {t_esc}  {s_esc}  {p_esc}  {m_esc}{rst}" }}
    ]
}}"""

    presets["small-box.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "type": "small",
        "color": {{ "1": "38;2;{p_rgb}" }},
        "padding": {{ "top": 2, "right": 2 }}
    }},
    "display": {{
        "separator": " ",
        "key": {{ "width": 16 }}
    }},
    "modules": [
        {{ "key": "{m_esc}╭───────────╮{rst}", "type": "custom" }},
        {{ "key": "{m_esc}│           │\\u001b[11D{{#38;2;{p_rgb}}} user{rst}", "type": "title", "format": "{{1}}" }},
        {{ "key": "{m_esc}├───────────┤{rst}", "type": "custom" }},
        {{ "key": "{m_esc}│           │\\u001b[11D{{#38;2;{p_rgb}}}󰟾 distro{rst}", "type": "os" }},
        {{ "key": "{m_esc}│           │\\u001b[11D{{#38;2;{s_rgb}}} kernel{rst}", "type": "kernel" }},
        {{ "key": "{m_esc}│           │\\u001b[11D{{#38;2;{t_rgb}}}󰇄 desktop{rst}", "type": "de" }},
        {{ "key": "{m_esc}│           │\\u001b[11D{{#38;2;{p_rgb}}} term{rst}", "type": "terminal" }},
        {{ "key": "{m_esc}│           │\\u001b[11D{{#38;2;{s_rgb}}} wm{rst}", "type": "wm" }},
        {{ "key": "{m_esc}│           │\\u001b[11D{{#38;2;{t_rgb}}} shell{rst}", "type": "shell" }},
        {{ "key": "{m_esc}│           │\\u001b[11D{{#38;2;{p_rgb}}}󰉉 disk{rst}", "type": "disk", "folders": "/" }},
        {{ "key": "{m_esc}│           │\\u001b[11D{{#38;2;{s_rgb}}}  memory{rst}", "type": "memory" }},
        {{ "key": "{m_esc}╰───────────╯{rst}", "type": "custom" }}
    ]
}}"""

    presets["tokyo-night.jsonc"] = f"""{{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {{
        "source": "arch",
        "padding": {{ "top": 1, "right": 2 }},
        "color": {{ "1": "38;2;{p_rgb}", "2": "38;2;{s_rgb}" }}
    }},
    "display": {{ "separator": " " }},
    "modules": [
        "break",
        "break",
        {{ "type": "custom", "format": "{p_esc}╭── \\u001b[1m{s_esc}󰣇 SYSTEM {rst}{p_esc}────────────────────────────────────────────╮{rst}" }},
        {{ "type": "os", "key": "{p_esc}│{rst} {p_esc}󰣇 os{rst}      {m_esc}::{rst}", "format": "{{3}} {{12}}" }},
        {{ "type": "kernel", "key": "{p_esc}│{rst} {t_esc} kernel{rst}  {m_esc}::{rst}", "format": "{{2}}" }},
        {{ "type": "uptime", "key": "{p_esc}│{rst} {s_esc}󰅐 uptime{rst}  {m_esc}::{rst}", "format": "{{2}}h {{3}}m" }},
        {{ "type": "packages", "key": "{p_esc}│{rst} {p_esc}󰏖 pkgs{rst}    {m_esc}::{rst}" }},
        {{ "type": "custom", "format": "{p_esc}├── \\u001b[1m{t_esc} ENVIRONMENT {rst}{p_esc}───────────────────────────────────────┤{rst}" }},
        {{ "type": "wm", "key": "{p_esc}│{rst} {s_esc} wm{rst}      {m_esc}::{rst}", "format": "{{1}}" }},
        {{ "type": "shell", "key": "{p_esc}│{rst} {p_esc} shell{rst}   {m_esc}::{rst}", "format": "{{1}} {{4}}" }},
        {{ "type": "terminal", "key": "{p_esc}│{rst} {t_esc} term{rst}    {m_esc}::{rst}", "format": "{{3}}" }},
        {{ "type": "terminalfont", "key": "{p_esc}│{rst} {s_esc} font{rst}    {m_esc}::{rst}" }},
        {{ "type": "custom", "format": "{p_esc}├── \\u001b[1m{s_esc}󰍛 HARDWARE {rst}{p_esc}──────────────────────────────────────────┤{rst}" }},
        {{ "type": "cpu", "key": "{p_esc}│{rst} {p_esc} cpu{rst}     {m_esc}::{rst}", "showPeCoreCount": true }},
        {{ "type": "memory", "key": "{p_esc}│{rst} {t_esc} ram{rst}     {m_esc}::{rst}", "format": "{{1}} / {{2}} ({{3}})" }},
        {{ "type": "disk", "key": "{p_esc}│{rst} {s_esc}󰋊 disk{rst}    {m_esc}::{rst}", "folders": "/", "format": "{{1}} / {{2}} ({{3}})" }},
        {{ "type": "display", "key": "{p_esc}│{rst} {p_esc}󰍹 display{rst} {m_esc}::{rst}", "format": "{{1}}x{{2}} @ {{3}}Hz" }},
        {{ "type": "custom", "format": "{p_esc}╰────────────────────────────────────────────────────────╯{rst}" }},
        {{ "type": "custom", "format": "                   {m_esc}■ {rst}{p_esc}■ {rst}{s_esc}■ {rst}{t_esc}■ {rst}{fg_esc}■ {rst}" }}
    ]
}}"""

    locks_file = Path(HOME) / ".local/share/hyprconf/fastfetch_locks.json"
    locked_presets = set()
    if locks_file.exists():
        try:
            ldata = json.loads(locks_file.read_text(encoding="utf-8"))
            locked_presets = {str(x) for x in ldata.get("locked", []) if x}
        except Exception:
            pass

    target_dirs = [Path(HOME) / ".local/share/fastfetch/presets"]

    for pdir in target_dirs:
        try:
            pdir.mkdir(parents=True, exist_ok=True)
            for fname, content in presets.items():
                stem = fname[:-6] if fname.endswith(".jsonc") else fname
                target = pdir / fname
                if stem in locked_presets and target.exists():
                    continue
                target.write_text(content)
            print(f"Fastfetch presets updated: {pdir}")
        except Exception as e:
            print(f"Warning: Failed writing fastfetch presets to {pdir}: {e}", file=sys.stderr)


def sync_quickshell_colors(colors):
    """Generate Theme.qml, colors.json, and qmldir for Quickshell components,
    and propagate them to all subdirectories (settings, launcher, launcher-theme, island, lockscreen)."""
    if not QS_DIR.exists():
        return

    theme_qml_content = """pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // Dynamic Obsidian Glassmorphism Palette (auto-updated from colors.json without restarting Quickshell)
    property var _palette: ({
        primary: "#48bbf2",
        secondary: "#676fac",
        tertiary: "#e96779",
        accent: "#48bbf2",
        surface: "#171d20",
        background: "#0e1315",
        foreground: "#f2f2f3",
        on_primary: "#12151c",
        on_secondary: "#12151c",
        on_surface: "#f2f2f3",
        error: "#fd4663",
        on_error: "#181f25",
        muted: "#6b6372",
        variant: "vibrant"
    })

    readonly property color primary: _palette.primary || "#48bbf2"
    readonly property color secondary: _palette.secondary || "#676fac"
    readonly property color tertiary: _palette.tertiary || _palette.secondary || "#e96779"
    readonly property color accent: _palette.accent || _palette.primary || "#48bbf2"
    readonly property color surface: _palette.surface || "#171d20"
    readonly property color background: _palette.background || "#0e1315"
    readonly property color foreground: _palette.foreground || "#f2f2f3"
    readonly property color on_primary: _palette.on_primary || "#12151c"
    readonly property color on_secondary: _palette.on_secondary || "#12151c"
    readonly property color on_surface: _palette.on_surface || "#f2f2f3"
    readonly property color error: _palette.error || "#fd4663"
    readonly property color on_error: _palette.on_error || "#181f25"
    readonly property color muted: _palette.muted || "#6b6372"
    readonly property string variant: _palette.variant || "vibrant"

    readonly property string _colorsPath: {
        var h = Quickshell.env("HOME")
        if (h && h.length > 0) return h + "/.hyprconf/quickshell/colors.json"
        var u = Qt.resolvedUrl("colors.json").toString()
        return u.indexOf("file://") === 0 ? decodeURIComponent(u.slice(7)) : u
    }

    function _applyColorsJson(txt) {
        if (!txt || txt.trim().length === 0) return
        try {
            var parsed = JSON.parse(txt.trim())
            if (parsed && typeof parsed === "object" && parsed.primary) {
                root._palette = parsed
            }
        } catch (e) {}
    }

    readonly property FileView _colorsWatcher: FileView {
        id: colorsFileView
        path: root._colorsPath
        watchChanges: true
        onLoaded: root._applyColorsJson(text())
        onFileChanged: reload()
    }

    // Unified Hyprland Core Opacity & Blur State (shared across all Quickshell modules)
    property real hyprOpacity: 1.0
    property bool hyprBlurEnabled: false

    readonly property string _hyprConfigsPath: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0 ? h : "/home") + "/.hyprconf/hypr/configs/configs.lua"
    }
    readonly property string _hyprDecorationPath: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0 ? h : "/home") + "/.hyprconf/hypr/configs/decoration.lua"
    }

    function _parseHyprConfigs(txt) {
        if (!txt || txt.trim().length === 0) return
        var m = txt.match(/opacity_act\\s*=\\s*([0-9]+(?:\\.[0-9]+)?)/)
        if (m && m[1]) {
            var val = parseFloat(m[1])
            if (!isNaN(val)) root.hyprOpacity = Math.max(0.10, Math.min(1.0, val))
        }
    }

    function _parseHyprDecoration(txt) {
        if (!txt || txt.trim().length === 0) return
        var m = txt.match(/blur\\s*=\\s*\\{[\\s\\S]*?enabled\\s*=\\s*(true|false)/)
        if (m && m[1]) {
            root.hyprBlurEnabled = (m[1] === "true")
        }
    }

    readonly property FileView _hyprConfigsWatcher: FileView {
        path: root._hyprConfigsPath
        watchChanges: true
        onLoaded: root._parseHyprConfigs(text())
        onFileChanged: reload()
    }

    readonly property FileView _hyprDecorationWatcher: FileView {
        path: root._hyprDecorationPath
        watchChanges: true
        onLoaded: root._parseHyprDecoration(text())
        onFileChanged: reload()
    }

    // Color helper functions
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
    }

    function mix(c1, c2, ratio) {
        var t = Math.max(0.0, Math.min(1.0, ratio))
        return Qt.rgba(
            c1.r + (c2.r - c1.r) * t,
            c1.g + (c2.g - c1.g) * t,
            c1.b + (c2.b - c1.b) * t,
            c1.a + (c2.a - c1.a) * t
        )
    }

    // Unified Obsidian Frosted Glass Tokens (dynamically driven by Hyprland Core opacity)
    readonly property color glassBase: Qt.rgba(background.r, background.g, background.b, root.hyprOpacity)
    readonly property color glassElevated: Qt.rgba(surface.r, surface.g, surface.b, root.hyprOpacity >= 0.99 ? 1.0 : Math.min(1.0, Math.max(0.12, root.hyprOpacity * 0.92)))
    readonly property color glassCard: Qt.rgba(surface.r, surface.g, surface.b, root.hyprOpacity >= 0.99 ? 0.88 : Math.min(1.0, Math.max(0.10, 0.62 * root.hyprOpacity)))
    readonly property color glassWell: Qt.rgba(background.r, background.g, background.b, root.hyprOpacity >= 0.99 ? 0.92 : Math.min(1.0, Math.max(0.10, 0.56 * root.hyprOpacity)))
    readonly property color glassRimTop: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.16)
    readonly property color glassRimMid: Qt.rgba(accent.r, accent.g, accent.b, 0.20)
    readonly property color glassRimBottom: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.04)
    readonly property color glassShadow: Qt.rgba(0, 0, 0, 0.48)
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.16)
    readonly property color accentGlow: Qt.rgba(accent.r, accent.g, accent.b, 0.34)
    readonly property color primarySoft: Qt.rgba(primary.r, primary.g, primary.b, 0.16)

    readonly property int radiusModal: 22
    readonly property int radiusCard: 16
    readonly property int radiusTile: 13
    readonly property int radiusPill: 999
}
"""

    qmldir_content = """singleton Theme 1.0 Theme.qml
LockscreenSystemGraph 1.0 LockscreenSystemGraph.qml
LockscreenAudioVisualizer 1.0 LockscreenAudioVisualizer.qml
"""

    try:
        QS_DIR.mkdir(parents=True, exist_ok=True)
        for name in ("quickshell", "hypr", "gtk-3.0", "gtk-4.0", "btop", "kitty", "nvim", "xsettingsd"):
            cfg_path = Path(HOME) / f".config/{name}"
            src_path = Path(HOME) / f".hyprconf/{name}"
            if not cfg_path.exists() and src_path.exists():
                try:
                    cfg_path.parent.mkdir(parents=True, exist_ok=True)
                    cfg_path.symlink_to(src_path)
                except Exception:
                    pass

        def safe_write(p: Path, content: str):
            try:
                if not p.exists() or p.read_text() != content:
                    p.write_text(content)
            except Exception:
                p.write_text(content)

        # 1. Write root Theme.qml, qmldir, and colors.json only when changed
        safe_write(QS_DIR / "Theme.qml", theme_qml_content)
        safe_write(QS_DIR / "qmldir", qmldir_content)
        safe_write(QS_DIR / "colors.json", json.dumps(colors, indent=2) + "\n")
        user_colors_json = Path(HOME) / ".local" / "share" / "hyprconf" / "colors.json"
        if user_colors_json.parent.exists():
            safe_write(user_colors_json, json.dumps(colors, indent=2) + "\n")

        # Subproject qmldir definitions
        SUBPROJECT_QMLDIRS = {
            "settings": """singleton Theme 1.0 Theme.qml
BezierGraph 1.0 BezierGraph.qml
CapsuleSwitch 1.0 CapsuleSwitch.qml
ModernSlider 1.0 ModernSlider.qml
ModernDropdown 1.0 ModernDropdown.qml
SettingCard 1.0 SettingCard.qml
DraggableWidget 1.0 DraggableWidget.qml
LockscreenSection 1.0 LockscreenSection.qml
LockscreenInspector 1.0 LockscreenInspector.qml
WeatherSection 1.0 WeatherSection.qml
WeatherAtmosphere 1.0 WeatherAtmosphere.qml
IslandSection 1.0 IslandSection.qml
WidgetsSection 1.0 WidgetsSection.qml
DockSection 1.0 DockSection.qml
ResizableDraggableWidget 1.0 ResizableDraggableWidget.qml
DesktopClock 1.0 DesktopClock.qml
DesktopVisualizer 1.0 DesktopVisualizer.qml
DesktopSystemMonitor 1.0 DesktopSystemMonitor.qml
DesktopAudioPlayer 1.0 DesktopAudioPlayer.qml
DesktopWeather 1.0 DesktopWeather.qml
AudioVisualizer 1.0 AudioVisualizer.qml
LockscreenSystemGraph 1.0 LockscreenSystemGraph.qml
LockscreenAudioVisualizer 1.0 LockscreenAudioVisualizer.qml
ControlCenterSection 1.0 ControlCenterSection.qml
BarSection 1.0 BarSection.qml
KeybindsSection 1.0 KeybindsSection.qml
UpdateSection 1.0 UpdateSection.qml
PluginsSection 1.0 PluginsSection.qml
SystemIdleSection 1.0 SystemIdleSection.qml
SystemAppsSection 1.0 SystemAppsSection.qml
CanvasPresetsModal 1.0 CanvasPresetsModal.qml
FastfetchSection 1.0 FastfetchSection.qml
""",
            "dock": """singleton Theme 1.0 Theme.qml
DockLayer 1.0 DockLayer.qml
DockItem 1.0 DockItem.qml
DockContextMenu 1.0 DockContextMenu.qml
DockTooltip 1.0 DockTooltip.qml
""",
            "launcher": """singleton Theme 1.0 Theme.qml
Style1 1.0 Style1.qml
Style2 1.0 Style2.qml
Spotlight 1.0 Spotlight.qml
""",
            "launcher-theme": """singleton Theme 1.0 Theme.qml
""",
            "ide": """singleton Theme 1.0 Theme.qml
""",
            "emoji": """singleton Theme 1.0 Theme.qml
""",
            "quickpaste": """singleton Theme 1.0 Theme.qml
""",
            "updater": """singleton Theme 1.0 Theme.qml
""",
            "keybinds": """singleton Theme 1.0 Theme.qml
""",
            "screenshot": """singleton Theme 1.0 Theme.qml
ScreenshotView 1.0 ScreenshotView.qml
""",
            "wallpaper": """singleton Theme 1.0 Theme.qml
WallpaperView 1.0 WallpaperView.qml
""",
            "welcome": """singleton Theme 1.0 Theme.qml
""",
            "widgets": """singleton Theme 1.0 Theme.qml
DesktopWidgetsLayer 1.0 DesktopWidgetsLayer.qml
DesktopClock 1.0 DesktopClock.qml
DesktopVisualizer 1.0 DesktopVisualizer.qml
DesktopSystemMonitor 1.0 DesktopSystemMonitor.qml
DesktopAudioPlayer 1.0 DesktopAudioPlayer.qml
DesktopWeather 1.0 DesktopWeather.qml
""",
            "island": """singleton Theme 1.0 Theme.qml
IslandShape 1.0 IslandShape.qml
IslandTravel 1.0 IslandTravel.qml
CollapsedBar 1.0 CollapsedBar.qml
DashboardView 1.0 DashboardView.qml
HomePage 1.0 HomePage.qml
PowerView 1.0 PowerView.qml
WallpaperView 1.0 WallpaperView.qml
ProfileBanner 1.0 ProfileBanner.qml
QuickToggles 1.0 QuickToggles.qml
WifiCard 1.0 WifiCard.qml
BluetoothCard 1.0 BluetoothCard.qml
VerticalSlider 1.0 VerticalSlider.qml
ControlCenterGrid 1.0 ControlCenterGrid.qml
ControlCenterHeader 1.0 ControlCenterHeader.qml
BottomCard 1.0 BottomCard.qml
LauncherView 1.0 LauncherView.qml
Style1 1.0 Style1.qml
Style2 1.0 Style2.qml
Spotlight 1.0 Spotlight.qml
ThemeSwitcherView 1.0 ThemeSwitcherView.qml
ScreenshotView 1.0 ScreenshotView.qml
PolkitView 1.0 PolkitView.qml
StatusPage 1.0 StatusPage.qml
NetworkDetailPage 1.0 NetworkDetailPage.qml
ClipboardView 1.0 ClipboardView.qml
AudioVisualizer 1.0 AudioVisualizer.qml
EmojiView 1.0 EmojiView.qml
KeybindsView 1.0 KeybindsView.qml
WifiNetworkDialog 1.0 WifiNetworkDialog.qml
EthernetNetworkDialog 1.0 EthernetNetworkDialog.qml
WeatherPage 1.0 WeatherPage.qml
WeatherAtmosphere 1.0 WeatherAtmosphere.qml
IslandBatteryIndicator 1.0 IslandBatteryIndicator.qml
IslandMediaIndicators 1.0 IslandMediaIndicators.qml
GlassRim 1.0 GlassRim.qml
ControlCenterHeader 1.0 ControlCenterHeader.qml
ControlCenterGrid 1.0 ControlCenterGrid.qml
BluetoothDialog 1.0 BluetoothDialog.qml
AudioMixerDialog 1.0 AudioMixerDialog.qml
NightLightDialog 1.0 NightLightDialog.qml
CaffeineDialog 1.0 CaffeineDialog.qml
WallpaperFx 1.0 WallpaperFx.qml
MediaDownloaderView 1.0 MediaDownloaderView.qml
SwitcherView 1.0 SwitcherView.qml
""",
            "lockscreen": """singleton Theme 1.0 Theme.qml
LockscreenSystemGraph 1.0 LockscreenSystemGraph.qml
LockscreenAudioVisualizer 1.0 LockscreenAudioVisualizer.qml
""",
            "bar": """singleton Theme 1.0 Theme.qml
Bar 1.0 Bar.qml
BarPopup 1.0 BarPopup.qml
BarTooltip 1.0 BarTooltip.qml
BarPowerMenu 1.0 BarPowerMenu.qml
BarOSD 1.0 BarOSD.qml
BarNotificationToast 1.0 BarNotificationToast.qml
BarTrailBridge 1.0 BarTrailBridge.qml
Pill 1.0 Pill.qml
ActionButton 1.0 ActionButton.qml
MonoText 1.0 MonoText.qml
SvgIcon 1.0 SvgIcon.qml
BarWidgetLoader 1.0 BarWidgetLoader.qml
BarLauncher 1.0 widgets/BarLauncher.qml
BarTray 1.0 widgets/BarTray.qml
BarWorkspaces 1.0 widgets/BarWorkspaces.qml
BarWeather 1.0 widgets/BarWeather.qml
BarPowerProfile 1.0 widgets/BarPowerProfile.qml
BarMedia 1.0 widgets/BarMedia.qml
BarClock 1.0 widgets/BarClock.qml
BarNotification 1.0 widgets/BarNotification.qml
BarPkgUpdate 1.0 widgets/BarPkgUpdate.qml
BarQuickToggles 1.0 widgets/BarQuickToggles.qml
BarCaffeine 1.0 widgets/BarCaffeine.qml
BarNightlight 1.0 widgets/BarNightlight.qml
BarClipboard 1.0 widgets/BarClipboard.qml
BarSystemInfo 1.0 widgets/BarSystemInfo.qml
BarVolume 1.0 widgets/BarVolume.qml
BarPower 1.0 widgets/BarPower.qml
BarBattery 1.0 widgets/BarBattery.qml
BarNetwork 1.0 widgets/BarNetwork.qml
BarActiveWindow 1.0 widgets/BarActiveWindow.qml
BarVisualizer 1.0 widgets/BarVisualizer.qml
BarDnd 1.0 widgets/BarDnd.qml
BarMediaDownloader 1.0 widgets/BarMediaDownloader.qml
""",
        }

        # 2. Propagate Theme.qml, colors.json, and custom qmldir into all subdirectories
        for item in QS_DIR.iterdir():
            if item.is_dir() and not item.name.startswith("."):
                sub_theme = item / "Theme.qml"
                sub_colors = item / "colors.json"
                sub_qmldir = item / "qmldir"

                if not sub_theme.is_symlink() or (os.path.islink(sub_theme) and os.readlink(sub_theme) != "../Theme.qml"):
                    sub_theme.unlink(missing_ok=True)
                    sub_theme.symlink_to("../Theme.qml")

                if not sub_colors.is_symlink() or (os.path.islink(sub_colors) and os.readlink(sub_colors) != "../colors.json"):
                    sub_colors.unlink(missing_ok=True)
                    sub_colors.symlink_to("../colors.json")

                if item.name in SUBPROJECT_QMLDIRS:
                    expected_content = SUBPROJECT_QMLDIRS[item.name]
                    if sub_qmldir.is_symlink() or not sub_qmldir.exists() or sub_qmldir.read_text() != expected_content:
                        sub_qmldir.unlink(missing_ok=True)
                        sub_qmldir.write_text(expected_content)
                else:
                    if not sub_qmldir.exists():
                        sub_qmldir.symlink_to("../qmldir")

        # Ensure island has valid relative symlinks to launcher styles
        island_dir = QS_DIR / "island"
        launcher_dir = QS_DIR / "launcher"
        if island_dir.exists() and launcher_dir.exists():
            for style in ("Style1.qml", "Style2.qml"):
                style_link = island_dir / style
                target_rel = Path("..") / "launcher" / style
                if (launcher_dir / style).exists():
                    try:
                        if not style_link.is_symlink() or os.readlink(style_link) != str(target_rel):
                            style_link.unlink(missing_ok=True)
                            style_link.symlink_to(target_rel)
                    except Exception:
                        pass

        # Ensure island and bar have valid relative symlinks to dock, widgets, and island modules
        for shell_name in ("island", "bar"):
            shell_dir = QS_DIR / shell_name
            if shell_dir.exists():
                mods = [("dock_mod", "dock"), ("widgets_mod", "widgets")]
                if shell_name == "bar":
                    mods.append(("island_mod", "island"))
                for mod_name, folder in mods:
                    m_link = shell_dir / mod_name
                    target_rel = Path("..") / folder
                    if (QS_DIR / folder).exists():
                        try:
                            if not m_link.is_symlink() or os.readlink(m_link) != str(target_rel):
                                m_link.unlink(missing_ok=True)
                                m_link.symlink_to(target_rel)
                        except Exception:
                            pass

        # Ensure settings has valid relative symlinks to desktop widgets
        settings_dir = QS_DIR / "settings"
        widgets_dir = QS_DIR / "widgets"
        if settings_dir.exists() and widgets_dir.exists():
            for widget in ("DesktopClock.qml", "DesktopVisualizer.qml", "DesktopSystemMonitor.qml", "DesktopAudioPlayer.qml", "DesktopWeather.qml"):
                w_link = settings_dir / widget
                target_rel = Path("..") / "widgets" / widget
                if (widgets_dir / widget).exists():
                    try:
                        if not w_link.is_symlink() or os.readlink(w_link) != str(target_rel):
                            w_link.unlink(missing_ok=True)
                            w_link.symlink_to(target_rel)
                    except Exception:
                        pass

        # Theme.qml watches colors.json reactively via FileView — no full shell reload needed!
        print(f"Quickshell colors synced: {QS_DIR}/colors.json")
    except Exception as e:
        print(f"Warning: Quickshell color sync failed: {e}", file=sys.stderr)


def notify_kde_reload():
    """Signal running Qt/KDE apps (e.g. Dolphin) to reload their color palette via DBus."""
    try:
        subprocess.run(
            [
                "dbus-send", "--session", "--type=signal",
                "/KGlobalSettings", "org.kde.KGlobalSettings.notifyChange",
                "int32:3", "int32:0",
            ],
            capture_output=True, timeout=3,
        )
    except Exception:
        pass


def dispatch_plugin_hooks(event="on_color_change"):
    """Discover and execute registered plugin hooks ONLY if installed and enabled in installed.json."""
    installed_file = Path(HOME) / ".local" / "share" / "hyprconf" / "plugins" / "installed.json"
    if not installed_file.exists():
        return

    try:
        with open(installed_file, "r", encoding="utf-8") as f:
            installed_data = json.load(f)
    except Exception:
        return

    if not isinstance(installed_data, dict):
        return

    plugins_dir = Path(HOME) / ".local" / "share" / "hyprconf" / "plugins"
    for plugin_id, status in installed_data.items():
        if not isinstance(status, dict) or not status.get("enabled", False):
            continue

        pdir = plugins_dir / plugin_id
        if not pdir.is_dir():
            continue

        manifest = pdir / "plugin.json"
        if not manifest.exists():
            continue

        try:
            with open(manifest, "r", encoding="utf-8") as f:
                meta = json.load(f)

            hooks = meta.get("hooks", {})
            hook_cmd = hooks.get(event)
            if hook_cmd:
                cmd_parts = hook_cmd.split()
                executable = pdir / cmd_parts[0]
                if executable.exists():
                    cmd = [sys.executable, str(executable)] + cmd_parts[1:] if executable.suffix == ".py" else [str(executable)] + cmd_parts[1:]
                    subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except Exception:
            pass


def _wallpaper_config_path(for_write=False) -> Path:
    """Resolve user wallpaper_config.json path with cache fallback."""
    user_cfg = Path.home() / ".local" / "share" / "hyprconf" / "wallpaper_config.json"
    if for_write:
        return user_cfg if user_cfg.parent.exists() else (CACHE_DIR / "wallpaper_config.json")
    return user_cfg if user_cfg.exists() else (CACHE_DIR / "wallpaper_config.json")


def _read_wallpaper_config() -> dict:
    """Load persisted theme preferences from wallpaper_config.json."""
    cfg_file = _wallpaper_config_path(for_write=False)
    if cfg_file.exists():
        try:
            data = json.loads(cfg_file.read_text())
            if isinstance(data, dict):
                return data
        except Exception:
            pass
    return {}


def _write_wallpaper_config(updates: dict):
    """Persist one or more theme preference keys to wallpaper_config.json."""
    cfg_file = _wallpaper_config_path(for_write=True)
    try:
        cfg_data = _read_wallpaper_config()
        changed = False
        for k, v in updates.items():
            if cfg_data.get(k) != v:
                cfg_data[k] = v
                changed = True
        if changed or not cfg_file.exists():
            cfg_file.parent.mkdir(parents=True, exist_ok=True)
            cfg_file.write_text(json.dumps(cfg_data, indent=2))
    except Exception:
        pass


def get_saved_variant():
    """Retrieve user-selected color variant from wallpaper_config.json."""
    variant = _read_wallpaper_config().get("color_variant")
    return str(variant).lower() if variant else "vibrant"


def get_dual_tone_border() -> bool:
    """Return whether 45-degree dual-tone active borders are enabled (default True)."""
    val = _read_wallpaper_config().get("dual_tone_border")
    return val if isinstance(val, bool) else True


def sync_hypr_border_only(dual_tone=None):
    """Regenerate only hypr/theme.lua from colors.json and reload Hyprland borders."""
    if dual_tone is not None:
        _write_wallpaper_config({"dual_tone_border": bool(dual_tone)})
    else:
        dual_tone = get_dual_tone_border()

    colors = None
    colors_file = QS_DIR / "colors.json"
    if colors_file.exists():
        try:
            colors = json.loads(colors_file.read_text())
        except Exception:
            colors = None
    if not colors:
        wall = resolve_current_wallpaper()
        if wall and os.path.exists(wall):
            colors = extract_wallpaper_palette(wall, variant=get_saved_variant())
    if not colors:
        colors = get_fallback_colors()

    generate_hypr_lua(colors, dual_tone=dual_tone)
    subprocess.run(["hyprctl", "eval", "local _s, _m = pcall(dofile, os.getenv('HOME') .. '/.hyprconf/hypr/theme.lua'); if _s and _m and _m.apply_theme then _m.apply_theme() end"], capture_output=True)


def sync_theme(wallpaper_path=None, variant=None):
    # Auto-resolve current wallpaper if none provided
    if not wallpaper_path:
        wallpaper_path = resolve_current_wallpaper()

    if not variant:
        variant = get_saved_variant()
    else:
        _write_wallpaper_config({"color_variant": variant})

    colors = None
    if wallpaper_path and os.path.exists(wallpaper_path):
        colors = extract_wallpaper_palette(wallpaper_path, variant=variant)

    if not colors:
        colors = get_fallback_colors()

    # Generate Hyprland borders and Kitty theme
    generate_hypr_lua(colors)
    generate_kitty_conf(colors)
    generate_starship_theme(colors)

    # Generate colors.sh for shell scripts and gum
    generate_shell_colors(colors)

    # Sync qt6ct/qt5ct, kdeglobals, and Kvantum glass theme so Qt/KDE apps match wallpaper, opacity, and blur
    generate_qt6ct_colors(colors)
    generate_kdeglobals_colors(colors)
    generate_kvantum_theme(colors)

    # Sync btop theme so terminal monitor matches system palette
    generate_btop_theme(colors)

    # Sync Neovim base16 and telescope palette
    generate_neovim_theme(colors)

    # Sync GTK3 and GTK4 themes
    generate_gtk_theme(colors)
    reload_gtk(colors)

    # Sync minimal New Tab themes for Chromium-based & Firefox-based browsers
    generate_browser_ntp_theme(colors)

    # Sync fastfetch presets to wallpaper palette
    generate_fastfetch_presets(colors)

    # Update Hyprland border colors in-memory via theme.lua (instant, zero compositor shake)
    subprocess.run(["hyprctl", "eval", "local _s, _m = pcall(dofile, os.getenv('HOME') .. '/.hyprconf/hypr/theme.lua'); if _s and _m and _m.apply_theme then _m.apply_theme() end"], capture_output=True)

    # Reload running Kitty instances live via socket IPC and Neovim via signal
    theme_file = Path(HOME) / ".hyprconf/kitty/themes/theme.conf"
    reload_kitty_instances(theme_file)
    subprocess.run("killall -SIGUSR1 nvim 2>/dev/null || true", shell=True)

    # Notify KDE/Qt apps (Dolphin, etc.) to reload their color palette via DBus
    notify_kde_reload()

    # Sync Quickshell components (Theme.qml, qmldir, colors.json) and trigger hot-reload
    sync_quickshell_colors(colors)

    # Dispatch event hooks to active Hyprconf plugins (e.g. code-theme-sync)
    dispatch_plugin_hooks("on_color_change")

    print(f"Theme colors applied ({variant}): primary={colors.get('primary')} accent={colors.get('accent')} surface={colors.get('surface')}")


def sync_kvantum_only():
    """Regenerate only Kvantum & kdeglobals colors (+ live opacity/blur) and notify KDE/Qt apps."""
    colors = None
    colors_file = QS_DIR / "colors.json"
    if colors_file.exists():
        try:
            colors = json.loads(colors_file.read_text())
        except Exception:
            colors = None
    if not colors:
        colors = get_fallback_colors()
    generate_qt6ct_colors(colors)
    generate_kdeglobals_colors(colors)
    generate_kvantum_theme(colors)
    notify_kde_reload()


def _parse_bool_flag(raw: str) -> bool:
    return raw.strip().lower() in ("1", "true", "on", "yes", "enable", "enabled")


def _parse_cli_args(args):
    wall = None
    variant = None
    palette_mode = False
    all_variants = False
    dual_border = None
    sync_lua_only = False
    sync_kvantum = False

    idx = 0
    while idx < len(args):
        arg = args[idx]
        if arg in ("--palette", "--json"):
            palette_mode = True
            idx += 1
        elif arg == "--all-variants":
            palette_mode = True
            all_variants = True
            idx += 1
        elif arg == "--sync-lua":
            sync_lua_only = True
            idx += 1
        elif arg == "--sync-kvantum":
            sync_kvantum = True
            idx += 1
        elif arg == "--dual-border" and idx + 1 < len(args):
            dual_border = _parse_bool_flag(args[idx + 1])
            idx += 2
        elif arg.startswith("--dual-border="):
            dual_border = _parse_bool_flag(arg.split("=", 1)[1])
            idx += 1
        elif arg in ("--variant", "-v") and idx + 1 < len(args):
            variant = args[idx + 1].strip().lower()
            idx += 2
        elif arg.startswith("--variant="):
            variant = arg.split("=", 1)[1].strip().lower()
            idx += 1
        elif not wall and os.path.exists(arg):
            wall = arg
            idx += 1
        elif not variant and arg.lower() in ALL_VARIANTS:
            variant = arg.lower()
            idx += 1
        else:
            idx += 1

    return wall, variant, palette_mode, all_variants, dual_border, sync_lua_only, sync_kvantum


def main():
    wall, variant, palette_mode, all_variants, dual_border, sync_lua_only, sync_kvantum = _parse_cli_args(sys.argv[1:])

    # Fast read-only preview mode skips system sync lock & compositor writes
    if palette_mode:
        if not wall:
            wall = resolve_current_wallpaper()
        payload = extract_wallpaper_preview(wall, variant=variant or "vibrant", all_variants=all_variants)
        print(json.dumps(payload))
        return

    # Use user-isolated lock to avoid multi-user permission collisions
    lock_file = get_lock_file()
    try:
        lock_fd = os.open(str(lock_file), os.O_CREAT | os.O_RDWR, 0o600)
    except PermissionError:
        fallback = CACHE_DIR / "hypr_colors_sync.lock"
        fallback.parent.mkdir(parents=True, exist_ok=True)
        lock_fd = os.open(str(fallback), os.O_CREAT | os.O_RDWR, 0o600)

    try:
        fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        # Another instance is already syncing colors, skip
        sys.exit(0)

    try:
        if sync_kvantum:
            sync_kvantum_only()
        elif dual_border is not None and not wall and not variant:
            _write_wallpaper_config({"dual_tone_border": dual_border})
            sync_hypr_border_only(dual_tone=dual_border)
        elif sync_lua_only:
            sync_hypr_border_only(dual_tone=get_dual_tone_border())
        else:
            if dual_border is not None:
                _write_wallpaper_config({"dual_tone_border": dual_border})
            if not wall:
                wall = resolve_current_wallpaper()

            sync_theme(wall, variant=variant)
    finally:
        try:
            fcntl.flock(lock_fd, fcntl.LOCK_UN)
            os.close(lock_fd)
        except Exception:
            pass


if __name__ == "__main__":
    main()
