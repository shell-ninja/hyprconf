#!/usr/bin/env bash
# qs-media-downloader.sh — Launch or toggle Hyprconf Media Downloader

set -euo pipefail
export QS_NO_RELOAD_POPUP=1

uid="${UID:-$(id -u)}"
bar_cfg="$HOME/.local/share/hyprconf/bar.json"
is_bar_mode=false
bar_re='(^|/)(qs|quickshell)\s+(-c\s+bar|-p\s+.*quickshell/bar)'
island_re='(^|/)(qs|quickshell)\s+(-c\s+island|-p\s+.*quickshell/island)'

if [[ -f "$bar_cfg" ]] && grep -q '"top_panel":\s*"bar"' "$bar_cfg" 2>/dev/null; then
    is_bar_mode=true
elif pgrep -u "$uid" -f "$bar_re" >/dev/null 2>&1 && ! pgrep -u "$uid" -f "$island_re" >/dev/null 2>&1; then
    is_bar_mode=true
fi

if [[ "$is_bar_mode" == "true" ]]; then
    if pgrep -u "$uid" -f "$bar_re" >/dev/null 2>&1; then
        exec qs ipc -c bar call bar toggleMediaDownloader
    fi
fi

exec "$HOME/.hyprconf/hypr/scripts/sh/qs-island.sh" --media
