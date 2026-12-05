#!/usr/bin/env bash
# ==============================================================================
# ide.sh — Detect and launch installed IDE(s)
# - If one IDE is found, launch it directly.
# - If multiple are found, toggle the native Quickshell IDE launcher (qs -c ide).
# - Bound to Super + C / CTRL + C in Hyprland.
# ==============================================================================

set -eo pipefail

export QS_NO_RELOAD_POPUP=1

scripts_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
py_dir="$(cd "$scripts_dir/../py" && pwd)"
[[ -f "$scripts_dir/colors.sh" ]] && source "$scripts_dir/colors.sh"

primary="${primary:-#ac67e4}"
secondary="${secondary:-#d65cd1}"
surface="${surface:-#201628}"
foreground="${foreground:-#f2f2f3}"

# Detached launcher that cleanly invokes full Exec strings (e.g. env "QT_QPA_PLATFORM=..." cmd)
launch_app() {
    local exec_str="$1"
    shift || true

    local full_cmd="$exec_str"
    if [[ $# -gt 0 ]]; then
        for arg in "$@"; do
            full_cmd="$full_cmd $(printf '%q' "$arg")"
        done
    fi

    if command -v hyprctl &>/dev/null && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        local escaped_cmd="${full_cmd//\\/\\\\}"
        escaped_cmd="${escaped_cmd//\"/\\\"}"
        hyprctl dispatch "hl.dsp.exec_cmd(\"$escaped_cmd\")" >/dev/null 2>&1
        return $?
    fi

    if command -v systemd-run &>/dev/null; then
        systemd-run --user --slice=app.slice sh -c "$full_cmd" >/dev/null 2>&1
        return $?
    fi

    nohup sh -c "$full_cmd" >/dev/null 2>&1 &
}

record_usage() {
    local ide_id="$1"
    [[ -n "$ide_id" && -f "$py_dir/ide-scan.py" ]] && python3 "$py_dir/ide-scan.py" --record "$ide_id" >/dev/null 2>&1 || true
}

# Handle direct launch mode from Quickshell UI:
# ide.sh --launch <ide_id> <ide_name> <exec_cmd> [target_path]
if [[ "${1:-}" == "--launch" ]]; then
    shift
    ide_id="${1:-}"
    ide_name="${2:-IDE}"
    exec_cmd="${3:-}"
    shift 3 || true
    [[ -z "$exec_cmd" ]] && exit 1

    icon_hint="${exec_cmd##* }"
    icon_hint="${icon_hint##*/}"
    [[ -z "$icon_hint" ]] && icon_hint="$ide_id"

    record_usage "$ide_id"
    if command -v notify-send &>/dev/null; then
        notify-send -i "$icon_hint" "Opening IDE" "Starting $ide_name..." 2>/dev/null || true
    fi
    launch_app "$exec_cmd" "$@"
    exit 0
fi

# Optional mode flags
is_interactive=false
force_pick=false
while [[ $# -gt 0 ]]; do
    case "$1" in
        --interactive)
            is_interactive=true
            shift
            ;;
        --pick|--chooser)
            force_pick=true
            shift
            ;;
        *)
            break
            ;;
    esac
done

# Toggle native Quickshell IDE launcher if already open
uid="${UID:-$(id -u)}"
ide_qs_re='(^|/)(qs|quickshell)\s+(-c\s+ide|-p\s+.*quickshell/ide)'
if pgrep -u "$uid" -f "$ide_qs_re" >/dev/null 2>&1; then
    qs ipc -c ide call ide close 2>/dev/null || pkill -u "$uid" -f "$ide_qs_re" 2>/dev/null || true
    exit 0
fi

# Supported IDE definitions: "id:Display Name:binary1,binary2,..."
IDE_DEFS=(
    "vscode:VS Code:code,code-insiders,code-oss"
    "vscodium:VSCodium:codium,vscodium"
    "antigravity:Antigravity:antigravity-ide,antigravity"
    "cursor:Cursor:cursor"
    "zed:Zed:zed,zed-editor,zedit"
    "windsurf:Windsurf:windsurf"
    "sublime:Sublime Text:subl,sublime_text"
    "idea:IntelliJ IDEA:idea"
    "pycharm:PyCharm:pycharm"
    "webstorm:WebStorm:webstorm"
    "clion:CLion:clion"
    "rider:Rider:rider"
    "rustrover:RustRover:rustrover"
    "goland:GoLand:goland"
    "datagrip:DataGrip:datagrip"
    "phpstorm:PhpStorm:phpstorm"
    "android-studio:Android Studio:android-studio"
    "neovide:Neovide:neovide"
)

declare -A NAME_TO_CMD=()
declare -A NAME_TO_ID=()
declare -a INSTALLED_NAMES=()

for entry in "${IDE_DEFS[@]}"; do
    ide_id="${entry%%:*}"
    rest="${entry#*:}"
    name="${rest%%:*}"
    cmds="${rest#*:}"
    IFS="," read -ra cmd_list <<< "$cmds"
    for cmd in "${cmd_list[@]}"; do
        if command -v "$cmd" &>/dev/null; then
            INSTALLED_NAMES+=("$name")
            NAME_TO_CMD["$name"]="$cmd"
            NAME_TO_ID["$name"]="$ide_id"
            break
        fi
    done
done

ide_count="${#INSTALLED_NAMES[@]}"

if [[ "$ide_count" -eq 0 ]]; then
    if command -v notify-send &>/dev/null; then
        notify-send -i dialog-error "No IDE Found" "No supported IDE (VS Code, VSCodium, Antigravity, etc.) was found."
    else
        echo "No supported IDE found." >&2
    fi
    exit 1
fi

if [[ "$ide_count" -eq 1 && "$force_pick" != true ]]; then
    chosen_name="${INSTALLED_NAMES[0]}"
    target_cmd="${NAME_TO_CMD[$chosen_name]}"
    target_id="${NAME_TO_ID[$chosen_name]}"
    record_usage "$target_id"
    if command -v notify-send &>/dev/null; then
        notify-send -i "$target_cmd" "Opening IDE" "Starting $chosen_name..." 2>/dev/null || true
    fi
    launch_app "$target_cmd" "$@"
    exit 0
fi

# Launch native Quickshell IDE launcher when Wayland + qs are available and not forced to CLI
ide_qs_dir="$HOME/.hyprconf/quickshell/ide"
if [[ "$is_interactive" != true && -n "${WAYLAND_DISPLAY:-}" && -d "$ide_qs_dir" ]] && command -v qs &>/dev/null; then
    [[ ! -e "$ide_qs_dir/Theme.qml" ]] && ln -sfn "../Theme.qml" "$ide_qs_dir/Theme.qml"
    [[ ! -e "$ide_qs_dir/colors.json" ]] && ln -sfn "../colors.json" "$ide_qs_dir/colors.json"
    exec qs -c ide
fi

# TTY / non-Wayland fallback
choice=""
if command -v gum &>/dev/null; then
    choice=$(gum choose \
        --header="Select IDE to Launch" \
        --cursor="> " \
        --cursor.foreground="$primary" \
        --item.foreground="$foreground" \
        --selected.foreground="$primary" \
        --height=10 \
        "${INSTALLED_NAMES[@]}") || true
else
    echo "Select an IDE:"
    select c in "${INSTALLED_NAMES[@]}"; do
        choice="$c"
        [[ -n "$choice" ]] && break
    done
fi

if [[ -n "$choice" && -n "${NAME_TO_CMD[$choice]}" ]]; then
    target_cmd="${NAME_TO_CMD[$choice]}"
    target_id="${NAME_TO_ID[$choice]}"
    record_usage "$target_id"
    if command -v notify-send &>/dev/null; then
        notify-send -i "$target_cmd" "Opening IDE" "Starting $choice..." 2>/dev/null || true
    fi
    launch_app "$target_cmd" "$@"
fi
