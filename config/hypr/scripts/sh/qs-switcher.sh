#!/usr/bin/env bash
# ==============================================================================
# qs-switcher.sh — Adaptive Window Switcher (Alt+Tab) & Workspace Overview
# - In Dynamic Island mode: expands the Dynamic Island notch into SwitcherView
# - In Full Top Bar mode: toggles the standalone centered Switcher overlay
# ==============================================================================

set -euo pipefail
export QS_NO_RELOAD_POPUP=1

mode="${1:---next}"
SENTINEL="/tmp/hyprconf_switcher_alttab"

bar_cfg="$HOME/.local/share/hyprconf/bar.json"
is_bar_mode=false

if [[ -f "$bar_cfg" ]] && grep -q '"top_panel":\s*"bar"' "$bar_cfg" 2>/dev/null; then
    is_bar_mode=true
elif pgrep -u \"${UID:-$(id -u)}\" -f "qs -c bar" >/dev/null 2>&1 && ! pgrep -u \"${UID:-$(id -u)}\" -f "qs -c island" >/dev/null 2>&1; then
    is_bar_mode=true
fi

if [[ "$mode" == "--daemon" ]]; then
    if [[ "$is_bar_mode" == "true" ]]; then
        if ! pgrep -u \"${UID:-$(id -u)}\" -f "qs -c switcher" >/dev/null 2>&1; then
            exec qs -c switcher -d
        fi
    fi
    exit 0
fi

if [[ "$is_bar_mode" == "true" ]]; then
    if [[ "$mode" == "--commit" ]]; then
        [[ -f "$SENTINEL" ]] || exit 0
        rm -f "$SENTINEL"
        exec qs ipc -c switcher call switcher commitIfAltTab 2>/dev/null || exit 0
    fi
    if [[ "$mode" == "--cancel" ]]; then
        rm -f "$SENTINEL"
        exec qs ipc -c switcher call switcher close 2>/dev/null || exit 0
    fi
    if ! pgrep -u \"${UID:-$(id -u)}\" -f "qs -c switcher" >/dev/null 2>&1; then
        setsid -f qs -c switcher -d >/dev/null 2>&1
        sleep 0.35
    fi
    case "$mode" in
        --overview)
            rm -f "$SENTINEL"
            exec qs ipc -c switcher call switcher toggleOverview
            ;;
        --prev)
            touch "$SENTINEL"
            exec qs ipc -c switcher call switcher prev
            ;;
        --next|*)
            touch "$SENTINEL"
            exec qs ipc -c switcher call switcher next
            ;;
    esac
else
    if [[ "$mode" == "--commit" ]]; then
        [[ -f "$SENTINEL" ]] || exit 0
        rm -f "$SENTINEL"
        exec qs ipc -c island call island commitSwitcherAltTab 2>/dev/null || exit 0
    fi
    if [[ "$mode" == "--cancel" ]]; then
        rm -f "$SENTINEL"
        exec qs ipc -c island call island closeSwitcher 2>/dev/null || exit 0
    fi
    if ! pgrep -u \"${UID:-$(id -u)}\" -f "qs -c island" >/dev/null 2>&1; then
        setsid -f qs -c island -d >/dev/null 2>&1
        sleep 0.35
    fi
    case "$mode" in
        --overview)
            rm -f "$SENTINEL"
            exec qs ipc -c island call island toggleSwitcherOverview
            ;;
        --prev)
            touch "$SENTINEL"
            exec qs ipc -c island call island prevSwitcher
            ;;
        --next|*)
            touch "$SENTINEL"
            exec qs ipc -c island call island nextSwitcher
            ;;
    esac
fi
