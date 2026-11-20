#!/usr/bin/env bash
# Launch Quickshell QML Settings (single instance)
export QS_NO_RELOAD_POPUP=1

# Auto-link ~/.config/quickshell if missing
if [[ ! -e "$HOME/.config/quickshell" && -d "$HOME/.hyprconf/quickshell" ]]; then
    mkdir -p "$HOME/.config"
    ln -sfn "$HOME/.hyprconf/quickshell" "$HOME/.config/quickshell"
fi

# Ensure settings qmldir includes DockSection, KeybindsSection, BarSection, and UpdateSection
settings_dir="$HOME/.hyprconf/quickshell/settings"
if [[ -f "$settings_dir/qmldir" ]]; then
    if ! grep -q "DockSection" "$settings_dir/qmldir"; then
        echo "DockSection 1.0 DockSection.qml" >> "$settings_dir/qmldir"
    fi
    if ! grep -q "KeybindsSection" "$settings_dir/qmldir"; then
        echo "KeybindsSection 1.0 KeybindsSection.qml" >> "$settings_dir/qmldir"
    fi
    if ! grep -q "BarSection" "$settings_dir/qmldir"; then
        echo "BarSection 1.0 BarSection.qml" >> "$settings_dir/qmldir"
    fi
    if ! grep -q "UpdateSection" "$settings_dir/qmldir"; then
        echo "UpdateSection 1.0 UpdateSection.qml" >> "$settings_dir/qmldir"
    fi
    if ! grep -q "PluginsSection" "$settings_dir/qmldir"; then
        echo "PluginsSection 1.0 PluginsSection.qml" >> "$settings_dir/qmldir"
    fi
fi

if [ "$1" = "--updates" ] || [ "$1" = "-u" ] || [ "$1" = "--update" ]; then
    export QS_SETTINGS_SECTION="updates"
    # Try IPC if settings app is already running
    if pgrep -f "qs -c settings" >/dev/null 2>&1; then
        qs ipc -c settings call settings openUpdates 2>/dev/null && exit 0
    fi
    shift
fi

if [ "$1" = "--display" ]; then
    export QS_SETTINGS_SECTION="display"
    # Try IPC if settings app is already running
    if pgrep -f "qs -c settings" >/dev/null 2>&1; then
        qs ipc -c settings call settings openDisplay 2>/dev/null && exit 0
    fi
    shift
fi

if [ "$1" = "--keybinds" ] || [ "$1" = "-k" ]; then
    export QS_SETTINGS_SECTION="keybinds"
    # Try IPC if settings app is already running
    if pgrep -f "qs -c settings" >/dev/null 2>&1; then
        qs ipc -c settings call settings openKeybinds 2>/dev/null && exit 0
    fi
    shift
fi

if [ "$1" = "--island" ] || [ "$1" = "-i" ]; then
    export QS_SETTINGS_SECTION="island"
    # Try IPC if settings app is already running
    if pgrep -f "qs -c settings" >/dev/null 2>&1; then
        qs ipc -c settings call settings openIsland 2>/dev/null && exit 0
    fi
    shift
fi

if [ "$1" = "--widgets" ] || [ "$1" = "-w" ]; then
    export QS_SETTINGS_SECTION="widgets"
    # Try IPC if settings app is already running
    if pgrep -f "qs -c settings" >/dev/null 2>&1; then
        qs ipc -c settings call settings openWidgets 2>/dev/null && exit 0
    fi
    shift
fi

if [ "$1" = "--dock" ] || [ "$1" = "-d" ]; then
    export QS_SETTINGS_SECTION="dock"
    # Try IPC if settings app is already running
    if pgrep -f "qs -c settings" >/dev/null 2>&1; then
        qs ipc -c settings call settings openDock 2>/dev/null && exit 0
    fi
    shift
fi

if [ "$1" = "--bar" ] || [ "$1" = "-b" ]; then
    export QS_SETTINGS_SECTION="bar"
    # Try IPC if settings app is already running
    if pgrep -f "qs -c settings" >/dev/null 2>&1; then
        qs ipc -c settings call settings openBar 2>/dev/null && exit 0
    fi
    shift
fi

if [ "$1" = "--weather" ]; then
    export QS_SETTINGS_SECTION="weather"
    if pgrep -f "qs -c settings" >/dev/null 2>&1; then
        qs ipc -c settings call settings openWeather 2>/dev/null && exit 0
    fi
    shift
fi

if [ "$1" = "--plugins" ] || [ "$1" = "-p" ] || [ "$1" = "--plugin" ]; then
    export QS_SETTINGS_SECTION="plugins"
    if pgrep -f "qs -c settings" >/dev/null 2>&1; then
        qs ipc -c settings call settings openPlugins 2>/dev/null && exit 0
    fi
    shift
fi

pkill -f "qs -c settings" 2>/dev/null
sleep 0.1
exec qs -c settings "$@"
