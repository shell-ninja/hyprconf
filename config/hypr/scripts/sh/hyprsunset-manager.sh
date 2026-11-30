#!/usr/bin/env bash
# hyprsunset-manager.sh — Night Light Manager Wrapper (Auto Solar / Manual Schedule / Always On / Off)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PY_MANAGER="$SCRIPT_DIR/../py/nightlight-manager.py"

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
    "solar")
        exec python3 "$PY_MANAGER" solar
        ;;
    "toggle"|"--toggle")
        exec python3 "$PY_MANAGER" toggle
        ;;
    "set")
        exec python3 "$PY_MANAGER" set "${2:-toggle}"
        ;;
    "config")
        shift
        exec python3 "$PY_MANAGER" config "$@"
        ;;
    "--daemon")
        exec python3 "$PY_MANAGER" --daemon
        ;;
    "on"|"--on")
        exec python3 "$PY_MANAGER" set on
        ;;
    "off"|"--off")
        exec python3 "$PY_MANAGER" set off
        ;;
    "auto"|"--auto"|"scheduled")
        exec python3 "$PY_MANAGER" set auto
        ;;
    "manual"|"--manual")
        exec python3 "$PY_MANAGER" set manual
        ;;
    *)
        exec python3 "$PY_MANAGER" toggle
        ;;
esac
