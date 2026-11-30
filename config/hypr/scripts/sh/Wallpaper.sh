#!/usr/bin/env bash
# Wallpaper.sh — Set a specific wallpaper or pick a random one, and apply everywhere.

scripts_dir="$HOME/.hyprconf/hypr/scripts"
sh_dir="$scripts_dir/sh"
py_dir="$scripts_dir/py"
cache_dir="$HOME/.hyprconf/hypr/.cache"
wallCache="$cache_dir/.wallpaper"
liveWallCache="$cache_dir/.live_wallpaper"
wallpaper_dir="$HOME/.hyprconf/hypr/Wallpaper"
config_file="$cache_dir/wallpaper_config.json"
if [[ -f "$config_file" ]]; then
    saved_dir=$(grep -oP '"wallpaper_dir"\s*:\s*"\K[^"]+' "$config_file" 2>/dev/null || true)
    if [[ -n "$saved_dir" && -d "$saved_dir" ]]; then
        wallpaper_dir="$saved_dir"
    fi
fi

mkdir -p "$cache_dir"
[[ ! -f "$wallCache" ]] && touch "$wallCache"

# Detect static wallpaper engine
if command -v awww >/dev/null 2>&1; then
    ENGINE="awww"
elif command -v swww >/dev/null 2>&1; then
    ENGINE="swww"
else
    notify-send "Wallpaper Error" "Neither awww nor swww is installed."
    exit 1
fi

# Transition config
FPS=120
TYPE="none"
DURATION=0
BEZIER=".28,.58,.99,.37"
AWWW_PARAMS="--transition-fps $FPS --transition-type none --transition-duration 0"

# Parse arguments
target_wallpaper=""
live_mode=0
color_variant=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --variant|-v)
            color_variant="$2"
            shift 2
            ;;
        --live|live|-l)
            live_mode=1
            shift
            ;;
        --static|static|-s)
            live_mode=0
            shift
            ;;
        --engine|-e)
            if [[ "$2" == "mpvpaper" ]]; then
                live_mode=1
            fi
            shift 2
            ;;
        set)
            target_wallpaper="$2"
            shift 2
            ;;
        restore)
            if [[ -f "$liveWallCache" ]]; then
                live_target=$(cat "$liveWallCache" 2>/dev/null)
                if [[ -n "$live_target" && -f "$live_target" ]]; then
                    target_wallpaper="$live_target"
                    live_mode=1
                fi
            fi
            if [[ -z "$target_wallpaper" ]]; then
                resolved_cur="$(readlink -f "$cache_dir/current_wallpaper.png" 2>/dev/null || true)"
                if [[ -n "$resolved_cur" && -f "$resolved_cur" ]]; then
                    target_wallpaper="$resolved_cur"
                else
                    # Recover Wallhaven or persisted wallpaper if current_wallpaper.png symlink broke
                    recovered_wall="$(python3 "$py_dir/wallhaven-bridge.py" restore --no-apply 2>/dev/null || true)"
                    if [[ -n "$recovered_wall" && -f "$recovered_wall" ]]; then
                        target_wallpaper="$recovered_wall"
                        ln -sfn "$recovered_wall" "$cache_dir/current_wallpaper.png"
                    fi
                fi
            fi
            shift
            ;;
        *)
            if [[ -z "$target_wallpaper" ]]; then
                target_wallpaper="$1"
            fi
            shift
            ;;
    esac
done

# Expand tilde if present
target_wallpaper="${target_wallpaper/#\~/$HOME}"

# If target is a relative path or filename in wallpaper_dir or persistent wallhaven dir, resolve it
if [[ -n "$target_wallpaper" && ! -f "$target_wallpaper" ]]; then
    if [[ -f "$wallpaper_dir/$target_wallpaper" ]]; then
        target_wallpaper="$wallpaper_dir/$target_wallpaper"
    elif [[ -f "$HOME/.local/share/hyprconf/wallhaven/$target_wallpaper" ]]; then
        target_wallpaper="$HOME/.local/share/hyprconf/wallhaven/$target_wallpaper"
    fi
fi

# If no valid target specified, pick a random wallpaper
if [[ -z "$target_wallpaper" || ! -f "$target_wallpaper" ]]; then
    if [[ $live_mode -eq 1 ]]; then
        live_dir=$(grep -oP '"live_dir"\s*:\s*"\K[^"]+' "$config_file" 2>/dev/null || true)
        [[ -z "$live_dir" || ! -d "$live_dir" ]] && live_dir="$HOME/.hyprconf/hypr/Wallpaper/Live"
        [[ ! -d "$live_dir" ]] && live_dir="$wallpaper_dir"
        mapfile -d '' PICS < <(
            find "$live_dir" -maxdepth 1 -type f \
            \( -iname "*.mp4" -o -iname "*.webm" -o -iname "*.mkv" -o -iname "*.gif" \) \
            -print0
        )
    else
        mapfile -d '' PICS < <(
            find "$wallpaper_dir" -maxdepth 1 -type f \
            \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) \
            -print0
        )
    fi

    if [[ ${#PICS[@]} -eq 0 ]]; then
        notify-send "Wallpaper Error" "No wallpapers found in directory"
        exit 1
    fi

    target_wallpaper="${PICS[RANDOM % ${#PICS[@]}]}"
fi

# Detect if target is video/animated format
filename="$(basename "$target_wallpaper")"
ext="${filename##*.}"
ext_lower="$(echo "$ext" | tr '[:upper:]' '[:lower:]')"

if [[ "$ext_lower" =~ ^(mp4|mkv|webm|avi|mov|flv)$ ]]; then
    live_mode=1
elif [[ "$ext_lower" == "gif" && $live_mode -eq 1 ]]; then
    live_mode=1
fi

# Start daemon if not already running
start_daemon() {
    local uid="${UID:-$(id -u)}"
    if ! pgrep -u "$uid" -f '(awww|swww)-daemon' >/dev/null 2>&1; then
        "${ENGINE}-daemon" &>/dev/null &
        disown
        sleep 0.5
    fi
}

if [[ $live_mode -eq 1 ]]; then
    # ── LIVE / VIDEO / MP4 / GIF WALLPAPER VIA MPVPAPER ──────────────────────
    if ! command -v mpvpaper >/dev/null 2>&1; then
        notify-send "Live Wallpaper Error" "mpvpaper is not installed on this system."
        exit 1
    fi

    # 1. Terminate any previous mpvpaper processes or units
    systemctl --user stop mpvpaper 2>/dev/null || true
    pkill -u "${UID:-$(id -u)}" -x mpvpaper 2>/dev/null || true

    # 2. Extract snapshot frame to current_wallpaper.png for system color palettes & fallback
    if [[ "$ext_lower" =~ ^(mp4|mkv|webm|avi|mov|flv)$ ]]; then
        ffmpeg -y -ss 00:00:01 -i "$target_wallpaper" -frames:v 1 -q:v 2 "$cache_dir/current_wallpaper.png" &>/dev/null || \
        ffmpeg -y -i "$target_wallpaper" -frames:v 1 -q:v 2 "$cache_dir/current_wallpaper.png" &>/dev/null
    elif [[ "$ext_lower" == "gif" ]]; then
        ffmpeg -y -i "$target_wallpaper" -frames:v 1 -q:v 2 "$cache_dir/current_wallpaper.png" &>/dev/null || \
        magick "${target_wallpaper}[0]" "$cache_dir/current_wallpaper.png" &>/dev/null
    fi

    # 3. Update cache indicators
    baseName="${filename%.*}"
    echo "$baseName" > "$wallCache"
    echo "$target_wallpaper" > "$liveWallCache"

    # Persist in config JSON
    python3 -c "
import json, os
p = os.path.expanduser('~/.hyprconf/hypr/.cache/wallpaper_config.json')
try:
    d = json.load(open(p)) if os.path.exists(p) else {}
except Exception:
    d = {}
d['mode'] = 'live'
d['live_wallpaper'] = '''$target_wallpaper'''
with open(p, 'w') as f:
    json.dump(d, f, indent=2)
" 2>/dev/null || true

    # 4. Display the static frame in background via awww/swww so underlying layer is clean
    start_daemon
    if [[ -f "$cache_dir/current_wallpaper.png" ]]; then
        ${ENGINE} img "$cache_dir/current_wallpaper.png" $AWWW_PARAMS &>/dev/null || true
    fi

    # 5. Launch mpvpaper via systemd-run or background with auto-pause on occlusion and hardware acceleration
    if command -v systemd-run >/dev/null 2>&1; then
        systemd-run --user --unit=mpvpaper mpvpaper -p -o "no-audio --loop-playlist --hwdec=auto" '*' "$target_wallpaper" &>/dev/null
    else
        nohup mpvpaper -p -o "no-audio --loop-playlist --hwdec=auto" '*' "$target_wallpaper" &>/dev/null &
        disown
    fi

    # 6. Synchronize theme colors and caches
    if [[ -f "$cache_dir/current_wallpaper.png" ]]; then
        "$sh_dir/wallcache.sh" &>/dev/null &
        if [[ -n "$color_variant" ]]; then
            "$py_dir/hypr-colors.py" "$cache_dir/current_wallpaper.png" --variant "$color_variant"
        else
            "$py_dir/hypr-colors.py" "$cache_dir/current_wallpaper.png"
        fi
    fi

    qs ipc -c island call island reloadWallpaper 2>/dev/null || true

else
    # ── STATIC WALLPAPER VIA AWWW / SWWW ─────────────────────────────────────
    # Kill any active mpvpaper instance or systemd unit
    systemctl --user stop mpvpaper 2>/dev/null || true
    pkill -u "${UID:-$(id -u)}" -x mpvpaper 2>/dev/null || true
    rm -f "$liveWallCache"

    # Persist mode + active wallpaper metadata so Wallhaven/custom selections survive reinstalls/updates
    python3 - "$target_wallpaper" << 'PYEOF' 2>/dev/null || true
import json, os, re, sys

target = os.path.realpath(sys.argv[1]) if len(sys.argv) > 1 else ""
bname = os.path.splitext(os.path.basename(target))[0] if target else ""
state_p = os.path.expanduser("~/.local/share/hyprconf/wallpaper_config.json")
cache_p = os.path.expanduser("~/.hyprconf/hypr/.cache/wallpaper_config.json")
p = state_p if os.path.isdir(os.path.dirname(state_p)) else cache_p
try:
    d = json.load(open(p, "r", encoding="utf-8")) if os.path.exists(p) else {}
except Exception:
    d = {}
if not isinstance(d, dict):
    d = {}
d["mode"] = "static"
d["live_wallpaper"] = ""
if target:
    d["last_wallpaper"] = target
    d["last_wallpaper_name"] = bname
    m = re.search(r"wallhaven-([a-z0-9]{5,10})", os.path.basename(target), re.IGNORECASE)
    if m:
        d["wallhaven_id"] = m.group(1).lower()
    else:
        d["wallhaven_id"] = ""
        d["wallhaven_url"] = ""
os.makedirs(os.path.dirname(p), exist_ok=True)
with open(p, "w", encoding="utf-8") as f:
    json.dump(d, f, indent=2)
PYEOF

    start_daemon

    # Check if native Quickshell shader transition (wallfx) is enabled (default: true)
    uid="${UID:-$(id -u)}"
    old_wallpaper=""
    if command -v "${ENGINE}" >/dev/null 2>&1; then
        old_wallpaper="$("${ENGINE}" query 2>/dev/null | sed -n 's/.*currently displaying: image: //p' | head -n1 || true)"
    fi
    if [[ -z "$old_wallpaper" || ! -f "$old_wallpaper" ]]; then
        old_wallpaper="$(realpath -e "$cache_dir/current_wallpaper.png" 2>/dev/null || true)"
    fi

    wallfx_enabled=1
    if [[ -f "$config_file" ]]; then
        sketch_val=$(grep -oP '"sketch_transition"\s*:\s*\K(true|false)' "$config_file" 2>/dev/null || true)
        [[ "$sketch_val" == "false" ]] && wallfx_enabled=0
    fi

    real_old=$(realpath -e "$old_wallpaper" 2>/dev/null || echo "$old_wallpaper")
    realp=$(realpath -e "$target_wallpaper" 2>/dev/null || echo "$target_wallpaper")

    wallfx_played=0
    if [[ $wallfx_enabled -eq 1 && -n "$old_wallpaper" && -f "$old_wallpaper" && "$real_old" != "$realp" ]]; then
        fx_kind=""
        fx_field=""
        fx_line=""

        # Ultra-fast bash cache check (<25ms, zero python overhead)
        if [[ -n "$realp" && -f "$realp" ]]; then
            st=$(stat -c "%s|%Y" "$realp" 2>/dev/null || true)
            key=$(printf '%s' "${realp}|${st}" | sha1sum 2>/dev/null | cut -c1-16 || true)
            base="$HOME/.cache/wallfx/perfil/$key"
            if [[ -f "${base}.json" ]]; then
                if grep -q '"ok":\s*true' "${base}.json" 2>/dev/null && [[ -f "${base}-campo.png" && -f "${base}-linea.png" ]]; then
                    fx_kind="perfil"
                    fx_field="${base}-campo.png"
                    fx_line="${base}-linea.png"
                elif grep -q '"ok":\s*false' "${base}.json" 2>/dev/null; then
                    fx_kind="contagio"
                    spread_k=$((RANDOM % 12))
                    fx_field="$HOME/.cache/wallfx/spread/spread-${spread_k}.png"
                    fx_line="$HOME/.cache/wallfx/spread/spread-${spread_k}-liso.png"
                fi
            fi
        fi

        # Fallback to python3 wallfx.py if uncached or spread pool missing
        if [[ ( -z "$fx_kind" || ! -f "$fx_field" ) && -f "$py_dir/wallfx.py" ]]; then
            read -r fx_kind fx_field fx_line < <(python3 "$py_dir/wallfx.py" elige "$target_wallpaper" 2>/dev/null || true)
        fi

        if [[ -n "$fx_kind" && -n "$fx_field" && -f "$fx_field" ]]; then
            qs_target="island"
            if pgrep -u "$uid" -f '(^|/)(qs|quickshell)\s+(-c\s+bar|-p\s+.*quickshell/bar)' >/dev/null 2>&1; then
                qs_target="bar"
            fi
            res=$(qs ipc -c "$qs_target" call wallfx play "$old_wallpaper" "$target_wallpaper" "$fx_kind" "$fx_field" "${fx_line:-$fx_field}" 2>/dev/null || true)
            if [[ "$res" == "ok" ]]; then
                wallfx_played=1
            else
                other_target=$([[ "$qs_target" == "island" ]] && echo "bar" || echo "island")
                res=$(qs ipc -c "$other_target" call wallfx play "$old_wallpaper" "$target_wallpaper" "$fx_kind" "$fx_field" "${fx_line:-$fx_field}" 2>/dev/null || true)
                [[ "$res" == "ok" ]] && wallfx_played=1
            fi
        fi
    fi

    if [[ $wallfx_played -eq 0 ]]; then
        ${ENGINE} img "$target_wallpaper" $AWWW_PARAMS
    fi

    # Update cache and symlink
    ln -sf "$target_wallpaper" "$cache_dir/current_wallpaper.png"
    baseName="${filename%.*}"
    echo "$baseName" > "$wallCache"

    # Generate thumbnail and quad cache in background
    "$sh_dir/wallcache.sh" &>/dev/null &

    # Synchronize theme colors across Quickshell projects, Hyprland, Kitty & Qt (SYNCHRONOUS)
    if [[ -n "$color_variant" ]]; then
        "$py_dir/hypr-colors.py" "$target_wallpaper" --variant "$color_variant"
    else
        "$py_dir/hypr-colors.py" "$target_wallpaper"
    fi

    # Trigger instant wallpaper reload in running Quickshell Island or Bar
    if pgrep -u "$uid" -f '(^|/)(qs|quickshell)\s+(-c\s+island|-p\s+.*quickshell/island)' >/dev/null 2>&1; then
        qs ipc -c island call island reloadWallpaper >/dev/null 2>&1 || true
    fi
fi
