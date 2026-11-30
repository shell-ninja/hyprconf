#!/usr/bin/env bash
# =============================================================================
#  qs-welcome.sh — Quickshell Welcome to Hyprconf supervisor
# =============================================================================
export QS_NO_RELOAD_POPUP=1

# Resolve installed Hyprconf version
installed_ver=""
for vf in "$HOME/.hyprconf/.version" "$HOME/.local/share/hyprconf/.version"; do
    if [[ -f "$vf" ]]; then
        installed_ver="$(tr -d '[:space:]' < "$vf")"
        [[ -n "$installed_ver" ]] && break
    fi
done

start_page=""
after_update=false

# Check autostart setting:
# Even if user disabled show_on_startup, launch ONCE on the "What's New" page when
# Hyprconf updates to a new version (unless prompt_on_update is explicitly false).
if [[ "${1:-}" == "--autostart" ]]; then
    state_json=$(python3 - "$installed_ver" << 'PYEOF'
import json, os, sys

installed = sys.argv[1].strip() if len(sys.argv) > 1 else ""
paths = [
    os.path.expanduser("~/.local/share/hyprconf/welcome-app.json"),
    os.path.expanduser("~/.hyprconf/hypr/welcome-app.json"),
]
data = {}
for p in paths:
    if os.path.isfile(p):
        try:
            with open(p, "r", encoding="utf-8") as f:
                loaded = json.load(f)
            if isinstance(loaded, dict):
                data = loaded
                break
        except Exception:
            pass

show_startup = data.get("show_on_startup", True) is not False
prompt_update = data.get("prompt_on_update", True) is not False
last_seen = str(data.get("last_seen_version") or "").strip()

if show_startup:
    print("START")
elif prompt_update and installed and installed != last_seen:
    print("UPDATE")
else:
    print("SKIP")
PYEOF
)
    case "$state_json" in
        START)
            shift
            ;;
        UPDATE)
            shift
            start_page="1"
            after_update=true
            if command -v notify-send &>/dev/null; then
                notify-send -a "Hyprconf" "Hyprconf Updated (${installed_ver})" \
                    "Opening What's New & added keybinds guide." 2>/dev/null || true
            fi
            ;;
        *)
            exit 0
            ;;
    esac
fi

while [[ $# -gt 0 ]]; do
    case "$1" in
        --whats-new|--whatsnew)
            start_page="1"
            shift
            ;;
        --shortcuts|--keybinds)
            start_page="2"
            shift
            ;;
        --apps)
            start_page="3"
            shift
            ;;
        --after-update)
            after_update=true
            shift
            ;;
        *)
            break
            ;;
    esac
done

# Auto-link ~/.config/quickshell if missing
if [[ ! -e "$HOME/.config/quickshell" && -d "$HOME/.hyprconf/quickshell" ]]; then
    mkdir -p "$HOME/.config"
    ln -sfn "$HOME/.hyprconf/quickshell" "$HOME/.config/quickshell"
fi

# Single instance check
if pgrep -u "${UID:-$(id -u)}" -f "qs -c welcome" >/dev/null 2>&1; then
    qs ipc -c welcome call welcome raise 2>/dev/null || true
    case "$start_page" in
        1) qs ipc -c welcome call welcome openWhatsNew 2>/dev/null && exit 0 ;;
        2) qs ipc -c welcome call welcome openShortcuts 2>/dev/null && exit 0 ;;
        3) qs ipc -c welcome call welcome openApps 2>/dev/null && exit 0 ;;
        *) exit 0 ;;
    esac
fi

pkill -u "${UID:-$(id -u)}" -f "qs -c welcome" 2>/dev/null || true
sleep 0.05
[[ -n "$start_page" ]] && export QS_WELCOME_PAGE="$start_page"
[[ "$after_update" == "true" ]] && export QS_WELCOME_UPDATE_NOTICE="1"
exec qs -c welcome "$@"
