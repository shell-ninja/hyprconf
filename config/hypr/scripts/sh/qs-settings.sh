#!/usr/bin/env bash
# Launch Quickshell QML Settings (fast single-instance & instant focus)
export QS_NO_RELOAD_POPUP=1

# Auto-link ~/.config/quickshell if missing
if [[ ! -e "$HOME/.config/quickshell" && -d "$HOME/.hyprconf/quickshell" ]]; then
    mkdir -p "$HOME/.config"
    ln -sfn "$HOME/.hyprconf/quickshell" "$HOME/.config/quickshell"
fi

focus_settings() {
    hyprctl dispatch 'hl.dsp.focus({ window = "title:Hyprland & Quickshell Settings" })' >/dev/null 2>&1
}

# Fast IPC routing if settings app is already running
if pgrep -u \"${UID:-$(id -u)}\" -f "qs -c settings" >/dev/null 2>&1; then
    case "$1" in
        --updates|-u|--update)
            qs ipc -c settings call settings openUpdates 2>/dev/null
            focus_settings
            exit 0
            ;;
        --display)
            qs ipc -c settings call settings openDisplay 2>/dev/null
            focus_settings
            exit 0
            ;;
        --keybinds|-k)
            qs ipc -c settings call settings openKeybinds 2>/dev/null
            focus_settings
            exit 0
            ;;
        --island|-i)
            qs ipc -c settings call settings openIsland 2>/dev/null
            focus_settings
            exit 0
            ;;
        --widgets|-w)
            qs ipc -c settings call settings openWidgets 2>/dev/null
            focus_settings
            exit 0
            ;;
        --dock|-d)
            qs ipc -c settings call settings openDock 2>/dev/null
            focus_settings
            exit 0
            ;;
        --bar|-b)
            qs ipc -c settings call settings openBar 2>/dev/null
            focus_settings
            exit 0
            ;;
        --weather)
            qs ipc -c settings call settings openWeather 2>/dev/null
            focus_settings
            exit 0
            ;;
        --lockscreen|-l)
            qs ipc -c settings call settings openLockscreen 2>/dev/null
            focus_settings
            exit 0
            ;;
        --plugins|-p|--plugin)
            qs ipc -c settings call settings openPlugins 2>/dev/null
            focus_settings
            exit 0
            ;;
        --fastfetch|-f)
            qs ipc -c settings call settings openFastfetch 2>/dev/null
            focus_settings
            exit 0
            ;;
        *)
            # No specific section requested (e.g. SUPER+S toggle)
            active_title=$(hyprctl activewindow -j 2>/dev/null | grep -o '"title": *"[^"]*"' | head -1 | cut -d'"' -f4)
            if [[ "$active_title" == *"Hyprland & Quickshell Settings"* ]]; then
                # Already focused and active: toggle closed
                pkill -u \"${UID:-$(id -u)}\" -f "qs -c settings" 2>/dev/null
                exit 0
            else
                # Already running but in background or unfocused: focus instantly (<5ms)
                focus_settings
                exit 0
            fi
            ;;
    esac
fi

# Set section environment variable for initial cold boot
case "$1" in
    --updates|-u|--update)
        export QS_SETTINGS_SECTION="updates"
        shift
        ;;
    --display)
        export QS_SETTINGS_SECTION="display"
        shift
        ;;
    --keybinds|-k)
        export QS_SETTINGS_SECTION="keybinds"
        shift
        ;;
    --island|-i)
        export QS_SETTINGS_SECTION="island"
        shift
        ;;
    --widgets|-w)
        export QS_SETTINGS_SECTION="widgets"
        shift
        ;;
    --dock|-d)
        export QS_SETTINGS_SECTION="dock"
        shift
        ;;
    --bar|-b)
        export QS_SETTINGS_SECTION="bar"
        shift
        ;;
    --weather)
        export QS_SETTINGS_SECTION="weather"
        shift
        ;;
    --lockscreen|-l)
        export QS_SETTINGS_SECTION="lockscreen"
        shift
        ;;
    --plugins|-p|--plugin)
        export QS_SETTINGS_SECTION="plugins"
        shift
        ;;
esac

exec qs -c settings "$@"
