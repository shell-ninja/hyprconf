#!/usr/bin/env bash
# qs-lock.sh — Safely lock screen via Quickshell (single-instance, zero re-entrant loop)

export QS_NO_RELOAD_POPUP=1

uid="${UID:-$(id -u)}"
lock_dir="${XDG_RUNTIME_DIR:-/tmp}"
lock_file="${lock_dir}/qs-lock-${uid}.lock"

# Atomic lock held across exec qs -c lockscreen prevents concurrent launches
# from rapid key presses or hypridle Lock signals.
exec 9>"$lock_file"
if ! flock -n 9; then
    exit 0
fi

# Don't spawn multiple lockscreen instances
if pgrep -u "$uid" -f "(^|/)(qs|quickshell)[[:space:]]+(-c[[:space:]]+lockscreen|-p[[:space:]]+.*quickshell/lockscreen)" >/dev/null 2>&1; then
    exit 0
fi

# Dismiss active island dropdown/power menu asynchronously so lock isn't delayed by IPC
if pgrep -u "$uid" -f "(^|/)(qs|quickshell)[[:space:]]+(-c[[:space:]]+island|-p[[:space:]]+.*quickshell/island)" >/dev/null 2>&1; then
    qs ipc -c island call island close >/dev/null 2>&1 &
fi

# Launch Quickshell Lockscreen directly (WlSessionLock owns ext_session_lock_v1;
# do NOT call loginctl lock-session here or hypridle re-triggers qs-lock.sh).
exec qs -c lockscreen
