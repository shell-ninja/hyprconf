#!/usr/bin/env bash
# qs-island.sh — Toggle or launch Quickshell Dynamic Island

export QS_NO_RELOAD_POPUP=1

uid="${UID:-$(id -u)}"

wait_for_island_ipc() {
    local method="$1"
    for _ in {1..20}; do
        sleep 0.15
        if qs ipc -c island call island "$method" >/dev/null 2>&1; then
            return 0
        fi
    done
    return 1
}

# Auto-link ~/.config/quickshell if missing
if [[ ! -e "$HOME/.config/quickshell" && -d "$HOME/.hyprconf/quickshell" ]]; then
    mkdir -p "$HOME/.config"
    ln -sfn "$HOME/.hyprconf/quickshell" "$HOME/.config/quickshell"
fi

# Ensure island has valid relative symlinks to launcher styles
island_dir="$HOME/.hyprconf/quickshell/island"
launcher_dir="$HOME/.hyprconf/quickshell/launcher"
if [[ -d "$island_dir" && -d "$launcher_dir" ]]; then
    for style in Style1.qml Style2.qml; do
        target="$island_dir/$style"
        if [[ ! -e "$target" || ( -L "$target" && "$(readlink "$target")" =~ /home/ ) ]]; then
            ln -sfn "../launcher/$style" "$target"
        fi
    done
fi

# Ensure island qmldir includes KeybindsView, WifiNetworkDialog, WeatherPage, IslandBatteryIndicator & IslandMediaIndicators
if [[ -f "$island_dir/qmldir" ]]; then
    if ! grep -q "KeybindsView" "$island_dir/qmldir"; then
        echo "KeybindsView 1.0 KeybindsView.qml" >> "$island_dir/qmldir"
    fi
    if ! grep -q "WifiNetworkDialog" "$island_dir/qmldir"; then
        echo "WifiNetworkDialog 1.0 WifiNetworkDialog.qml" >> "$island_dir/qmldir"
    fi
    if ! grep -q "EthernetNetworkDialog" "$island_dir/qmldir"; then
        echo "EthernetNetworkDialog 1.0 EthernetNetworkDialog.qml" >> "$island_dir/qmldir"
    fi
    if ! grep -q "WeatherPage" "$island_dir/qmldir"; then
        echo "WeatherPage 1.0 WeatherPage.qml" >> "$island_dir/qmldir"
    fi
    if ! grep -q "IslandBatteryIndicator" "$island_dir/qmldir"; then
        echo "IslandBatteryIndicator 1.0 IslandBatteryIndicator.qml" >> "$island_dir/qmldir"
    fi
    if ! grep -q "IslandMediaIndicators" "$island_dir/qmldir"; then
        echo "IslandMediaIndicators 1.0 IslandMediaIndicators.qml" >> "$island_dir/qmldir"
    fi
fi


# Ensure cava config exists for audio visualizer
cache_dir="$HOME/.local/share/hyprconf/.cache"
[[ ! -d "$cache_dir" && -d "$HOME/.hyprconf/hypr/.cache" ]] && cache_dir="$HOME/.hyprconf/hypr/.cache"
cava_conf="$cache_dir/cava-island.conf"
if [[ ! -f "$cava_conf" ]]; then
    mkdir -p "$cache_dir"
    cat << 'EOF' > "$cava_conf"
[general]
bars = 16
framerate = 30
autosens = 1

[input]
method = pulse
source = auto

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100
bar_delimiter = 59
frame_delimiter = 10
EOF
fi

# Handle unconditional stop
if [[ "${1:-}" == "--stop" ]]; then
    qs ipc -c island call island quit 2>/dev/null || true
    pkill -u "$uid" -9 -f '(^|/)(qs|quickshell)\s+(-c\s+island|-p\s+.*quickshell/island)' 2>/dev/null || true
    pkill -u "$uid" -f '(^|/)(qs|quickshell)\s+(-c\s+island|-p\s+.*quickshell/island)' 2>/dev/null || true
    pkill -u "$uid" -9 -f "[a]udio-monitor.py" 2>/dev/null || true
    pkill -u "$uid" -9 -f "[n]etwork-speed.py" 2>/dev/null || true
    pkill -u "$uid" -9 -f "[p]actl subscribe" 2>/dev/null || true
    pkill -u "$uid" -x cava 2>/dev/null || true
    exit 0
fi

bar_cfg="$HOME/.local/share/hyprconf/bar.json"
is_bar_mode=false
if [[ -f "$bar_cfg" ]]; then
    if grep -q '"top_panel":\s*"bar"' "$bar_cfg" 2>/dev/null; then
        is_bar_mode=true
    elif grep -q '"top_panel":\s*"island"' "$bar_cfg" 2>/dev/null; then
        is_bar_mode=false
    fi
elif pgrep -u "$uid" -f "qs -c bar" >/dev/null 2>&1 && ! pgrep -u "$uid" -f "qs -c island" >/dev/null 2>&1; then
    is_bar_mode=true
fi

# Guard against starting or reviving Dynamic Island when user has selected Full Top Bar
if [[ "$is_bar_mode" == "true" ]]; then
    case "${1:-}" in
        --start)
            exec "$HOME/.hyprconf/hypr/scripts/sh/qs-bar.sh" --start
            ;;
        --restart)
            exec "$HOME/.hyprconf/hypr/scripts/sh/qs-bar.sh" --restart
            ;;
        --stop)
            pkill -u "$uid" -f "qs -c island" 2>/dev/null || true
            exit 0
            ;;
        --wallpaper)
            exec "$HOME/.hyprconf/hypr/scripts/sh/qs-wallpaper.sh"
            ;;
        --launcher)
            exec "$HOME/.hyprconf/hypr/scripts/sh/qs-launcher.sh"
            ;;
        --clipboard)
            exec "$HOME/.hyprconf/hypr/scripts/sh/qs-clipboard.sh"
            ;;
        --emoji)
            exec "$HOME/.hyprconf/hypr/scripts/sh/qs-emoji.sh"
            ;;
        --power)
            exec "$HOME/.hyprconf/hypr/scripts/sh/qs-power.sh"
            ;;
        --screenshot)
            exec "$HOME/.hyprconf/hypr/scripts/sh/qs-screenshot.sh"
            ;;
        --launcher-theme|--theme)
            exec "$HOME/.hyprconf/hypr/scripts/sh/qs-launcher-theme.sh"
            ;;
        --keybinds)
            exec "$HOME/.hyprconf/hypr/scripts/sh/qs-keybinds.sh"
            ;;
        --weather)
            if pgrep -u "$uid" -f "qs -c bar" >/dev/null 2>&1; then
                exec qs ipc -c bar call bar toggleWeather
            fi
            exit 0
            ;;
        *)
            # Never start Dynamic Island daemon if user is in bar mode
            exit 0
            ;;
    esac
fi

if [[ "$1" == "--start" ]]; then
    pkill -u "$uid" -9 -f '(^|/)(qs|quickshell)\s+(-c\s+bar|-p\s+.*quickshell/bar)' 2>/dev/null || true
    if ! pgrep -u "$uid" -f "qs -c island" >/dev/null 2>&1; then
        exec qs -c island -d
    fi
    exit 0
fi

if [[ "$1" == "--restart" ]]; then
    pkill -u "$uid" -9 -f '(^|/)(qs|quickshell)\s+(-c\s+bar|-p\s+.*quickshell/bar)' 2>/dev/null || true
    pkill -u "$uid" -9 -f '(^|/)(qs|quickshell)\s+(-c\s+island|-p\s+.*quickshell/island)' 2>/dev/null || true
    pkill -u "$uid" -9 -f "[a]udio-monitor.py" 2>/dev/null || true
    pkill -u "$uid" -9 -f "[n]etwork-speed.py" 2>/dev/null || true
    pkill -u "$uid" -9 -f "[p]actl subscribe" 2>/dev/null || true
    pkill -u "$uid" -x cava 2>/dev/null || true
    sleep 0.25
    exec qs -c island -d
fi

dispatch_island_view() {
    local toggle_method="$1"
    local open_method="${2:-$1}"
    if pgrep -u "$uid" -f '(^|/)(qs|quickshell)\s+(-c\s+island|-p\s+.*quickshell/island)' >/dev/null 2>&1; then
        qs ipc -c island call island "$toggle_method" >/dev/null 2>&1 && exit 0
        wait_for_island_ipc "$open_method" && exit 0
    else
        nohup qs -c island -d </dev/null >/dev/null 2>&1 &
        wait_for_island_ipc "$open_method" && exit 0
    fi
    exit 1
}

case "${1:-}" in
    --wallpaper)  dispatch_island_view openWallpaper openWallpaper ;;
    --spotlight)  dispatch_island_view toggleSpotlight openSpotlight ;;
    --launcher)   dispatch_island_view toggleLauncher openLauncher ;;
    --clipboard)  dispatch_island_view toggleClipboard openClipboard ;;
    --emoji)      dispatch_island_view toggleEmoji openEmoji ;;
    --power)      dispatch_island_view togglePower openPower ;;
    --keybinds)   dispatch_island_view toggleKeybinds openKeybinds ;;
    --media|--downloader) dispatch_island_view toggleMediaDownloader openMediaDownloader ;;
    --weather)    dispatch_island_view openWeather openWeather ;;
esac

if pkill -u "$uid" -f "qs -c island" 2>/dev/null; then
    exit 0
fi

exec qs -c island -d "$@"
