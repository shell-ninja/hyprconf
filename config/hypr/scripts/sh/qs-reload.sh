#!/usr/bin/env bash
# ==============================================================================
# qs-reload.sh — Cleanly terminate and reload Quickshell (Dynamic Island + Desktop Widgets)
# Usage:
#   qs-reload.sh          → Terminate and restart all Quickshell components
#   qs-reload.sh --quiet  → Reload silently without notification
# ==============================================================================

set -euo pipefail

export QS_NO_RELOAD_POPUP=1

scripts_dir="$HOME/.hyprconf/hypr/scripts"
sh_dir="$scripts_dir/sh"
py_dir="$scripts_dir/py"

# Auto-link ~/.config/quickshell if missing or broken
if [[ ! -e "$HOME/.config/quickshell" && -d "$HOME/.hyprconf/quickshell" ]]; then
    mkdir -p "$HOME/.config"
    ln -sfn "$HOME/.hyprconf/quickshell" "$HOME/.config/quickshell"
fi

# 1. Terminate running Quickshell instances and children cleanly
pkill -u \"${UID:-$(id -u)}\" -x qs 2>/dev/null || true
pkill -u \"${UID:-$(id -u)}\" -x quickshell 2>/dev/null || true
pkill -u \"${UID:-$(id -u)}\" -9 -f "[a]udio-monitor.py" 2>/dev/null || true
pkill -u \"${UID:-$(id -u)}\" -9 -f "[n]etwork-speed.py" 2>/dev/null || true
pkill -u \"${UID:-$(id -u)}\" -9 -f "[p]actl subscribe" 2>/dev/null || true
pkill -u \"${UID:-$(id -u)}\" -x cava 2>/dev/null || true

# Wait until processes have fully terminated to avoid race condition on restart
for _ in {1..15}; do
    if ! pgrep -u \"${UID:-$(id -u)}\" -x qs >/dev/null 2>&1 && ! pgrep -u \"${UID:-$(id -u)}\" -x quickshell >/dev/null 2>&1; then
        break
    fi
    sleep 0.1
done

# If any process is still hanging, force terminate
if pgrep -u \"${UID:-$(id -u)}\" -x qs >/dev/null 2>&1 || pgrep -u \"${UID:-$(id -u)}\" -x quickshell >/dev/null 2>&1; then
    killall -9 qs quickshell 2>/dev/null || true
    sleep 0.15
fi

# Active top shell (Dynamic Island or Full Top Bar) natively embeds DockLayer & DesktopWidgetsLayer.
top_mode="island"
bar_cfg="$HOME/.local/share/hyprconf/bar.json"
if [[ -f "$bar_cfg" ]] && grep -q '"top_panel":\s*"bar"' "$bar_cfg" 2>/dev/null; then
    top_mode="bar"
fi

if [[ "$top_mode" == "bar" && -f "$sh_dir/qs-bar.sh" ]]; then
    nohup bash "$sh_dir/qs-bar.sh" --start >/dev/null 2>&1 &
elif [[ -f "$sh_dir/qs-island.sh" ]]; then
    nohup bash "$sh_dir/qs-island.sh" --start >/dev/null 2>&1 &
fi

if [[ -f "$sh_dir/qs-quickpaste.sh" ]]; then
    nohup bash "$sh_dir/qs-quickpaste.sh" --daemon >/dev/null 2>&1 &
fi


# 5. Notify user of successful reload
if [[ "${1:-}" != "--quiet" && "${1:-}" != "-q" ]]; then
    notify-send -a "Quickshell" \
        -i preferences-desktop-theme \
        -t 2200 \
        -h string:x-canonical-private-synchronous:qs-reload \
        "Quickshell Reloaded" \
        "Dynamic Island and desktop widgets reloaded successfully." 2>/dev/null || true
fi
