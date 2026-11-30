#!/usr/bin/env bash
# ==============================================================================
# qs-screenshot.sh — Adaptive Screenshot Studio Launcher
# - In Dynamic Island mode: opens inside the island notch
# - In Full Top Bar mode: toggles standalone centered obsidian modal (no island daemon)
# ==============================================================================

set -euo pipefail

export QS_NO_RELOAD_POPUP=1

uid="${UID:-$(id -u)}"
mkdir -p "$HOME/Pictures/Screenshots"

# Self-heal ~/.config/quickshell symlink if copied onto a fresh user profile
if [[ ! -e "$HOME/.config/quickshell" && -d "$HOME/.hyprconf/quickshell" ]]; then
    mkdir -p "$HOME/.config"
    ln -sfn "$HOME/.hyprconf/quickshell" "$HOME/.config/quickshell"
fi

bar_cfg="$HOME/.local/share/hyprconf/bar.json"
is_bar_mode=false

if [[ -f "$bar_cfg" ]] && grep -q '"top_panel":\s*"bar"' "$bar_cfg" 2>/dev/null; then
    is_bar_mode=true
elif pgrep -u "$uid" -f "qs -c bar" >/dev/null 2>&1 && ! pgrep -u "$uid" -f "qs -c island" >/dev/null 2>&1; then
    is_bar_mode=true
fi

if [[ "$is_bar_mode" == "true" ]]; then
    if pgrep -u "$uid" -f "qs -c screenshot" >/dev/null 2>&1; then
        pkill -u "$uid" -f "qs -c screenshot" 2>/dev/null || true
        exit 0
    else
        exec qs -c screenshot "$@"
    fi
else
    if pgrep -u "$uid" -f "qs -c island" >/dev/null 2>&1; then
        if qs ipc -c island call island toggleScreenshot >/dev/null 2>&1; then
            exit 0
        fi
    else
        qs -c island -d >/dev/null 2>&1 || true
        for _ in {1..20}; do
            sleep 0.15
            if qs ipc -c island call island openScreenshot >/dev/null 2>&1; then
                exit 0
            fi
        done
    fi

    # Fallback: launch standalone Screenshot Studio modal if Island IPC is unavailable
    if pgrep -u "$uid" -f "qs -c screenshot" >/dev/null 2>&1; then
        pkill -u "$uid" -f "qs -c screenshot" 2>/dev/null || true
        exit 0
    fi
    exec qs -c screenshot "$@"
fi
