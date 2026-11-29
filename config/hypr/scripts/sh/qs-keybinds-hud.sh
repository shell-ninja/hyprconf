#!/usr/bin/env bash
# qs-keybinds-hud.sh — Interactive Keyboard Shortcuts HUD Cheatsheet
set -euo pipefail

export QS_NO_RELOAD_POPUP=1

if pgrep -u \"${UID:-$(id -u)}\" -f "qs.*-c.*keybinds" >/dev/null 2>&1 || pgrep -u \"${UID:-$(id -u)}\" -f "keybinds/shell.qml" >/dev/null 2>&1; then
    pkill -u \"${UID:-$(id -u)}\" -f "qs.*-c.*keybinds" 2>/dev/null || true
    pkill -u \"${UID:-$(id -u)}\" -f "keybinds/shell.qml" 2>/dev/null || true
    exit 0
fi

exec qs -c keybinds
