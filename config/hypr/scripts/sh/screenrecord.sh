#!/usr/bin/env bash
# ==============================================================================
# screenrecord.sh — Wayland Screen Recorder Manager (wf-recorder / wl-screenrec / gpu-screen-recorder)
# ==============================================================================

set -euo pipefail

CACHE_DIR="$HOME/.local/share/hyprconf/.cache"
STATE_FILE="$CACHE_DIR/recorder_state.json"
PID_FILE="$CACHE_DIR/recorder.pid"
OUT_DIR="${XDG_VIDEOS_DIR:-$HOME/Videos}/Recordings"

mkdir -p "$CACHE_DIR" "$OUT_DIR"

detect_backend() {
    if command -v gpu-screen-recorder >/dev/null 2>&1; then
        echo "gpu-screen-recorder"
    elif command -v wf-recorder >/dev/null 2>&1; then
        echo "wf-recorder"
    elif command -v wl-screenrec >/dev/null 2>&1; then
        echo "wl-screenrec"
    else
        echo "none"
    fi
}

write_state() {
    local recording="$1"
    local started_at="$2"
    local mode="$3"
    local audio="$4"
    local file="$5"
    local backend
    backend="$(detect_backend)"
    python3 - "$STATE_FILE" "$recording" "$started_at" "$mode" "$audio" "$file" "$backend" << 'EOF'
import json, sys
p, rec, ts, mode, aud, fn, bk = sys.argv[1:8]
with open(p, "w") as f:
    json.dump({
        "recording": rec == "true",
        "started_at": int(ts),
        "mode": mode,
        "audio": aud == "true",
        "file": fn,
        "backend": bk
    }, f, indent=2)
EOF
}

is_running() {
    if [[ -f "$PID_FILE" ]]; then
        local pid
        pid=$(cat "$PID_FILE" 2>/dev/null || true)
        if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
            return 0
        fi
    fi
    return 1
}

stop_recording() {
    if [[ -f "$PID_FILE" ]]; then
        local pid
        pid=$(cat "$PID_FILE" 2>/dev/null || true)
        if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
            kill -INT "$pid" 2>/dev/null || true
            for _ in $(seq 1 20); do
                kill -0 "$pid" 2>/dev/null || break
                sleep 0.1
            done
            kill -TERM "$pid" 2>/dev/null || true
        fi
        rm -f "$PID_FILE"
    fi
    pkill -u \"${UID:-$(id -u)}\" -INT -x wf-recorder 2>/dev/null || true
    pkill -u \"${UID:-$(id -u)}\" -INT -x wl-screenrec 2>/dev/null || true
    pkill -u \"${UID:-$(id -u)}\" -INT -x gpu-screen-recorder 2>/dev/null || true

    local last_file=""
    if [[ -f "$STATE_FILE" ]]; then
        last_file=$(python3 -c "import json; print(json.load(open('$STATE_FILE')).get('file',''))" 2>/dev/null || true)
    fi
    write_state "false" "0" "screen" "false" "$last_file"
    notify-send -a "Hyprconf" -t 3000 -i "video-x-generic" "Screen Recording Saved" "${last_file:-Saved to $OUT_DIR}"
}

cmd="${1:---status}"
mode="screen"
with_audio="true"

for arg in "$@"; do
    case "$arg" in
        --area|-a) mode="area" ;;
        --screen|-s) mode="screen" ;;
        --no-audio) with_audio="false" ;;
        --audio) with_audio="true" ;;
    esac
done

case "$cmd" in
    --status)
        if is_running; then
            cat "$STATE_FILE" 2>/dev/null || echo '{"recording":true}'
        else
            write_state "false" "0" "$mode" "$with_audio" ""
            cat "$STATE_FILE"
        fi
        ;;
    --stop)
        stop_recording
        ;;
    --toggle|--start)
        if is_running; then
            stop_recording
            exit 0
        fi
        backend="$(detect_backend)"
        if [[ "$backend" == "none" ]]; then
            write_state "false" "0" "$mode" "$with_audio" ""
            notify-send -a "Hyprconf" -u normal -t 5000 "Screen Recorder" "No Wayland recorder installed. Install 'wf-recorder' or 'gpu-screen-recorder' to record."
            exit 1
        fi

        ts="$(date '+%y%m%d_%H%M%S')"
        out_file="$OUT_DIR/recording_${ts}.mp4"
        geom=""
        if [[ "$mode" == "area" ]]; then
            geom="$(slurp 2>/dev/null || true)"
            if [[ -z "$geom" ]]; then
                exit 0
            fi
        fi

        now_epoch="$(date +%s)"
        write_state "true" "$now_epoch" "$mode" "$with_audio" "$out_file"

        if [[ "$backend" == "wf-recorder" ]]; then
            args=("-f" "$out_file")
            [[ -n "$geom" ]] && args+=("-g" "$geom")
            if [[ "$with_audio" == "true" ]]; then
                def_sink=$(pactl get-default-sink 2>/dev/null || true)
                [[ -n "$def_sink" ]] && args+=("--audio=${def_sink}.monitor")
            fi
            nohup wf-recorder "${args[@]}" >/dev/null 2>&1 &
            echo $! > "$PID_FILE"
        elif [[ "$backend" == "wl-screenrec" ]]; then
            args=("-f" "$out_file")
            [[ -n "$geom" ]] && args+=("-g" "$geom")
            [[ "$with_audio" == "true" ]] && args+=("--audio")
            nohup wl-screenrec "${args[@]}" >/dev/null 2>&1 &
            echo $! > "$PID_FILE"
        elif [[ "$backend" == "gpu-screen-recorder" ]]; then
            mon=$(hyprctl monitors -j | python3 -c "import sys,json; ms=json.load(sys.stdin); print(next((m['name'] for m in ms if m.get('focused')), ms[0]['name']))" 2>/dev/null || echo "screen")
            args=("-w" "$mon" "-f" "60" "-o" "$out_file")
            [[ "$with_audio" == "true" ]] && args+=("-a" "default_output")
            nohup gpu-screen-recorder "${args[@]}" >/dev/null 2>&1 &
            echo $! > "$PID_FILE"
        fi
        notify-send -a "Hyprconf" -t 2000 "Screen Recording Started" "Recording ($backend) → $(basename "$out_file")"
        ;;
esac
