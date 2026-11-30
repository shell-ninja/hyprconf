#!/usr/bin/env bash

scripts_dir="$HOME/.hyprconf/hypr/scripts"
sh_dir="$scripts_dir/sh"
py_dir="$scripts_dir/py"
wallpaper="$HOME/.hyprconf/hypr/.cache/current_wallpaper.png"
welcome_app="$sh_dir/qs-welcome.sh"

# Transition config
FPS=120
TYPE="none"
DURATION=0
BEZIER=".28,.58,.99,.37"
AWWW_PARAMS="--transition-fps $FPS --transition-type none --transition-duration 0"

if command -v awww &> /dev/null; then
    ENGINE=awww
elif command -v swww &> /dev/null; then
    ENGINE=swww
fi


if [[ -f "$welcome_app" ]]; then
    "$welcome_app" --autostart &
fi

apply_wallpaper_img() {
    local target="$1"
    [[ -n "${ENGINE:-}" && -f "$target" ]] || return 0
    if ! pgrep -u "${UID:-$(id -u)}" -x "${ENGINE}-daemon" >/dev/null 2>&1; then
        "${ENGINE}-daemon" >/dev/null 2>&1 &
    fi
    local i=0
    while (( i < 20 )); do
        "${ENGINE}" query >/dev/null 2>&1 && break
        sleep 0.1
        ((i++))
    done
    "${ENGINE}" img "$target" $AWWW_PARAMS >/dev/null 2>&1 || true
}

if [[ -f "$HOME/.hyprconf/hypr/.cache/.live_wallpaper" ]]; then
    live_wall=$(cat "$HOME/.hyprconf/hypr/.cache/.live_wallpaper" 2>/dev/null)
    if [[ -n "$live_wall" && -f "$live_wall" ]]; then
        "$sh_dir/Wallpaper.sh" --live "$live_wall"
    elif [[ -f "$wallpaper" ]]; then
        apply_wallpaper_img "$wallpaper"
    else
        "$sh_dir/Wallpaper.sh"
    fi
elif [[ -f "$wallpaper" ]]; then
    apply_wallpaper_img "$wallpaper"
else
    "$sh_dir/Wallpaper.sh"
fi

# if openbangla keyboard is installed, the
if [[ -d "/usr/share/openbangla-keyboard" ]]; then
    fcitx5 &> /dev/null
fi


"$sh_dir/notification.sh" sys

# Play system startup sound chime
if [[ -f "$HOME/.hyprconf/hypr/sounds/system-startup.wav" ]]; then
    (pw-play "$HOME/.hyprconf/hypr/sounds/system-startup.wav" >/dev/null 2>&1 || mpv --no-video --really-quiet "$HOME/.hyprconf/hypr/sounds/system-startup.wav" >/dev/null 2>&1) &
fi

# Start clipboard history daemon with cliphist
if command -v wl-paste &>/dev/null && command -v cliphist &>/dev/null; then
    if ! pgrep -u "${UID:-$(id -u)}" -f "cliphist store" >/dev/null 2>&1; then
        nohup wl-paste --watch cliphist store </dev/null &>/dev/null &
        nohup wl-paste --type image --watch cliphist store </dev/null &>/dev/null &
    fi
fi
