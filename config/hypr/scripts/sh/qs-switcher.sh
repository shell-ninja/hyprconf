#!/usr/bin/env bash
# ==============================================================================
# qs-switcher.sh — Window Switcher (Alt+Tab) & Workspace Overview Launcher
# ==============================================================================

set -euo pipefail
export QS_NO_RELOAD_POPUP=1

mode="${1:---next}"
SENTINEL="/tmp/hyprconf_switcher_alttab"

if [[ "$mode" == "--commit" ]]; then
    [[ -f "$SENTINEL" ]] || exit 0
    rm -f "$SENTINEL"
    exec qs ipc -c switcher call switcher commitIfAltTab 2>/dev/null || exit 0
fi

if [[ "$mode" == "--cancel" ]]; then
    rm -f "$SENTINEL"
    exec qs ipc -c switcher call switcher close 2>/dev/null || exit 0
fi

if ! pgrep -f "qs -c switcher" >/dev/null 2>&1; then
    if [[ "$mode" == "--daemon" ]]; then
        exec qs -c switcher -d
    fi
    setsid -f qs -c switcher -d >/dev/null 2>&1
    sleep 0.35
fi

case "$mode" in
    --daemon)
        exit 0
        ;;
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
