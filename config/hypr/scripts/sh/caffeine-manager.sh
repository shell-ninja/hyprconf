#!/usr/bin/env bash
# caffeine-manager.sh — Idle Inhibitor Manager Wrapper (Caffeine & hypridle)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PY_MANAGER="$SCRIPT_DIR/../py/caffeine-manager.py"

if [[ ! -x "$PY_MANAGER" ]]; then
    chmod +x "$PY_MANAGER" 2>/dev/null || true
fi

case "${1:-toggle}" in
    "get"|"--get")
        exec python3 "$PY_MANAGER" get
        ;;
    "status")
        exec python3 "$PY_MANAGER" status
        ;;
    "toggle"|"--toggle")
        exec python3 "$PY_MANAGER" toggle
        ;;
    "set")
        exec python3 "$PY_MANAGER" set "${2:-off}" "${3:-}"
        ;;
    "on"|"--on"|"enable")
        exec python3 "$PY_MANAGER" on "${2:-}"
        ;;
    "off"|"--off"|"disable")
        exec python3 "$PY_MANAGER" off
        ;;
    "timer")
        exec python3 "$PY_MANAGER" timer "${2:-30}"
        ;;
    "set-idle-timeouts")
        shift
        exec python3 "$PY_MANAGER" set-idle-timeouts "$@"
        ;;
    "config")
        shift
        exec python3 "$PY_MANAGER" config "$@"
        ;;
    "--daemon")
        exec python3 "$PY_MANAGER" --daemon
        ;;
    *)
        exec python3 "$PY_MANAGER" toggle
        ;;
esac
