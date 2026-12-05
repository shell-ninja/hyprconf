#!/usr/bin/env bash

# Advanced Hyprland Installation Script by
# Shell Ninja ( https://github.com/shell-ninja )

# Color definitions (Obsidian Glass Theme)
cyan="\e[38;2;0;229;255m"       # #00e5ff Neon Cyan (Primary Accent)
sky="\e[38;2;56;189;248m"        # #38bdf8 Sky Blue (Subtle Glass Rim)
green="\e[38;2;52;211;153m"      # #34d399 Emerald Green (Success)
red="\e[38;2;248;113;113m"       # #f87171 Coral Red (Error)
orange="\e[38;2;251;146;60m"     # #fb923c Amber Orange (Prompt / Notice)
muted="\e[38;2;148;163;184m"     # #94a3b8 Slate Muted (Subtext)
white="\e[38;2;248;248;252m"     # #f8f8fc Crisp White (Text)
bold="\e[1m"
end="\e[0m"

# Legacy color mapping
blue="$sky"
yellow="$orange"
magenta="$cyan"

# ─── Command Line Options ──────────────────────────────────────────────
non_interactive=false
for arg in "$@"; do
    case "$arg" in
        -y|--yes|--non-interactive)
            non_interactive=true
            ;;
        -h|--help)
            echo "Hyprconf Setup Script"
            echo "Usage: ./setup.sh [options]"
            echo "Options:"
            echo "  -y, --yes, --non-interactive  Run non-interactively using default choices"
            echo "  -h, --help                    Show this help message"
            exit 0
            ;;
    esac
done

if [[ -n "${DEBIAN_FRONTEND:-}" && "$DEBIAN_FRONTEND" == "noninteractive" ]]; then
    non_interactive=true
fi

# ─── Gum Theme Configuration (Obsidian Glass) ──────────────────────────
export GUM_STYLE_BORDER="rounded"
export GUM_STYLE_BORDER_FOREGROUND="#00e5ff"
export GUM_STYLE_FOREGROUND="#f8f8fc"

# Confirm dialogs
export GUM_CONFIRM_PROMPT_FOREGROUND="#00e5ff"
export GUM_CONFIRM_SELECTED_FOREGROUND="#0a0a0c"
export GUM_CONFIRM_SELECTED_BACKGROUND="#00e5ff"
export GUM_CONFIRM_UNSELECTED_FOREGROUND="#94a3b8"
export GUM_CONFIRM_UNSELECTED_BACKGROUND="#181820"

# Choose menus
export GUM_CHOOSE_CURSOR=" > "
export GUM_CHOOSE_CURSOR_FOREGROUND="#00e5ff"
export GUM_CHOOSE_SELECTED_FOREGROUND="#00e5ff"
export GUM_CHOOSE_HEADER_FOREGROUND="#38bdf8"
export GUM_CHOOSE_ITEM_FOREGROUND="#f8f8fc"

# Text inputs
export GUM_INPUT_PROMPT_FOREGROUND="#00e5ff"
export GUM_INPUT_CURSOR_FOREGROUND="#00e5ff"
export GUM_INPUT_HEADER_FOREGROUND="#38bdf8"
export GUM_INPUT_PLACEHOLDER_FOREGROUND="#64748b"
export GUM_INPUT_WIDTH=60

# Spinners
export GUM_SPIN_SPINNER="dot"
export GUM_SPIN_SPINNER_FOREGROUND="#00e5ff"
export GUM_SPIN_TITLE_FOREGROUND="#f8f8fc"

_ui_char_len() {
    LC_ALL=C.UTF-8 bash -c 'printf "%d" "${#1}"' _ "$1" 2>/dev/null || echo "${#1}"
}

_ui_box_line() {
    local plain="$1"
    local color="${2:-}"
    local char_count pad
    char_count="$(_ui_char_len "$plain")"
    pad=$(( 60 - char_count ))
    (( pad < 0 )) && pad=0
    if [[ -n "$color" ]]; then
        printf "  ${cyan}│${end}  ${color}%s${end}%*s${cyan}│${end}\n" "$plain" "$pad" ""
    else
        printf "  ${cyan}│${end}  %s%*s${cyan}│${end}\n" "$plain" "$pad" ""
    fi
}

if command -v gum &> /dev/null; then
display_text() {
    local ver_tag="v1.0.3"
    [[ -f "$dir/.version" ]] && ver_tag="$(tr -d '[:space:]' < "$dir/.version")"
    local l1='   __ __                            ___ '
    local l2='  / // /_ _____  ___________  ___  / _/ '
    local l3=' / _  / // / _ \/ __/ __/ _ \/ _ \/ _/  '
    local l4='/_//_/\_, / .__/_/  \__/\___/_//_/_/    '
    local l5='     /___/_/                            '
    gum style \
        --border rounded \
        --border-foreground "#00e5ff" \
        --foreground "#00e5ff" \
        --align center \
        --width 64 \
        --margin "1" \
        --padding "1 2" \
        "$l1" "$l2" "$l3" "$l4" "$l5" "" "HYPRCONF STUDIO  •  Pure Quickshell Wayland  •  ${ver_tag}"
}
else
display_text() {
    local ver_tag="v1.0.3"
    [[ -f "$dir/.version" ]] && ver_tag="$(tr -d '[:space:]' < "$dir/.version")"
    local l1='          __ __                            ___ '
    local l2='         / // /_ _____  ___________  ___  / _/ '
    local l3='        / _  / // / _ \/ __/ __/ _ \/ _ \/ _/  '
    local l4='       /_//_/\_, / .__/_/  \__/\___/_//_/_/    '
    local l5='            /___/_/                            '
    local sub="  HYPRCONF STUDIO  •  Pure Quickshell Wayland  •  ${ver_tag}"
    local sub_pad=$(( 60 - $(_ui_char_len "$sub") ))
    (( sub_pad < 0 )) && sub_pad=0
    printf "\n"
    printf "  ${cyan}╭──────────────────────────────────────────────────────────────╮${end}\n"
    _ui_box_line ""
    _ui_box_line "$l1" "$sky"
    _ui_box_line "$l2" "$sky"
    _ui_box_line "$l3" "$sky"
    _ui_box_line "$l4" "$sky"
    _ui_box_line "$l5" "$sky"
    _ui_box_line ""
    printf "  ${cyan}│${end}    ${white}${bold}%s${end}  ${muted}•  Pure Quickshell Wayland  •  %s${end}%*s${cyan}│${end}\n" \
        "HYPRCONF STUDIO" "$ver_tag" "$sub_pad" ""
    printf "  ${cyan}╰──────────────────────────────────────────────────────────────╯${end}\n\n"
}
fi

###------ Startup & Progress Helpers ------###

dir="$(dirname "$(realpath "$0")")"
log_dir="$dir/Logs"
log="$log_dir/dotfiles.log"
mkdir -p "$log_dir"
touch "$log"

log_msg() {
    local text="$1"
    local clean_text
    clean_text="$(echo -e "$text" | sed -E 's/\x1B\[[0-9;]*[a-zA-Z]//g')"
    printf "[%s] %s\n" "$(date +'%Y-%m-%d %H:%M:%S')" "$clean_text" >> "$log"
}

step_num=0
current_step_label=""
step_active=false
step_started_at=0

is_interactive_tty() {
    [[ -t 1 && -z "${HYPRCONF_TUI:-}" && "$non_interactive" != "true" ]]
}

step_start() {
    local label="$1"
    step_num=$((step_num + 1))
    current_step_label="$label"
    step_active=true
    step_started_at=$(date +%s)
    log_msg "[$(printf '%02d' "$step_num")] $label..."
    if is_interactive_tty; then
        printf "  ${cyan}◈ [%02d]${end} ${sky}▸${end} ${white}%s${end} ${muted}...${end}" "$step_num" "$label"
    else
        printf "  ◈ [%02d] ▸ %s...\n" "$step_num" "$label"
    fi
}

step_done() {
    local mark="${1:-✓}"
    [[ "$step_active" == "true" ]] || return 0
    step_active=false
    local elapsed=$(( $(date +%s) - step_started_at ))
    local dur_tag=""
    [[ $elapsed -ge 1 ]] && dur_tag=" (${elapsed}s)"
    log_msg "[$(printf '%02d' "$step_num")] $current_step_label [DONE$dur_tag]"
    if is_interactive_tty; then
        printf "\r\033[K  ${green}%s [%02d]${end} ${muted}│${end} ${white}%s${end} ${green}[ DONE%s ]${end}\n" "$mark" "$step_num" "$current_step_label" "$dur_tag"
    else
        printf "  %s [%02d] │ %s [ DONE%s ]\n" "$mark" "$step_num" "$current_step_label" "$dur_tag"
    fi
}

step_fail() {
    local mark="${1:-✗}"
    [[ "$step_active" == "true" ]] || return 0
    step_active=false
    log_msg "[$(printf '%02d' "$step_num")] $current_step_label [FAILED]"
    if is_interactive_tty; then
        printf "\r\033[K  ${red}%s [%02d]${end} ${muted}│${end} ${white}%s${end} ${red}[ FAILED ]${end}\n" "$mark" "$step_num" "$current_step_label"
    else
        printf "  %s [%02d] │ %s [ FAILED ]\n" "$mark" "$step_num" "$current_step_label"
    fi
}

sudo_keepalive_pid=""
cleanup_sudo_keepalive() {
    if [[ -n "$sudo_keepalive_pid" ]]; then
        kill "$sudo_keepalive_pid" 2>/dev/null || true
        sudo_keepalive_pid=""
    fi
}

trap 'cleanup_sudo_keepalive' EXIT
trap 'cleanup_sudo_keepalive; if [[ "$step_active" == "true" ]]; then step_fail "✗"; fi; exit 130' INT TERM

# Keep detailed diagnostic messages in log; show only errors or fallback ask prompts on terminal
msg() {
    local actn=$1
    local text=$2

    log_msg "[$actn] $text"
    case $actn in
        ask) printf "  ${orange}◇${end} ${white}%s${end}\n" "$text" ;;
        att) printf "  ${cyan}◈${end} ${sky}%s${end}\n" "$text" ;;
        err)
            if [[ "$step_active" == "true" ]]; then
                step_fail "✗"
            fi
            printf "  ${red}✕ Error:${end} %s\n" "$text" >&2
            ;;
    esac
}

# Directories ----------------------------
hypr_dir="$HOME/.hyprconf/hypr"
scripts_dir="$hypr_dir/scripts"
fonts_dir="$HOME/.local/share/fonts"
applications_dir="$HOME/.local/share/applications"

mkdir -p ~/.config
dirs=(
    btop
    fish
    gtk-3.0
    gtk-4.0
    hypr
    kitty
    Kvantum
    menus
    quickshell
    nvim
    nwg-look
    pypr
    qt5ct
    qt6ct
    satty
    starship
    systemd
    xfce4
    xsettingsd
    dolphinrc
    kwalletmanagerrc
    kwalletrc
)

# Paths for temporary backup
backup_dir="$HOME/.temp-back"
wallpapers_backup="$backup_dir/Wallpaper"
hypr_cache_backup="$backup_dir/.cache"

# Find pre-existing hypr directory (could be ~/.hyprconf/hypr or ~/.config/hypr)
wallpapers="$HOME/.hyprconf/hypr/Wallpaper"
[[ ! -d "$wallpapers" && -d "$HOME/.config/hypr/Wallpaper" ]] && wallpapers="$HOME/.config/hypr/Wallpaper"

hypr_cache="$HOME/.hyprconf/hypr/.cache"
[[ ! -d "$hypr_cache" && -d "$HOME/.config/hypr/.cache" ]] && hypr_cache="$HOME/.config/hypr/.cache"

user_state_dir="$HOME/.local/share/hyprconf"

# Track whether user already has custom configurations prior to installation
had_existing_lockscreen_json=false
had_existing_island_json=false
had_existing_launcher_json=false
had_existing_wallpaper=false
had_hypr_cache=false

[[ -f "$user_state_dir/lockscreen.json" ]] && had_existing_lockscreen_json=true
[[ -f "$user_state_dir/island.json" ]] && had_existing_island_json=true
[[ -f "$user_state_dir/launcher.json" ]] && had_existing_launcher_json=true

for base_dir in "$HOME/.hyprconf" "$HOME/.config"; do
    [[ -d "$base_dir" ]] || continue
    [[ -f "$base_dir/quickshell/lockscreen.json" && ! -L "$base_dir/quickshell/lockscreen.json" ]] && had_existing_lockscreen_json=true
    [[ -f "$base_dir/quickshell/island/config.json" && ! -L "$base_dir/quickshell/island/config.json" ]] && had_existing_island_json=true
    [[ -f "$base_dir/quickshell/launcher/config.json" && ! -L "$base_dir/quickshell/launcher/config.json" ]] && had_existing_launcher_json=true
done

for check_cache in "$user_state_dir/.cache" "$HOME/.hyprconf/hypr/.cache" "$HOME/.config/hypr/.cache"; do
    if [[ -d "$check_cache" && ( -e "$check_cache/current_wallpaper.png" || -f "$check_cache/.wallpaper" || ( -d "$check_cache" && ! -L "$check_cache" ) ) ]]; then
        had_hypr_cache=true
        break
    fi
done

if [[ "$had_hypr_cache" == "true" ]]; then
    had_existing_wallpaper=true
fi
if [[ -e "$user_state_dir/.cache/current_wallpaper.png" || -f "$user_state_dir/.cache/.wallpaper" ]]; then
    had_existing_wallpaper=true
    had_hypr_cache=true
fi

# ─── Collect All Required User Inputs Upfront ────────────────────────────
backup_wallpapers_action="n"
prompted_weather_city=""
prompted_weather_country=""
prompted_island_style="prism_blade"
prompted_launcher_style="style-2"

prompt_backup_wallpapers() {
    [[ "$non_interactive" == "true" ]] && return 0
    [[ -d "$wallpapers" ]] || return 0
    if command -v gum &> /dev/null; then
        if gum confirm "Back up your existing wallpaper directory before installation?" \
            --affirmative "Yes, back it up" \
            --negative "No, skip backup"; then
            backup_wallpapers_action="y"
        fi
    elif [[ -t 0 ]]; then
        msg ask "Back up your existing wallpaper directory before installation? [y/N]"
        read -r -p "$(echo -e '\e[38;2;0;229;255mSelect: \e[0m')" choice
        if [[ "$choice" =~ ^[Yy]$ ]]; then
            backup_wallpapers_action="y"
        fi
    fi
}

# Detect root-requiring tasks before starting progress output
env_updates=""
if [[ -d "/usr/share/openbangla-keyboard" ]]; then
    grep -q "GTK_IM_MODULE=fcitx" /etc/environment 2>/dev/null || env_updates+="GTK_IM_MODULE=fcitx\n"
    grep -q "QT_IM_MODULE=fcitx" /etc/environment 2>/dev/null || env_updates+="QT_IM_MODULE=fcitx\n"
    grep -q "XMODIFIERS=@im=fcitx" /etc/environment 2>/dev/null || env_updates+="XMODIFIERS=@im=fcitx\n"
fi

extras_src=""
[[ -d "$dir/extras" ]] && extras_src="$dir/extras"
[[ -z "$extras_src" && -d "$HOME/.hyprconf/extras" ]] && extras_src="$HOME/.hyprconf/extras"

wayland_session_dir="/usr/share/wayland-sessions"
needs_wayland_session_update() {
    [[ -n "$extras_src" && -f "$extras_src/hyprland.desktop" ]] || return 1
    [[ ! -d "$wayland_session_dir" || ! -f "$wayland_session_dir/hyprland.desktop" ]] && return 0
    ! cmp -s "$extras_src/hyprland.desktop" "$wayland_session_dir/hyprland.desktop" 2>/dev/null
}

ensure_sudo_session() {
    [[ "$non_interactive" == "true" ]] && return 1
    [[ -t 0 && -z "${HYPRCONF_TUI:-}" ]] || return 1
    command -v sudo &> /dev/null || return 1
    if sudo -n true 2>/dev/null; then
        return 0
    fi
    printf "  ${cyan}◈${end} ${sky}Elevated access required for system configuration:${end}\n"
    if sudo -v; then
        if [[ -z "$sudo_keepalive_pid" ]]; then
            (
                while kill -0 "$$" 2>/dev/null; do
                    sudo -n true 2>/dev/null || exit 0
                    sleep 45
                done
            ) &
            sudo_keepalive_pid=$!
        fi
        return 0
    fi
    return 1
}

needs_sudo=false
[[ -n "$env_updates" ]] && needs_sudo=true
needs_wayland_session_update && needs_sudo=true

if is_interactive_tty; then
    clear && display_text
    printf "\n"
fi

prompt_backup_wallpapers

if [[ "$needs_sudo" == "true" ]]; then
    ensure_sudo_session || log_msg "Sudo authentication unavailable or skipped upfront."
fi

# Clear prompt clutter before running clean numbered progress lines
if is_interactive_tty; then
    clear && display_text
    printf "\n"
fi

log_msg "Setting up the pre-installed Hyprland configuration..."

###------ Execution Steps ------###

mkdir -p "$backup_dir" "$user_state_dir"

# 1. Backup wallpapers (if requested)
if [[ "$backup_wallpapers_action" == "y" && -d "$wallpapers" ]]; then
    step_start "Backing up existing wallpapers"
    mkdir -p "$wallpapers_backup"
    cp -a "$wallpapers/." "$wallpapers_backup/" 2>> "$log" || true
    step_done
fi

[[ -e "$hypr_cache" ]] && cp -r "$hypr_cache" "$backup_dir/" 2>> "$log" || true

# Helper to find existing palette files (prefers newest non-broken regular file)
find_first_existing_file() {
    for p in "$@"; do
        if [[ -f "$p" && ! -L "$p" ]]; then
            echo "$p"
            return 0
        fi
    done
    for p in "$@"; do
        if [[ -f "$p" ]]; then
            echo "$p"
            return 0
        fi
    done
    return 1
}

find_newest_existing_file() {
    local best=""
    for p in "$@"; do
        [[ -f "$p" ]] || continue
        if [[ -z "$best" || "$p" -nt "$best" ]]; then
            best="$p"
        fi
    done
    [[ -n "$best" ]] && echo "$best"
}

colors_backup="$backup_dir/existing_colors"
mkdir -p "$colors_backup"

# Prefer the live generated colors.json over $user_state_dir/colors.json (older installs didn't sync user_state_dir)
existing_colors_json=$(find_newest_existing_file "$HOME/.hyprconf/quickshell/colors.json" "$HOME/.config/quickshell/colors.json" "$user_state_dir/colors.json" || true)
existing_theme_lua=$(find_first_existing_file "$HOME/.hyprconf/hypr/theme.lua" "$HOME/.config/hypr/theme.lua" || true)
existing_colors_sh=$(find_first_existing_file "$HOME/.hyprconf/hypr/scripts/sh/colors.sh" "$HOME/.config/hypr/scripts/sh/colors.sh" || true)
existing_kitty_colors=$(find_first_existing_file "$HOME/.hyprconf/kitty/themes/theme.conf" "$HOME/.config/kitty/themes/theme.conf" "$HOME/.config/kitty/colors-kitty.conf" "$HOME/.hyprconf/kitty/colors-kitty.conf" || true)
existing_qt6ct_colors=$(find_first_existing_file "$HOME/.config/qt6ct/colors/theme.conf" || true)
existing_btop_theme=$(find_first_existing_file "$HOME/.config/btop/themes/theme.theme" "$HOME/.hyprconf/btop/themes/theme.theme" || true)

# Detect existing fastfetch configuration
existing_fastfetch_config=""
ff_cache_file="$user_state_dir/.cache/ffconfig.fish"
ff_raw_file="$user_state_dir/.cache/ffconfig"
if [[ -f "$ff_cache_file" ]]; then
    detected_cfg=$(grep -E '^\s*set\s+(-[a-zA-Z]+\s+)*ffconfig\s+' "$ff_cache_file" 2>/dev/null | sed -E 's/.*ffconfig\s+([^#[:space:]]+).*/\1/' | head -n 1)
    detected_cfg="${detected_cfg%\"}"
    detected_cfg="${detected_cfg#\"}"
    detected_cfg="${detected_cfg%\'}"
    detected_cfg="${detected_cfg#\'}"
    [[ -n "$detected_cfg" ]] && existing_fastfetch_config="$detected_cfg"
elif [[ -f "$ff_raw_file" ]]; then
    detected_cfg=$(cat "$ff_raw_file" 2>/dev/null | tr -d '[:space:]')
    [[ -n "$detected_cfg" ]] && existing_fastfetch_config="$detected_cfg"
fi

if [[ -z "$existing_fastfetch_config" ]]; then
    for fish_cfg in "$HOME/.hyprconf/fish/config.fish" "$HOME/.config/fish/config.fish"; do
        if [[ -f "$fish_cfg" ]]; then
            detected_cfg=$(grep -E '^\s*set\s+(-[a-zA-Z]+\s+)*ffconfig\s+' "$fish_cfg" 2>/dev/null | sed -E 's/.*ffconfig\s+([^#[:space:]]+).*/\1/' | head -n 1)
            detected_cfg="${detected_cfg%\"}"
            detected_cfg="${detected_cfg#\"}"
            detected_cfg="${detected_cfg%\'}"
            detected_cfg="${detected_cfg#\'}"
            if [[ -n "$detected_cfg" && "$detected_cfg" != "minimal" && "$detected_cfg" != "\$ffconfig" ]]; then
                existing_fastfetch_config="$detected_cfg"
                break
            fi
        fi
    done
fi

if [[ -z "$existing_fastfetch_config" ]]; then
    for fvar in "$HOME/.hyprconf/fish/fish_variables" "$HOME/.config/fish/fish_variables"; do
        if [[ -f "$fvar" ]]; then
            detected_cfg=$(grep -E '^SETUVAR ffconfig:' "$fvar" 2>/dev/null | sed -E 's/^SETUVAR ffconfig://' | head -n 1)
            detected_cfg=$(printf '%b' "${detected_cfg//\\x/\\x}")
            if [[ -n "$detected_cfg" && "$detected_cfg" != "minimal" ]]; then
                existing_fastfetch_config="$detected_cfg"
                break
            fi
        fi
    done
fi

if [[ -z "$existing_fastfetch_config" && -L "$HOME/.config/fastfetch/config.jsonc" ]]; then
    ff_target=$(readlink -f "$HOME/.config/fastfetch/config.jsonc" 2>/dev/null || true)
    if [[ -n "$ff_target" && -f "$ff_target" ]]; then
        detected_cfg=$(basename "$ff_target" .jsonc)
        if [[ -n "$detected_cfg" && "$detected_cfg" != "minimal" ]]; then
            existing_fastfetch_config="$detected_cfg"
        fi
    fi
fi

# Determine whether any existing user configs/colors/dotfiles need backing up
has_config_backup_work=false
[[ -d "$HOME/.backup_hyprconf-${USER}" ]] && has_config_backup_work=true
[[ "$dir" != "$HOME/.hyprconf" && -d "$HOME/.hyprconf" ]] && has_config_backup_work=true
[[ -n "$existing_colors_json$existing_theme_lua$existing_colors_sh$existing_kitty_colors$existing_qt6ct_colors$existing_btop_theme" ]] && has_config_backup_work=true
[[ -f "$ff_cache_file" || -f "$ff_raw_file" ]] && has_config_backup_work=true
[[ -f "$HOME/.config/fastfetch/config.jsonc" && ! -L "$HOME/.config/fastfetch/config.jsonc" ]] && has_config_backup_work=true
for confs in "${dirs[@]}"; do
    if [[ -e "$HOME/.config/$confs" && ! -L "$HOME/.config/$confs" ]]; then
        has_config_backup_work=true
        break
    fi
done

if [[ "$has_config_backup_work" == "true" ]]; then
    step_start "Backing up existing configurations"

    if [[ -n "$existing_colors_json" ]]; then
        cp -f "$existing_colors_json" "$colors_backup/colors.json" 2>> "$log" || true
        [[ "$existing_colors_json" != "$user_state_dir/colors.json" ]] && cp -f "$existing_colors_json" "$user_state_dir/colors.json" 2>> "$log" || true
    fi
    [[ -n "$existing_theme_lua" ]] && cp "$existing_theme_lua" "$colors_backup/theme.lua" 2>> "$log"
    [[ -n "$existing_colors_sh" ]] && cp "$existing_colors_sh" "$colors_backup/colors.sh" 2>> "$log"
    [[ -n "$existing_kitty_colors" ]] && cp "$existing_kitty_colors" "$colors_backup/colors-kitty.conf" 2>> "$log"
    [[ -n "$existing_qt6ct_colors" ]] && cp "$existing_qt6ct_colors" "$colors_backup/theme.conf" 2>> "$log"
    [[ -n "$existing_btop_theme" ]] && cp "$existing_btop_theme" "$colors_backup/theme.theme" 2>> "$log"

    [[ -f "$ff_cache_file" ]] && cp -f "$ff_cache_file" "$backup_dir/ffconfig.fish" 2>> "$log"
    [[ -f "$ff_raw_file" ]] && cp -f "$ff_raw_file" "$backup_dir/ffconfig" 2>> "$log"
    if [[ -f "$HOME/.config/fastfetch/config.jsonc" && ! -L "$HOME/.config/fastfetch/config.jsonc" ]]; then
        cp -f "$HOME/.config/fastfetch/config.jsonc" "$backup_dir/user_fastfetch_config.jsonc" 2>> "$log"
    fi

    if [[ -d "$HOME/.backup_hyprconf-${USER}" ]]; then
        mkdir -p "$HOME/.archive_hyprconf-${USER}"
        archive_file="$HOME/.archive_hyprconf-${USER}/backup_hyprconf-$(date +%d-%m-%Y_%I-%M-%p)-${USER}.tar.gz"
        tar -czf "$archive_file" -C "$HOME" ".backup_hyprconf-${USER}" &> /dev/null || true
        rm -rf "$HOME/.backup_hyprconf-${USER}"
        log_msg "Archived ~/.backup_hyprconf-${USER} into $archive_file"
    fi

    mkdir -p "$HOME/.backup_hyprconf-${USER}"
    if [[ "$dir" != "$HOME/.hyprconf" && -d "$HOME/.hyprconf" ]]; then
        mv "$HOME/.hyprconf" "$HOME/.backup_hyprconf-${USER}/" 2>> "$log" || true
        log_msg "Moved previous ~/.hyprconf to ~/.backup_hyprconf-${USER}/"
    else
        backed_count=0
        for confs in "${dirs[@]}"; do
            conf_path="$HOME/.config/$confs"
            if [[ -e "$conf_path" && ! -L "$conf_path" ]]; then
                mv "$conf_path" "$HOME/.backup_hyprconf-${USER}/" 2>> "$log" || true
                backed_count=$((backed_count + 1))
            fi
        done
        [[ $backed_count -gt 0 ]] && log_msg "Backed up $backed_count existing configuration directories to ~/.backup_hyprconf-${USER}/"
    fi

    step_done
else
    mkdir -p "$HOME/.backup_hyprconf-${USER}"
fi

# Migrate existing configurations to ~/.local/share/hyprconf if present
migrate_to_state() {
    local src="$1"
    local dest="$2"
    if [[ -e "$src" && ! -f "$dest" ]]; then
        if [[ -L "$src" ]]; then
            local target
            target=$(readlink -f "$src" 2>/dev/null || true)
            if [[ "$target" == "$dest" ]]; then
                return 0
            elif [[ -n "$target" && -f "$target" ]]; then
                cp -f "$target" "$dest"
                return 0
            fi
        fi
        if [[ -f "$src" ]]; then
            cp -f "$src" "$dest"
        fi
    fi
}

migrate_wallpaper_symlink() {
    local src="$1"
    local dest="$2"
    if [[ -L "$src" ]]; then
        local real_target
        real_target=$(readlink -f "$src" 2>/dev/null || true)
        if [[ -n "$real_target" && -f "$real_target" ]]; then
            ln -sfn "$real_target" "$dest"
        else
            local raw_target wh_base
            raw_target=$(readlink "$src" 2>/dev/null || true)
            wh_base=$(basename "$raw_target")
            if [[ -n "$wh_base" && -f "$user_state_dir/wallhaven/$wh_base" ]]; then
                ln -sfn "$user_state_dir/wallhaven/$wh_base" "$dest"
            else
                cp -L "$src" "$dest" 2>/dev/null || cp -a "$src" "$dest" 2>/dev/null || true
            fi
        fi
    elif [[ -f "$src" ]]; then
        cp -a "$src" "$dest"
    fi
}

mkdir -p "$user_state_dir/.cache" "$user_state_dir/wallhaven"

# Preserve downloaded Wallhaven wallpapers inside persistent ~/.local/share/hyprconf/wallhaven
for legacy_wh in \
    "$HOME/.hyprconf/hypr/Wallpaper/wallhaven" \
    "$HOME/.config/hypr/Wallpaper/wallhaven" \
    "$HOME/.backup_hyprconf-${USER}/.hyprconf/hypr/Wallpaper/wallhaven" \
    "$wallpapers_backup/wallhaven"; do
    if [[ -d "$legacy_wh" && ! -L "$legacy_wh" ]]; then
        cp -rn "$legacy_wh/." "$user_state_dir/wallhaven/" 2>/dev/null || true
    fi
done

has_migration_work=false
for base_dir in "$HOME/.hyprconf" "$HOME/.config" "$HOME/.backup_hyprconf-${USER}" "$HOME/.backup_hyprconf-${USER}/.hyprconf"; do
    [[ -d "$base_dir" ]] || continue
    for check_pair in \
        "quickshell/lockscreen.json:lockscreen.json" \
        "quickshell/widgets/widgets.json:widgets.json" \
        "quickshell/island/config.json:island.json" \
        "quickshell/launcher/config.json:launcher.json" \
        "quickshell/dock/dock.json:dock.json" \
        "quickshell/bar/config.json:bar.json" \
        "hypr/configs/monitor.lua:monitor.lua" \
        "hypr/configs/keybinds.lua:keybinds.lua" \
        "hypr/.cache/wallpaper_config.json:wallpaper_config.json" \
        "quickshell/colors.json:colors.json"; do
        src_rel="${check_pair%%:*}"
        dst_name="${check_pair##*:}"
        if [[ -e "$base_dir/$src_rel" && ! -f "$user_state_dir/$dst_name" ]]; then
            has_migration_work=true
            break 2
        fi
    done
done
if [[ "$has_migration_work" != "true" ]]; then
    for cdir in "$HOME/.hyprconf/hypr/.cache" "$HOME/.config/hypr/.cache" "$backup_dir/.cache"; do
        [[ -d "$cdir" && ! -L "$cdir" ]] && has_migration_work=true && break
    done
fi

if [[ "$has_migration_work" == "true" ]]; then
    step_start "Migrating user settings & cache"

    for base_dir in "$HOME/.hyprconf" "$HOME/.config" "$HOME/.backup_hyprconf-${USER}" "$HOME/.backup_hyprconf-${USER}/.hyprconf"; do
        [[ -d "$base_dir" ]] || continue
        migrate_to_state "$base_dir/quickshell/lockscreen.json" "$user_state_dir/lockscreen.json"
        migrate_to_state "$base_dir/quickshell/widgets/widgets.json" "$user_state_dir/widgets.json"
        migrate_to_state "$base_dir/quickshell/island/config.json" "$user_state_dir/island.json"
        migrate_to_state "$base_dir/quickshell/launcher/config.json" "$user_state_dir/launcher.json"
        migrate_to_state "$base_dir/quickshell/dock/dock.json" "$user_state_dir/dock.json"
        migrate_to_state "$base_dir/quickshell/bar/config.json" "$user_state_dir/bar.json"
        migrate_to_state "$base_dir/hypr/configs/monitor.lua" "$user_state_dir/monitor.lua"
        migrate_to_state "$base_dir/hypr/configs/keybinds.lua" "$user_state_dir/keybinds.lua"
        migrate_to_state "$base_dir/hypr/.cache/wallpaper_config.json" "$user_state_dir/wallpaper_config.json"
        migrate_to_state "$base_dir/quickshell/colors.json" "$user_state_dir/colors.json"
    done

    for cdir in "$HOME/.hyprconf/hypr/.cache" "$HOME/.config/hypr/.cache" "$backup_dir/.cache"; do
        if [[ -d "$cdir" && ! -L "$cdir" ]]; then
            for f in "$cdir"/* "$cdir"/.*; do
                [[ -e "$f" || -L "$f" ]] || continue
                cbase=$(basename "$f")
                case "$cbase" in .|..) continue ;; esac
                if [[ "$cbase" == "current_wallpaper.png" ]]; then
                    [[ ! -e "$user_state_dir/.cache/current_wallpaper.png" ]] && migrate_wallpaper_symlink "$f" "$user_state_dir/.cache/current_wallpaper.png"
                elif [[ ! -e "$user_state_dir/.cache/$cbase" ]]; then
                    cp -a "$f" "$user_state_dir/.cache/$cbase" 2>/dev/null || true
                fi
            done
            log_msg "Migrated hypr .cache ($cdir) to $user_state_dir/.cache"
        fi
    done

    step_done
fi

if [[ -e "$user_state_dir/.cache/current_wallpaper.png" || -f "$user_state_dir/.cache/.wallpaper" ]]; then
    had_existing_wallpaper=true
    had_hypr_cache=true
fi

# OpenBangla Keyboard environment configuration
if [[ -n "$env_updates" ]]; then
    openbangla_ok=true
    if ! sudo -n true 2>/dev/null; then
        printf "\n"
        ensure_sudo_session || openbangla_ok=false
    fi
    step_start "Configuring OpenBangla-Keyboard environment"
    if [[ "$openbangla_ok" == "true" ]] && printf "%b" "$env_updates" | sudo -n tee -a /etc/environment > /dev/null 2>> "$log"; then
        step_done
    else
        msg err "Failed to update /etc/environment for OpenBangla-Keyboard"
    fi
fi

# Copy complete configuration tree if installing from external cloned repo
if [[ "$dir" != "$HOME/.hyprconf" ]]; then
    step_start "Installing configuration files"
    mkdir -p "$HOME/.hyprconf"
    install_ok=true
    if [[ -d "$dir/config" ]]; then
        cp -a "$dir/config/." "$HOME/.hyprconf/" 2>> "$log" || install_ok=false
    else
        if command -v rsync &> /dev/null; then
            rsync -a --exclude='.git' --exclude='Logs' "$dir/" "$HOME/.hyprconf/" 2>> "$log" || install_ok=false
        else
            cp -a "$dir/." "$HOME/.hyprconf/" 2>> "$log" || install_ok=false
            rm -rf "$HOME/.hyprconf/.git" "$HOME/.hyprconf/Logs" 2>/dev/null || true
        fi
    fi
    [[ -f "$dir/setup.sh" ]] && cp -f "$dir/setup.sh" "$HOME/.hyprconf/setup.sh" 2>/dev/null || true
    [[ -f "$dir/.version" ]] && cp -f "$dir/.version" "$HOME/.hyprconf/.version" 2>/dev/null || true
    if [[ -d "$dir/extras" ]]; then
        mkdir -p "$HOME/.hyprconf/extras"
        cp -a "$dir/extras/." "$HOME/.hyprconf/extras/" 2>/dev/null || true
    fi
    if [[ -d "$dir/local" ]]; then
        mkdir -p "$HOME/.hyprconf/local"
        cp -a "$dir/local/." "$HOME/.hyprconf/local/" 2>/dev/null || true
    fi
    if [[ "$install_ok" == "true" ]]; then
        step_done
    else
        msg err "Failed copying configuration files from $dir to $HOME/.hyprconf"
    fi
fi

# Restore user color palette and themes if user already had them
if [[ "$had_hypr_cache" == "true" || "$had_existing_wallpaper" == "true" ]]; then
    if [[ -f "$colors_backup/colors.json" || -f "$colors_backup/theme.lua" || -f "$colors_backup/colors.sh" || -f "$colors_backup/colors-kitty.conf" || -f "$colors_backup/theme.conf" || -f "$colors_backup/theme.theme" ]]; then
        step_start "Restoring preserved color palette"
        if [[ -f "$colors_backup/colors.json" ]]; then
            cp -f "$colors_backup/colors.json" "$HOME/.hyprconf/quickshell/colors.json"
            cp -f "$colors_backup/colors.json" "$user_state_dir/colors.json" 2>/dev/null || true
        fi
        [[ -f "$colors_backup/theme.lua" ]] && cp -f "$colors_backup/theme.lua" "$HOME/.hyprconf/hypr/theme.lua"
        [[ -f "$colors_backup/colors.sh" ]] && cp -f "$colors_backup/colors.sh" "$HOME/.hyprconf/hypr/scripts/sh/colors.sh"
        if [[ -f "$colors_backup/colors-kitty.conf" ]]; then
            mkdir -p "$HOME/.config/kitty/themes" "$HOME/.hyprconf/kitty/themes"
            cp -f "$colors_backup/colors-kitty.conf" "$HOME/.hyprconf/kitty/themes/theme.conf"
            cp -f "$colors_backup/colors-kitty.conf" "$HOME/.config/kitty/colors-kitty.conf"
            cp -f "$colors_backup/colors-kitty.conf" "$HOME/.hyprconf/kitty/colors-kitty.conf"
        fi
        if [[ -f "$colors_backup/theme.conf" ]]; then
            mkdir -p "$HOME/.config/qt6ct/colors" "$HOME/.config/qt5ct/colors"
            cp -f "$colors_backup/theme.conf" "$HOME/.config/qt6ct/colors/theme.conf"
            cp -f "$colors_backup/theme.conf" "$HOME/.config/qt5ct/colors/theme.conf"
        fi
        if [[ -f "$colors_backup/theme.theme" ]]; then
            mkdir -p "$HOME/.config/btop/themes"
            cp -f "$colors_backup/theme.theme" "$HOME/.config/btop/themes/theme.theme"
        fi
        step_done
    fi
fi

# Quickshell modules, user state symlinks, and ~/.config linking
step_start "Synchronizing Quickshell modules & state symlinks"

island_dir="$HOME/.hyprconf/quickshell/island"
launcher_dir="$HOME/.hyprconf/quickshell/launcher"
launcher_theme_dir="$HOME/.hyprconf/quickshell/launcher-theme"
settings_dir="$HOME/.hyprconf/quickshell/settings"
widgets_dir="$HOME/.hyprconf/quickshell/widgets"
lockscreen_dir="$HOME/.hyprconf/quickshell/lockscreen"
dock_dir="$HOME/.hyprconf/quickshell/dock"
updater_dir="$HOME/.hyprconf/quickshell/updater"
welcome_dir="$HOME/.hyprconf/quickshell/welcome"
bar_dir="$HOME/.hyprconf/quickshell/bar"
sidebar_dir="$HOME/.hyprconf/quickshell/sidebar"

if [[ -d "$island_dir" && -d "$launcher_dir" ]]; then
    for style in Style1.qml Style2.qml; do
        target="$island_dir/$style"
        if [[ ! -e "$target" || ( -L "$target" && "$(readlink "$target")" =~ /home/ ) ]]; then
            ln -sfn "../launcher/$style" "$target"
        fi
    done
fi

if [[ -d "$settings_dir" && -d "$widgets_dir" ]]; then
    for w in DesktopClock.qml DesktopVisualizer.qml DesktopSystemMonitor.qml DesktopAudioPlayer.qml DesktopWeather.qml; do
        target="$settings_dir/$w"
        if [[ ! -e "$target" || ( -L "$target" && "$(readlink "$target")" =~ /home/ ) ]]; then
            ln -sfn "../widgets/$w" "$target"
        fi
    done
fi
if [[ -d "$settings_dir" && -d "$lockscreen_dir" ]]; then
    for l in LockscreenSystemGraph.qml LockscreenAudioVisualizer.qml; do
        target="$settings_dir/$l"
        if [[ ! -e "$target" || ( -L "$target" && "$(readlink "$target")" =~ /home/ ) ]]; then
            ln -sfn "../lockscreen/$l" "$target"
        fi
    done
fi
if [[ -d "$settings_dir" && -d "$island_dir" ]]; then
    target="$settings_dir/WeatherAtmosphere.qml"
    if [[ ! -e "$target" || ( -L "$target" && "$(readlink "$target")" =~ /home/ ) ]]; then
        ln -sfn "../island/WeatherAtmosphere.qml" "$target"
    fi
fi

if [[ -d "$bar_dir" && -d "$island_dir" ]]; then
    target="$bar_dir/island_mod"
    if [[ ! -e "$target" || ( -L "$target" && "$(readlink "$target")" =~ /home/ ) ]]; then
        ln -sfn "../island" "$target"
    fi
fi

for sub in \
    "$island_dir" "$launcher_dir" "$launcher_theme_dir" "$settings_dir" \
    "$widgets_dir" "$lockscreen_dir" "$dock_dir" "$bar_dir" \
    "$sidebar_dir" "$updater_dir" "$welcome_dir" \
    "$HOME/.hyprconf/quickshell/screenshot" "$HOME/.hyprconf/quickshell/switcher" \
    "$HOME/.hyprconf/quickshell/wallpaper" "$HOME/.hyprconf/quickshell/emoji" \
    "$HOME/.hyprconf/quickshell/ide" "$HOME/.hyprconf/quickshell/keybinds"; do
    [[ -d "$sub" ]] || continue
    [[ ! -e "$sub/Theme.qml" || ( -L "$sub/Theme.qml" && "$(readlink "$sub/Theme.qml")" =~ /home/ ) ]] && ln -sfn "../Theme.qml" "$sub/Theme.qml"
    [[ ! -e "$sub/colors.json" || ( -L "$sub/colors.json" && "$(readlink "$sub/colors.json")" =~ /home/ ) ]] && ln -sfn "../colors.json" "$sub/colors.json"
done

screenshot_dir="$HOME/.hyprconf/quickshell/screenshot"
if [[ -d "$screenshot_dir" && -d "$island_dir" ]]; then
    target="$screenshot_dir/ScreenshotView.qml"
    if [[ ! -e "$target" || ( -L "$target" && "$(readlink "$target")" =~ /home/ ) ]]; then
        ln -sfn "../island/ScreenshotView.qml" "$target"
    fi
    target_fx="$screenshot_dir/effects_mod"
    if [[ ! -e "$target_fx" || ( -L "$target_fx" && "$(readlink "$target_fx")" =~ /home/ ) ]]; then
        ln -sfn "../effects" "$target_fx"
    fi
fi
mkdir -p "$HOME/Pictures/Screenshots"

if [[ -f "$settings_dir/qmldir" ]]; then
    grep -q "DockSection" "$settings_dir/qmldir" || echo "DockSection 1.0 DockSection.qml" >> "$settings_dir/qmldir"
    grep -q "KeybindsSection" "$settings_dir/qmldir" || echo "KeybindsSection 1.0 KeybindsSection.qml" >> "$settings_dir/qmldir"
    grep -q "PluginsSection" "$settings_dir/qmldir" || echo "PluginsSection 1.0 PluginsSection.qml" >> "$settings_dir/qmldir"
    grep -q "ControlCenterSection" "$settings_dir/qmldir" || echo "ControlCenterSection 1.0 ControlCenterSection.qml" >> "$settings_dir/qmldir"
    grep -q "WeatherAtmosphere" "$settings_dir/qmldir" || echo "WeatherAtmosphere 1.0 WeatherAtmosphere.qml" >> "$settings_dir/qmldir"
    grep -q "CanvasPresetsModal" "$settings_dir/qmldir" || echo "CanvasPresetsModal 1.0 CanvasPresetsModal.qml" >> "$settings_dir/qmldir"
    if ! grep -q "FastfetchSection" "$settings_dir/qmldir" && [[ -f "$settings_dir/FastfetchSection.qml" ]]; then
        echo "FastfetchSection 1.0 FastfetchSection.qml" >> "$settings_dir/qmldir"
    fi
    if ! grep -q "BarSection" "$settings_dir/qmldir" && [[ -f "$settings_dir/BarSection.qml" ]]; then
        echo "BarSection 1.0 BarSection.qml" >> "$settings_dir/qmldir"
    fi
    if ! grep -q "UpdateSection" "$settings_dir/qmldir" && [[ -f "$settings_dir/UpdateSection.qml" ]]; then
        echo "UpdateSection 1.0 UpdateSection.qml" >> "$settings_dir/qmldir"
    fi
fi
if [[ -f "$island_dir/qmldir" ]]; then
    grep -q "KeybindsView" "$island_dir/qmldir" || echo "KeybindsView 1.0 KeybindsView.qml" >> "$island_dir/qmldir"
    grep -q "WifiNetworkDialog" "$island_dir/qmldir" || echo "WifiNetworkDialog 1.0 WifiNetworkDialog.qml" >> "$island_dir/qmldir"
    grep -q "EthernetNetworkDialog" "$island_dir/qmldir" || echo "EthernetNetworkDialog 1.0 EthernetNetworkDialog.qml" >> "$island_dir/qmldir"
    grep -q "BluetoothDialog" "$island_dir/qmldir" || echo "BluetoothDialog 1.0 BluetoothDialog.qml" >> "$island_dir/qmldir"
    grep -q "AudioMixerDialog" "$island_dir/qmldir" || echo "AudioMixerDialog 1.0 AudioMixerDialog.qml" >> "$island_dir/qmldir"
    grep -q "NightLightDialog" "$island_dir/qmldir" || echo "NightLightDialog 1.0 NightLightDialog.qml" >> "$island_dir/qmldir"
    grep -q "CaffeineDialog" "$island_dir/qmldir" || echo "CaffeineDialog 1.0 CaffeineDialog.qml" >> "$island_dir/qmldir"
    grep -q "WeatherPage" "$island_dir/qmldir" || echo "WeatherPage 1.0 WeatherPage.qml" >> "$island_dir/qmldir"
    grep -q "WeatherAtmosphere" "$island_dir/qmldir" || echo "WeatherAtmosphere 1.0 WeatherAtmosphere.qml" >> "$island_dir/qmldir"
    grep -q "MediaDownloaderView" "$island_dir/qmldir" || echo "MediaDownloaderView 1.0 MediaDownloaderView.qml" >> "$island_dir/qmldir"
    grep -q "IslandBatteryIndicator" "$island_dir/qmldir" || echo "IslandBatteryIndicator 1.0 IslandBatteryIndicator.qml" >> "$island_dir/qmldir"
    grep -q "IslandMediaIndicators" "$island_dir/qmldir" || echo "IslandMediaIndicators 1.0 IslandMediaIndicators.qml" >> "$island_dir/qmldir"
    grep -q "WallpaperFx" "$island_dir/qmldir" || echo "WallpaperFx 1.0 WallpaperFx.qml" >> "$island_dir/qmldir"
fi

# Ensure Qt6 RHI shader binaries match host Qt6 version (Arch, Fedora, Debian/Ubuntu)
qsb_bin=""
for cand in \
    "$(command -v qsb 2>/dev/null || true)" \
    "$(command -v qsb-qt6 2>/dev/null || true)" \
    "/usr/lib/qt6/bin/qsb" \
    "/usr/lib64/qt6/bin/qsb" \
    "/usr/lib/x86_64-linux-gnu/qt6/bin/qsb" \
    "/usr/lib/aarch64-linux-gnu/qt6/bin/qsb" \
    /usr/lib/*/qt6/bin/qsb; do
    if [[ -n "$cand" && -x "$cand" ]]; then
        qsb_bin="$cand"
        break
    fi
done
if [[ -n "$qsb_bin" ]]; then
    for shaders_dir in "$HOME/.hyprconf/quickshell/island/shaders" "$HOME/.hyprconf/quickshell/effects"; do
        [[ -d "$shaders_dir" ]] || continue
        for s in wallfx.frag wallfx.vert spotlight.frag spotlight.vert; do
            if [[ -f "$shaders_dir/$s" ]]; then
                tmp_qsb="$shaders_dir/${s}.qsb.tmp"
                if "$qsb_bin" --qt6 -o "$tmp_qsb" "$shaders_dir/$s" >> "$log" 2>&1 && [[ -s "$tmp_qsb" ]]; then
                    mv -f "$tmp_qsb" "$shaders_dir/${s}.qsb"
                else
                    rm -f "$tmp_qsb"
                fi
            fi
        done
    done
fi

local_hyprconf=""
[[ -d "$dir/local/share/hyprconf" ]] && local_hyprconf="$dir/local/share/hyprconf"
[[ -z "$local_hyprconf" && -d "$HOME/.hyprconf/local/share/hyprconf" ]] && local_hyprconf="$HOME/.hyprconf/local/share/hyprconf"

if [[ -n "$local_hyprconf" && -d "$local_hyprconf" ]]; then
    for tmpl in "$local_hyprconf"/*; do
        [[ -f "$tmpl" ]] || continue
        base=$(basename "$tmpl")
        [[ -L "$user_state_dir/$base" && ! -e "$user_state_dir/$base" ]] && rm -f "$user_state_dir/$base"
        if [[ ! -e "$user_state_dir/$base" ]]; then
            cp -f "$tmpl" "$user_state_dir/$base"
        fi
    done
    if [[ -d "$local_hyprconf/.cache" ]]; then
        mkdir -p "$user_state_dir/.cache"
        for cf in "$local_hyprconf/.cache"/* "$local_hyprconf/.cache"/.*; do
            [[ -e "$cf" ]] || continue
            cbase=$(basename "$cf")
            case "$cbase" in .|..) continue ;; esac
            [[ -L "$user_state_dir/.cache/$cbase" && ! -e "$user_state_dir/.cache/$cbase" ]] && rm -f "$user_state_dir/.cache/$cbase"
            if [[ ! -e "$user_state_dir/.cache/$cbase" ]]; then
                cp -a "$cf" "$user_state_dir/.cache/$cbase"
            fi
        done
    fi
fi

mkdir -p "$widgets_dir" "$island_dir" "$launcher_dir" "$lockscreen_dir" "$dock_dir" "$updater_dir" "$welcome_dir" "$bar_dir" "$HOME/.hyprconf/hypr/configs"
ln -sfn "$user_state_dir/lockscreen.json" "$HOME/.hyprconf/quickshell/lockscreen.json"
ln -sfn "$user_state_dir/widgets.json" "$widgets_dir/widgets.json"
ln -sfn "$user_state_dir/island.json" "$island_dir/config.json"
ln -sfn "$user_state_dir/launcher.json" "$launcher_dir/config.json"
ln -sfn "$user_state_dir/dock.json" "$dock_dir/dock.json"
ln -sfn "$user_state_dir/bar.json" "$bar_dir/config.json"
if [[ ! -f "$user_state_dir/monitor.lua" ]]; then
    if [[ -f "$HOME/.hyprconf/hypr/configs/monitor.lua" && ! -L "$HOME/.hyprconf/hypr/configs/monitor.lua" ]]; then
        cp -f "$HOME/.hyprconf/hypr/configs/monitor.lua" "$user_state_dir/monitor.lua"
    elif [[ -f "$HOME/.config/hypr/configs/monitor.lua" && ! -L "$HOME/.config/hypr/configs/monitor.lua" ]]; then
        cp -f "$HOME/.config/hypr/configs/monitor.lua" "$user_state_dir/monitor.lua"
    elif [[ -f "$dir/local/share/hyprconf/monitor.lua" ]]; then
        cp -f "$dir/local/share/hyprconf/monitor.lua" "$user_state_dir/monitor.lua"
    fi
fi
ln -sfn "$user_state_dir/monitor.lua" "$HOME/.hyprconf/hypr/configs/monitor.lua"

if [[ ! -f "$user_state_dir/keybinds.lua" ]]; then
    if [[ -f "$HOME/.hyprconf/hypr/configs/keybinds.lua" && ! -L "$HOME/.hyprconf/hypr/configs/keybinds.lua" ]]; then
        cp -f "$HOME/.hyprconf/hypr/configs/keybinds.lua" "$user_state_dir/keybinds.lua"
    elif [[ -f "$HOME/.config/hypr/configs/keybinds.lua" && ! -L "$HOME/.config/hypr/configs/keybinds.lua" ]]; then
        cp -f "$HOME/.config/hypr/configs/keybinds.lua" "$user_state_dir/keybinds.lua"
    elif [[ -f "$HOME/.backup_hyprconf-${USER}/hypr/configs/keybinds.lua" && ! -L "$HOME/.backup_hyprconf-${USER}/hypr/configs/keybinds.lua" ]]; then
        cp -f "$HOME/.backup_hyprconf-${USER}/hypr/configs/keybinds.lua" "$user_state_dir/keybinds.lua"
    elif [[ -f "$HOME/.backup_hyprconf-${USER}/.hyprconf/hypr/configs/keybinds.lua" && ! -L "$HOME/.backup_hyprconf-${USER}/.hyprconf/hypr/configs/keybinds.lua" ]]; then
        cp -f "$HOME/.backup_hyprconf-${USER}/.hyprconf/hypr/configs/keybinds.lua" "$user_state_dir/keybinds.lua"
    elif [[ -n "$local_hyprconf" && -f "$local_hyprconf/keybinds.lua" ]]; then
        cp -f "$local_hyprconf/keybinds.lua" "$user_state_dir/keybinds.lua"
    elif [[ -f "$dir/local/share/hyprconf/keybinds.lua" ]]; then
        cp -f "$dir/local/share/hyprconf/keybinds.lua" "$user_state_dir/keybinds.lua"
    fi
fi
ln -sfn "$user_state_dir/keybinds.lua" "$HOME/.hyprconf/hypr/configs/keybinds.lua"
# Auto-migrate obsolete SUPER + X power-menu bindings from pre-Quickshell installs (Noctalia)
if [[ -f "$user_state_dir/keybinds.lua" ]] && grep -qE 'panel-toggle[[:space:]]+session' "$user_state_dir/keybinds.lua" 2>/dev/null; then
    python3 - "$user_state_dir/keybinds.lua" >> "$log" 2>&1 << 'PY' || true
import re, sys
from pathlib import Path
p = Path(sys.argv[1])
txt = p.read_text(encoding="utf-8")
if 'local qsPower' not in txt:
    txt = re.sub(r'(local\s+sh_dir\s*=[^\n]+\n)', r'\1local qsPower = sh_dir .. "/qs-power.sh"\n', txt, count=1)
new_txt = re.sub(
    r'hl\.bind\([^,\n]*\+\s*X"[^,\n]*,\s*hl\.dsp\.exec_cmd\([^\n]*panel-toggle\s+session[^\n]*\)\)',
    'hl.bind(mainMod .. " + X", hl.dsp.exec_cmd(qsPower))',
    txt,
)
if new_txt != txt:
    p.write_text(new_txt, encoding="utf-8")
PY
fi
ln -sfn "$user_state_dir/welcome-app.json" "$HOME/.hyprconf/hypr/welcome-app.json"

mkdir -p "$user_state_dir/.cache"
rm -rf "$HOME/.hyprconf/hypr/.cache" 2>/dev/null || true
ln -sfn "$user_state_dir/.cache" "$HOME/.hyprconf/hypr/.cache"

# Unify wallpaper_config.json between user state and .cache
if [[ -f "$user_state_dir/.cache/wallpaper_config.json" && ! -L "$user_state_dir/.cache/wallpaper_config.json" ]]; then
    python3 -c "
import json, os
p1 = '$user_state_dir/wallpaper_config.json'
p2 = '$user_state_dir/.cache/wallpaper_config.json'
try:
    d1 = json.load(open(p1)) if os.path.exists(p1) else {}
    d2 = json.load(open(p2)) if os.path.exists(p2) else {}
    d2.update(d1)
    with open(p1, 'w') as f:
        json.dump(d2, f, indent=2)
except Exception:
    pass
" 2>/dev/null || true
    rm -f "$user_state_dir/.cache/wallpaper_config.json"
fi
ln -sfn "$user_state_dir/wallpaper_config.json" "$user_state_dir/.cache/wallpaper_config.json"

if [[ -d "$HOME/.hyprconf/fastfetch" ]]; then
    if [[ ! -d "$HOME/.local/share/fastfetch" ]]; then
        mkdir -p "$HOME/.local/share/fastfetch"
        cp -a "$HOME/.hyprconf/fastfetch/." "$HOME/.local/share/fastfetch/" 2>/dev/null || true
    fi
    rm -rf "$HOME/.hyprconf/fastfetch"
fi

for dotfile in "$HOME/.hyprconf"/*; do
    [[ -e "$dotfile" ]] || continue
    configName=$(basename "$dotfile")
    case "$configName" in
        setup.sh|setup-preview.sh|update.sh|README*|LICENSE*|PACKAGES*|UPDATES*|Logs|*.md|extras|local|fastfetch) continue ;;
    esac
    configPath="$HOME/.config/$configName"
    if [[ -d "$configPath" && ! -L "$configPath" ]]; then
        rm -rf "$configPath"
    fi
    ln -sfn "$dotfile" "$configPath"
done

step_done

# Environment file paths
env_file="$HOME/.hyprconf/hypr/configs/environment.lua"
monitor_file="$HOME/.hyprconf/hypr/configs/monitor.lua"

# Virtual Machine adjustments
if command -v systemd-detect-virt &> /dev/null && systemd-detect-virt --quiet; then
    step_start "Applying Virtual Machine configuration"
    [[ -f "$env_file" ]] && sed -i '/^-- hl\.env("WLR_NO_HARDWARE_CURSORS"/s/^-- //' "$env_file"
    [[ -f "$env_file" ]] && sed -i '/^-- hl\.env("WLR_RENDERER_ALLOW_SOFTWARE"/s/^-- //' "$env_file"
    cat > "$monitor_file" << 'MONITOR_LUA_EOF'
-- Virtual machine monitor
hl.monitor({
    output   = "Virtual-1",
    mode     = "1920x1080@60",
    position = "auto",
    scale    = "auto",
})
MONITOR_LUA_EOF
    step_done
fi

# NVIDIA GPU adjustments
if command -v lspci &> /dev/null && lspci -k | grep -A 2 -E "(VGA|3D)" | grep -iq nvidia; then
    step_start "Configuring NVIDIA GPU environment"
    [[ -f "$env_file" ]] && sed -i '/^-- hl\.env("LIBVA_DRIVER_NAME"/s/^-- //' "$env_file"
    [[ -f "$env_file" ]] && sed -i '/^-- hl\.env("__GLX_VENDOR_LIBRARY_NAME"/s/^-- //' "$env_file"
    [[ -f "$env_file" ]] && sed -i '/^-- hl\.env("GBM_BACKEND"/s/^-- //' "$env_file"
    step_done
fi

# Set permissions for scripts, models, and fish functions
if [[ -d "$scripts_dir" ]]; then
    step_start "Setting executable permissions on scripts"
    chmod +x "$scripts_dir"/* "$scripts_dir/sh"/* "$scripts_dir/py"/* 2>/dev/null || true
    [[ -d "$scripts_dir/models" ]] && chmod 644 "$scripts_dir/models"/* 2>/dev/null || true
    [[ -d "$HOME/.hyprconf/fish/functions" ]] && chmod +x "$HOME/.hyprconf/fish/functions"/* 2>/dev/null || true
    step_done
else
    msg err "Scripts directory not found in $scripts_dir"
fi

# Setup Python virtualenv for wallpaper transitions (wallfx) if missing or incomplete
venv_dir="$HOME/.local/share/hyprconf/venv"
if command -v python3 &>/dev/null; then
    need_venv=false
    if [[ ! -x "$venv_dir/bin/python3" ]]; then
        need_venv=true
    elif ! "$venv_dir/bin/python3" -c "import PIL, cv2, numpy" &>/dev/null; then
        need_venv=true
    elif [[ ! -f "$venv_dir/.ort_checked" ]] && ! "$venv_dir/bin/python3" -c "import onnxruntime" &>/dev/null; then
        need_venv=true
    fi

    if [[ "$need_venv" == "true" ]]; then
        step_start "Setting up Python environment for wallpaper transitions"
        mkdir -p "$(dirname "$venv_dir")"
        if ! python3 -m venv --system-site-packages "$venv_dir" >> "$log" 2>&1; then
            python3 -m venv "$venv_dir" >> "$log" 2>&1 || true
        fi
        if [[ -x "$venv_dir/bin/pip" ]]; then
            "$venv_dir/bin/pip" install --disable-pip-version-check --quiet --upgrade pip >> "$log" 2>&1 || true
            declare -A _py_mods=(
                [pillow]="PIL"
                [numpy]="numpy"
                [opencv-python-headless]="cv2"
                [onnxruntime]="onnxruntime"
            )
            for _pkg in pillow numpy opencv-python-headless onnxruntime; do
                _mod="${_py_mods[$_pkg]}"
                if ! "$venv_dir/bin/python3" -c "import $_mod" &>/dev/null; then
                    "$venv_dir/bin/pip" install --disable-pip-version-check --quiet "$_pkg" >> "$log" 2>&1 || true
                fi
            done
            touch "$venv_dir/.ort_checked" 2>/dev/null || true
        elif [[ ! -x "$venv_dir/bin/python3" ]] || ! "$venv_dir/bin/python3" -c "import PIL, numpy" &>/dev/null; then
            # Avoid leaving an unusable partial venv (e.g., Debian without python3-venv)
            rm -rf "$venv_dir" 2>/dev/null || true
        fi
        step_done
    fi
fi

# Install Fonts
mkdir -p "$fonts_dir"
font_source=""
[[ -d "$dir/extras/fonts" ]] && font_source="$dir/extras/fonts"
[[ -z "$font_source" && -d "$HOME/.hyprconf/extras/fonts" ]] && font_source="$HOME/.hyprconf/extras/fonts"

if [[ -n "$font_source" && ! -f "$fonts_dir/Icomoon-Feather.ttf" ]]; then
    step_start "Installing fonts & refreshing font cache"
    cp -a "$font_source/." "$fonts_dir/" 2>> "$log" || true
    fc-cache -f "$fonts_dir" >> "$log" 2>&1 || true
    step_done
elif [[ -f "$fonts_dir/Icomoon-Feather.ttf" ]]; then
    log_msg "Fonts already installed; skipping."
fi

# Extra files setup (dolphinstaterc, konsole, fastfetch)
local_src=""
[[ -d "$dir/local" ]] && local_src="$dir/local"
[[ -z "$local_src" && -d "$HOME/.hyprconf/local" ]] && local_src="$HOME/.hyprconf/local"

step_start "Configuring Fastfetch & terminal presets"

if [[ -f "$HOME/.local/state/dolphinstaterc" ]]; then
    rm -f "$HOME/.local/state/dolphinstaterc.back" 2>/dev/null || true
    mv -f "$HOME/.local/state/dolphinstaterc" "$HOME/.local/state/dolphinstaterc.back"
fi

if [[ -d "$HOME/.local/share/konsole" ]]; then
    rm -rf "$HOME/.local/share/konsole.back" 2>/dev/null || true
    mv -f "$HOME/.local/share/konsole" "$HOME/.local/share/konsole.back"
fi

mkdir -p "$HOME/.local/state" "$HOME/.local/share"

if [[ -n "$local_src" ]]; then
    [[ -f "$local_src/state/dolphinstaterc" ]] && cp -f "$local_src/state/dolphinstaterc" "$HOME/.local/state/"
    if [[ -d "$local_src/share/konsole" ]]; then
        mkdir -p "$HOME/.local/share/konsole"
        cp -a "$local_src/share/konsole/." "$HOME/.local/share/konsole/"
    fi
    if [[ -d "$local_src/share/fastfetch" ]]; then
        mkdir -p "$HOME/.local/share/fastfetch"
        while IFS= read -r -d '' src_file; do
            rel_path="${src_file#"$local_src/share/fastfetch/"}"
            dest_file="$HOME/.local/share/fastfetch/$rel_path"
            mkdir -p "$(dirname "$dest_file")"
            [[ -L "$dest_file" && ! -e "$dest_file" ]] && rm -f "$dest_file"
            if [[ ! -e "$dest_file" && ! -L "$dest_file" ]]; then
                cp -a "$src_file" "$dest_file"
            fi
        done < <(find "$local_src/share/fastfetch" -type f -print0)
    fi
    if [[ -d "$local_src/share/hyprconf" ]]; then
        mkdir -p "$HOME/.local/share/hyprconf"
        for f in "$local_src/share/hyprconf"/*; do
            [[ -f "$f" ]] || continue
            fname=$(basename "$f")
            [[ -L "$HOME/.local/share/hyprconf/$fname" && ! -e "$HOME/.local/share/hyprconf/$fname" ]] && rm -f "$HOME/.local/share/hyprconf/$fname"
            if [[ ! -e "$HOME/.local/share/hyprconf/$fname" ]]; then
                cp -f "$f" "$HOME/.local/share/hyprconf/$fname"
            fi
        done
        if [[ -d "$local_src/share/hyprconf/.cache" ]]; then
            mkdir -p "$HOME/.local/share/hyprconf/.cache"
            for f in "$local_src/share/hyprconf/.cache"/* "$local_src/share/hyprconf/.cache"/.*; do
                [[ -e "$f" ]] || continue
                fname=$(basename "$f")
                case "$fname" in .|..) continue ;; esac
                [[ -L "$HOME/.local/share/hyprconf/.cache/$fname" && ! -e "$HOME/.local/share/hyprconf/.cache/$fname" ]] && rm -f "$HOME/.local/share/hyprconf/.cache/$fname"
                if [[ ! -e "$HOME/.local/share/hyprconf/.cache/$fname" ]]; then
                    cp -a "$f" "$HOME/.local/share/hyprconf/.cache/$fname"
                fi
            done
        fi
        if [[ -d "$local_src/share/hyprconf/browser-ntp" ]]; then
            while IFS= read -r -d '' src_file; do
                rel_path="${src_file#"$local_src/share/hyprconf/"}"
                dest_file="$HOME/.local/share/hyprconf/$rel_path"
                mkdir -p "$(dirname "$dest_file")"
                [[ -L "$dest_file" && ! -e "$dest_file" ]] && rm -f "$dest_file"
                if [[ ! -e "$dest_file" && ! -L "$dest_file" ]]; then
                    cp -a "$src_file" "$dest_file"
                fi
            done < <(find "$local_src/share/hyprconf/browser-ntp" -type f -print0)
        fi
    fi
fi

if [[ -d "$HOME/.local/share/fastfetch/presets" ]]; then
    [[ -L "$HOME/.config/fastfetch" ]] && rm -f "$HOME/.config/fastfetch"
    mkdir -p "$HOME/.config/fastfetch"
    [[ -L "$HOME/.config/fastfetch/config.jsonc" && ! -e "$HOME/.config/fastfetch/config.jsonc" ]] && rm -f "$HOME/.config/fastfetch/config.jsonc"

    mkdir -p "$user_state_dir/.cache"
    [[ -f "$backup_dir/ffconfig.fish" && ! -f "$user_state_dir/.cache/ffconfig.fish" ]] && cp -f "$backup_dir/ffconfig.fish" "$user_state_dir/.cache/ffconfig.fish"
    [[ -f "$backup_dir/ffconfig" && ! -f "$user_state_dir/.cache/ffconfig" ]] && cp -f "$backup_dir/ffconfig" "$user_state_dir/.cache/ffconfig"

    if [[ -f "$backup_dir/user_fastfetch_config.jsonc" ]]; then
        cp -f "$backup_dir/user_fastfetch_config.jsonc" "$HOME/.config/fastfetch/config.jsonc"
    elif [[ -n "$existing_fastfetch_config" && -f "$HOME/.local/share/fastfetch/presets/${existing_fastfetch_config}.jsonc" ]]; then
        ln -sf "$HOME/.local/share/fastfetch/presets/${existing_fastfetch_config}.jsonc" "$HOME/.config/fastfetch/config.jsonc"
        echo "set -g ffconfig $existing_fastfetch_config" > "$user_state_dir/.cache/ffconfig.fish"
        echo "$existing_fastfetch_config" > "$user_state_dir/.cache/ffconfig"

        if [[ -f "$HOME/.hyprconf/fish/fish_variables" ]]; then
            encoded_ff=$(printf '%s' "$existing_fastfetch_config" | sed 's/-/\\x2d/g')
            if grep -q '^SETUVAR ffconfig:' "$HOME/.hyprconf/fish/fish_variables"; then
                sed -i "s|^SETUVAR ffconfig:.*|SETUVAR ffconfig:$encoded_ff|" "$HOME/.hyprconf/fish/fish_variables"
            else
                echo "SETUVAR ffconfig:$encoded_ff" >> "$HOME/.hyprconf/fish/fish_variables"
            fi
        fi
        if command -v fish &>/dev/null; then
            fish -c "set -U ffconfig $existing_fastfetch_config" &>/dev/null || true
        fi
    elif [[ ! -e "$HOME/.config/fastfetch/config.jsonc" && -f "$HOME/.local/share/fastfetch/presets/minimal.jsonc" ]]; then
        ln -sf "$HOME/.local/share/fastfetch/presets/minimal.jsonc" "$HOME/.config/fastfetch/config.jsonc"
        echo "set -g ffconfig minimal" > "$user_state_dir/.cache/ffconfig.fish"
        echo "minimal" > "$user_state_dir/.cache/ffconfig"
    fi
fi

step_done

# Wayland session & desktop application entries
if [[ -n "$extras_src" ]]; then
    wayland_sudo_ok=false
    if needs_wayland_session_update; then
        if sudo -n true 2>/dev/null; then
            wayland_sudo_ok=true
        elif [[ -t 0 && -z "${HYPRCONF_TUI:-}" ]]; then
            # Run interactive sudo prompt cleanly on its own lines before printing [ N ] progress
            printf "\n  ${cyan}◈${end} ${sky}Elevated access required to install Wayland session entry:${end}\n"
            if sudo sh -c 'mkdir -p "$1" && cp -f "$2" "$1/"' _ "$wayland_session_dir" "$extras_src/hyprland.desktop"; then
                wayland_sudo_ok=done
            fi
        fi
    fi

    step_start "Installing Wayland session & desktop entries"
    if [[ "$wayland_sudo_ok" == "true" ]]; then
        [[ -d "$wayland_session_dir" ]] || sudo -n mkdir -p "$wayland_session_dir" >> "$log" 2>&1 || true
        sudo -n cp -f "$extras_src/hyprland.desktop" "$wayland_session_dir/" >> "$log" 2>&1 || true
    fi

    mkdir -p "$applications_dir"
    desktop_files=("Hyprconf.desktop" "sysupdate.desktop")
    for file in "${desktop_files[@]}"; do
        if [[ -f "$extras_src/$file" ]]; then
            cp -f "$extras_src/$file" "$applications_dir/"
            sed -i "s|/home/[^/]*|$HOME|g" "$applications_dir/$file"
        fi
    done
    if command -v update-desktop-database &> /dev/null; then
        update-desktop-database "$applications_dir" >> "$log" 2>&1 || true
    fi
    step_done
fi

# Restore custom wallpapers & cache from backup (non-clobbering)
if [[ -d "$wallpapers_backup" || -e "$hypr_cache_backup" ]]; then
    step_start "Restoring custom wallpapers & cache backup"
    if [[ -d "$wallpapers_backup" ]]; then
        target_wallpapers="$HOME/.hyprconf/hypr/Wallpaper"
        mkdir -p "$target_wallpapers" "$user_state_dir/wallhaven"
        restored_wallpapers=0
        skipped_wallpapers=0

        for wall_entry in "$wallpapers_backup"/*; do
            [[ -e "$wall_entry" ]] || continue
            wall_name=$(basename "$wall_entry")
            if [[ "$wall_name" == "wallhaven" && -d "$wall_entry" ]]; then
                cp -rn "$wall_entry/." "$user_state_dir/wallhaven/" 2>/dev/null || true
                continue
            fi
            if [[ ! -e "$target_wallpapers/$wall_name" && ! -L "$target_wallpapers/$wall_name" ]]; then
                cp -a "$wall_entry" "$target_wallpapers/"
                restored_wallpapers=$((restored_wallpapers + 1))
            else
                skipped_wallpapers=$((skipped_wallpapers + 1))
            fi
        done
        log_msg "Wallpapers restored: $restored_wallpapers, already present: $skipped_wallpapers"
    fi

    if [[ -e "$hypr_cache_backup" ]]; then
        cp -rn "$hypr_cache_backup/." "$user_state_dir/.cache/" 2>/dev/null || true
        ln -sfn "$user_state_dir/.cache" "$HOME/.hyprconf/hypr/.cache"
    fi
    step_done
fi
mkdir -p "$HOME/.hyprconf/hypr/Wallpaper" "$user_state_dir/wallhaven"
if [[ -d "$HOME/.hyprconf/hypr/Wallpaper/wallhaven" && ! -L "$HOME/.hyprconf/hypr/Wallpaper/wallhaven" ]]; then
    cp -rn "$HOME/.hyprconf/hypr/Wallpaper/wallhaven/." "$user_state_dir/wallhaven/" 2>/dev/null || true
    rm -rf "$HOME/.hyprconf/hypr/Wallpaper/wallhaven"
fi
ln -sfn "$user_state_dir/wallhaven" "$HOME/.hyprconf/hypr/Wallpaper/wallhaven"
rm -rf "$backup_dir"

# ─── Apply User Selections & Defaults ────────────────────────────────────

apply_default_wallpaper() {
    local wall_dir="$HOME/.hyprconf/hypr/Wallpaper"
    mkdir -p "$wall_dir" "$user_state_dir/.cache"
    local wall_cache_file="$user_state_dir/.cache/.wallpaper"

    local selected_wall="shell-ninja.png"
    wallpaper="$wall_dir/$selected_wall"
    if [[ ! -f "$wallpaper" ]]; then
        local found_wall
        found_wall=$(find "$wall_dir" -maxdepth 1 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" \) 2>/dev/null | head -n 1)
        if [[ -n "$found_wall" ]]; then
            wallpaper="$found_wall"
            selected_wall=$(basename "$found_wall")
        fi
    fi

    if [[ -f "$wallpaper" ]]; then
        local baseName="${selected_wall%.*}"
        echo "$baseName" > "$wall_cache_file"
        ln -sfn "$wallpaper" "$user_state_dir/.cache/current_wallpaper.png"
        log_msg "Wallpaper set to: $selected_wall"
    fi
}

apply_island_style() {
    local island_cfg="$HOME/.hyprconf/quickshell/island/config.json"
    local chosen_style="${prompted_island_style:-capsule}"
    mkdir -p "$(dirname "$island_cfg")"
    if [[ -f "$island_cfg" ]]; then
        python3 - "$island_cfg" "$chosen_style" >> "$log" 2>&1 << 'PY' || true
import json, sys
p, style = sys.argv[1], sys.argv[2]
try:
    with open(p, 'r') as f:
        data = json.load(f)
    data['style'] = style
    with open(p, 'w') as f:
        json.dump(data, f, indent=2)
except Exception:
    pass
PY
    else
        cat > "$island_cfg" << ISLAND_JSON_EOF
{
  "position": "top",
  "auto_hide": false,
  "style": "$chosen_style",
  "matrix_stream": false,
  "visualizer": {
    "enabled": true,
    "bar_count": 8,
    "style": "wave",
    "move_to_bottom_on_hover": true
  }
}
ISLAND_JSON_EOF
    fi
}

apply_launcher_style() {
    local config_file="$HOME/.hyprconf/quickshell/launcher/config.json"
    local selected_launcher="${prompted_launcher_style:-style-2}"
    mkdir -p "$(dirname "$config_file")"
    printf '{\n  "theme": "%s"\n}\n' "$selected_launcher" > "$config_file"
}

apply_weather_location() {
    local lock_json="$HOME/.hyprconf/quickshell/lockscreen.json"
    if [[ -f "$lock_json" ]]; then
        python3 - "$lock_json" "$prompted_weather_city" "$prompted_weather_country" >> "$log" 2>&1 << 'PY' || true
import json, sys
p, city, country = sys.argv[1], sys.argv[2], sys.argv[3]
try:
    with open(p, 'r') as f:
        data = json.load(f)
    data.setdefault('modules', {})
    data['modules']['weather_city'] = city
    data['modules']['weather_country'] = country
    with open(p, 'w') as f:
        json.dump(data, f, indent=4)
except Exception:
    pass
PY
    fi
    local weather_bin="$HOME/.hyprconf/hypr/scripts/py/weather.py"
    if [[ -x "$weather_bin" ]]; then
        "$weather_bin" --force >> "$log" 2>&1 || true
    fi
}

configure_desktop_widgets() {
    local widgets_file="$HOME/.hyprconf/quickshell/widgets/widgets.json"
    if [[ -f "$widgets_file" ]]; then
        python3 - "$widgets_file" >> "$log" 2>&1 << 'PY' || true
import json, sys
p = sys.argv[1]
try:
    with open(p, 'r') as f:
        data = json.load(f)
    data['enabled'] = False
    with open(p, 'w') as f:
        json.dump(data, f, indent=2)
except Exception:
    pass
PY
    fi
}

setup_user_avatar() {
    local cache_dir="$user_state_dir/.cache"
    mkdir -p "$cache_dir"
    local face_target="$cache_dir/.face"
    if [[ ! -f "$face_target" ]]; then
        if [[ -f "$HOME/.face" && ! -L "$HOME/.face" ]]; then
            cp "$HOME/.face" "$face_target"
        elif [[ -f "$wallpaper" ]]; then
            python3 - "$wallpaper" "$face_target" >> "$log" 2>&1 << 'PY' || true
import sys
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
try:
    im = Image.open(src).convert('RGBA')
    w, h = im.size
    min_d = min(w, h)
    im = im.crop(((w - min_d) // 2, (h - min_d) // 2, (w + min_d) // 2, (h + min_d) // 2)).resize((512, 512), Image.Resampling.LANCZOS)
    im.save(dst, 'PNG')
except Exception:
    pass
PY
        fi
    fi
    if [[ -f "$face_target" ]]; then
        ln -sfn "$face_target" "$HOME/.face"
    fi
}

generate_color_scheme() {
    local colors_bin="$HOME/.hyprconf/hypr/scripts/py/hypr-colors.py"
    if [[ -x "$colors_bin" && -f "$wallpaper" ]]; then
        "$colors_bin" "$wallpaper" >> "$log" 2>&1 || true
    fi
}

# Resolve wallpaper path (preserve existing / Wallhaven or apply default)
wallpaper=""
if [[ "$had_hypr_cache" == "true" || "$had_existing_wallpaper" == "true" || -f "$user_state_dir/wallpaper_config.json" ]]; then
    if [[ -e "$user_state_dir/.cache/current_wallpaper.png" ]]; then
        wallpaper="$(readlink -f "$user_state_dir/.cache/current_wallpaper.png" 2>/dev/null || echo "$user_state_dir/.cache/current_wallpaper.png")"
    fi
    if [[ -z "$wallpaper" || ! -f "$wallpaper" ]]; then
        saved_name=""
        [[ -f "$user_state_dir/.cache/.wallpaper" ]] && saved_name=$(tr -d '[:space:]' < "$user_state_dir/.cache/.wallpaper" 2>/dev/null || true)
        if [[ -z "$saved_name" && -L "$user_state_dir/.cache/current_wallpaper.png" ]]; then
            raw_cur=$(readlink "$user_state_dir/.cache/current_wallpaper.png" 2>/dev/null || true)
            raw_base=$(basename "$raw_cur")
            saved_name="${raw_base%.*}"
        fi
        if [[ -n "$saved_name" ]]; then
            found_wall=$(find -L "$user_state_dir/wallhaven" "$HOME/.hyprconf/hypr/Wallpaper" "$HOME/.backup_hyprconf-${USER}/.hyprconf/hypr/Wallpaper" -type f -name "${saved_name}.*" 2>/dev/null | head -n 1 || true)
            if [[ -n "$found_wall" && -f "$found_wall" ]]; then
                if [[ "$saved_name" == wallhaven-* && "$(dirname "$found_wall")" != "$user_state_dir/wallhaven" ]]; then
                    mkdir -p "$user_state_dir/wallhaven"
                    cp -f "$found_wall" "$user_state_dir/wallhaven/$(basename "$found_wall")" 2>/dev/null || true
                    wallpaper="$user_state_dir/wallhaven/$(basename "$found_wall")"
                else
                    wallpaper="$found_wall"
                fi
                ln -sfn "$wallpaper" "$user_state_dir/.cache/current_wallpaper.png"
            fi
        fi
    fi
    # Fallback: restore missing Wallhaven wallpaper automatically via saved wallhaven_url / wallhaven_id
    if [[ ( -z "$wallpaper" || ! -f "$wallpaper" ) && -f "$HOME/.hyprconf/hypr/scripts/py/wallhaven-bridge.py" ]]; then
        wh_restored=$(python3 "$HOME/.hyprconf/hypr/scripts/py/wallhaven-bridge.py" restore --no-apply 2>/dev/null || true)
        if [[ -n "$wh_restored" && -f "$wh_restored" ]]; then
            wallpaper="$wh_restored"
            ln -sfn "$wallpaper" "$user_state_dir/.cache/current_wallpaper.png"
        fi
    fi
    [[ -f "$wallpaper" ]] && log_msg "Preserved existing user wallpaper: $(basename "$wallpaper")"
fi

if [[ -z "$wallpaper" || ! -f "$wallpaper" ]]; then
    step_start "Setting default desktop wallpaper"
    apply_default_wallpaper
    if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" && -f "$wallpaper" ]]; then
        _wall_eng=""
        command -v awww &>/dev/null && _wall_eng="awww"
        [[ -z "$_wall_eng" ]] && command -v swww &>/dev/null && _wall_eng="swww"
        if [[ -n "$_wall_eng" ]]; then
            if ! pgrep -u "${UID:-$(id -u)}" -x "${_wall_eng}-daemon" >/dev/null 2>&1; then
                "$_wall_eng-daemon" >> "$log" 2>&1 &
                for _ in $(seq 1 20); do
                    "$_wall_eng" query >/dev/null 2>&1 && break
                    sleep 0.1
                done
            fi
            "$_wall_eng" img "$wallpaper" --transition-type none --transition-duration 0 >> "$log" 2>&1 || true
        fi
    fi
    step_done
fi

if [[ "$had_existing_lockscreen_json" != "true" && ( -n "$prompted_weather_city" || -n "$prompted_weather_country" ) ]]; then
    step_start "Configuring weather location"
    apply_weather_location
    step_done
fi

if [[ "$had_existing_island_json" != "true" ]]; then
    step_start "Applying Dynamic Island style ($prompted_island_style)"
    apply_island_style
    step_done
fi

if [[ "$had_existing_launcher_json" != "true" ]]; then
    step_start "Applying App Launcher style ($prompted_launcher_style)"
    apply_launcher_style
    step_done
fi

step_start "Setting up widgets, avatar & cleanup"
configure_desktop_widgets
setup_user_avatar

rm -f "$HOME/.hyprconf/hypr/noctalia.lua" "$HOME/.config/hypr/noctalia.lua" "$HOME/.hyprconf/btop/themes/noctalia.theme" "$HOME/.config/btop/themes/noctalia.theme" "$HOME/.hyprconf/kitty/themes/noctalia.conf" "$HOME/.config/kitty/themes/noctalia.conf" 2>/dev/null || true
for d in "$HOME/.hyprconf/gtk-3.0" "$HOME/.hyprconf/gtk-4.0" "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0"; do
    if [[ -d "$d" ]]; then
        rm -f "$d/noctalia.css" "$d/colors.css" 2>/dev/null || true
    fi
done
step_done

# Preserve color_variant from backed-up colors.json when wallpaper_config.json does not specify one
if [[ -f "$HOME/.hyprconf/quickshell/colors.json" && -f "$user_state_dir/wallpaper_config.json" ]]; then
    python3 - "$HOME/.hyprconf/quickshell/colors.json" "$user_state_dir/wallpaper_config.json" >> "$log" 2>&1 << 'PY' || true
import json, sys
from pathlib import Path
cj, wc = Path(sys.argv[1]), Path(sys.argv[2])
try:
    cdata = json.loads(cj.read_text(encoding="utf-8"))
    wdata = json.loads(wc.read_text(encoding="utf-8"))
    v = cdata.get("variant")
    if v and not wdata.get("color_variant"):
        wdata["color_variant"] = str(v).lower()
        wc.write_text(json.dumps(wdata, indent=2) + "\n", encoding="utf-8")
except Exception:
    pass
PY
fi

if [[ -f "$wallpaper" ]]; then
    if [[ "$had_hypr_cache" == "true" || "$had_existing_wallpaper" == "true" ]]; then
        step_start "Re-synchronizing dynamic color palette"
    else
        step_start "Generating dynamic color palette"
    fi
    generate_color_scheme
    step_done
fi

# Pre-warm wallpaper thumbnails and transition maps in background
if [[ -f "$HOME/.hyprconf/hypr/scripts/py/wallfx.py" && -d "$HOME/.hyprconf/hypr/Wallpaper" ]]; then
    nohup nice -n 19 python3 "$HOME/.hyprconf/hypr/scripts/py/wallfx.py" warm "$HOME/.hyprconf/hypr/Wallpaper" >> "$log" 2>&1 &
fi

# Final system & theme defaults
step_start "Applying GTK, Qt, Kvantum & session defaults"

if command -v systemctl &> /dev/null && systemctl --user is-system-running &> /dev/null; then
    systemctl --user daemon-reload >> "$log" 2>&1 || true
    systemctl --user enable --now pkgupdate-notifier.service >> "$log" 2>&1 || true
fi

if command -v gsettings &> /dev/null; then
    gsettings set org.gnome.desktop.interface gtk-theme "adw-gtk3" >> "$log" 2>&1 || true
    gsettings set org.gnome.desktop.interface color-scheme "prefer-dark" >> "$log" 2>&1 || true
    gsettings set org.gnome.desktop.interface icon-theme "kora" >> "$log" 2>&1 || true
    gsettings set org.gnome.desktop.interface cursor-theme "Bibata-Modern-Ice" >> "$log" 2>&1 || true
fi

icons_dir="$HOME/.icons"
mkdir -p "$HOME/.local/share/icons"
[[ -d "$icons_dir/kora" ]] && ln -snf "$icons_dir/kora" "$HOME/.local/share/icons/kora"
for kora_dir in "$icons_dir"/kora*; do
    [[ -d "$kora_dir" ]] && ln -snf "$kora_dir" "$HOME/.local/share/icons/$(basename "$kora_dir")"
done

KWRITECONFIG=""
if command -v kwriteconfig6 &> /dev/null; then
    KWRITECONFIG="kwriteconfig6"
elif command -v kwriteconfig5 &> /dev/null; then
    KWRITECONFIG="kwriteconfig5"
elif command -v kwriteconfig &> /dev/null; then
    KWRITECONFIG="kwriteconfig"
fi

if [[ -n "$KWRITECONFIG" ]]; then
    "$KWRITECONFIG" --file kdeglobals --group Icons --key Theme "kora" >> "$log" 2>&1 || true
elif command -v crudini &> /dev/null; then
    crudini --ini-options=nospace --set "$HOME/.config/kdeglobals" Icons Theme "kora" >> "$log" 2>&1 || true
fi

mkdir -p "$HOME/.config/qt5ct" "$HOME/.config/qt6ct"
for qtconf in "$HOME/.config/qt5ct/qt5ct.conf" "$HOME/.config/qt6ct/qt6ct.conf"; do
    if command -v crudini &> /dev/null; then
        crudini --ini-options=nospace --set "$qtconf" Appearance icon_theme "kora" >> "$log" 2>&1 || true
    elif [[ -n "$KWRITECONFIG" ]]; then
        "$KWRITECONFIG" --file "$qtconf" --group Appearance --key icon_theme "kora" >> "$log" 2>&1 || true
    else
        if [[ -f "$qtconf" ]]; then
            if grep -q "^\[Appearance\]" "$qtconf"; then
                if grep -q "^icon_theme=" "$qtconf"; then
                    sed -i 's/^icon_theme=.*/icon_theme=kora/' "$qtconf"
                else
                    sed -i '/^\[Appearance\]/a icon_theme=kora' "$qtconf"
                fi
            else
                printf "\n[Appearance]\nicon_theme=kora\n" >> "$qtconf"
            fi
        else
            printf "[Appearance]\nicon_theme=kora\n" > "$qtconf"
        fi
    fi
done

rm -rf "$HOME/.hyprconf/Kvantum/Dracula" "$HOME/.config/Kvantum/Dracula"
mkdir -p "$HOME/.config/Kvantum/Hyprconf"
if [[ -d "$HOME/.hyprconf/Kvantum/Hyprconf" ]]; then
    cp -a "$HOME/.hyprconf/Kvantum/Hyprconf/." "$HOME/.config/Kvantum/Hyprconf/" 2>> "$log" || true
fi
if command -v crudini &> /dev/null; then
    crudini --set ~/.config/Kvantum/kvantum.kvconfig General theme "Hyprconf" >> "$log" 2>&1 || true
elif [[ -n "$KWRITECONFIG" ]]; then
    "$KWRITECONFIG" --file ~/.config/Kvantum/kvantum.kvconfig --group General --key theme "Hyprconf" >> "$log" 2>&1 || true
else
    printf "[General]\ntheme=Hyprconf\n\n[Icons]\ntheme=kora\n" > "$HOME/.config/Kvantum/kvantum.kvconfig"
fi
if [[ -f "$HOME/.hyprconf/hypr/scripts/py/hypr-colors.py" ]]; then
    python3 "$HOME/.hyprconf/hypr/scripts/py/hypr-colors.py" --sync-kvantum >> "$log" 2>&1 || true
fi

kdeglobals="$HOME/.config/kdeglobals"
mkdir -p "$HOME/.config"
if command -v kwriteconfig6 &> /dev/null; then
    kwriteconfig6 --file kdeglobals --group General --key TerminalApplication "kitty" >> "$log" 2>&1 || true
elif command -v kwriteconfig5 &> /dev/null; then
    kwriteconfig5 --file kdeglobals --group General --key TerminalApplication "kitty" >> "$log" 2>&1 || true
elif command -v crudini &> /dev/null; then
    crudini --set "$kdeglobals" General TerminalApplication "kitty" >> "$log" 2>&1 || true
else
    if [[ ! -f "$kdeglobals" ]]; then
        cat << 'EOF' >> "$kdeglobals"
[General]
TerminalApplication=kitty
EOF
    elif grep -q '^\[General\]' "$kdeglobals"; then
        if grep -q '^TerminalApplication=' "$kdeglobals"; then
            sed -i 's/^TerminalApplication=.*/TerminalApplication=kitty/' "$kdeglobals"
        else
            sed -i '/^\[General\]/a TerminalApplication=kitty' "$kdeglobals"
        fi
    else
        cat << 'EOF' >> "$kdeglobals"

[General]
TerminalApplication=kitty
EOF
    fi
fi

exec_lua="$HOME/.hyprconf/hypr/configs/exec.lua"
if [[ -f "$exec_lua" ]]; then
    grep -q "qs-island.sh --start" "$exec_lua" || sed -i '/hl.on("hyprland.start", function()/a \    hl.exec_cmd(sh_dir .. "/qs-island.sh --start &")' "$exec_lua"
    grep -q "qs-widgets.sh --start" "$exec_lua" || sed -i '/hl.on("hyprland.start", function()/a \    hl.exec_cmd(sh_dir .. "/qs-widgets.sh --start &")' "$exec_lua"
    grep -q "hyprconf.sh --daemon" "$exec_lua" || sed -i '/hl.on("hyprland.start", function()/a \    hl.exec_cmd(sh_dir .. "/hyprconf.sh --daemon &")' "$exec_lua"
fi

chmod +x "$HOME/.hyprconf/hypr/scripts"/* "$HOME/.hyprconf/hypr/scripts/sh"/* "$HOME/.hyprconf/hypr/scripts/py"/* "$dir/setup.sh" 2>/dev/null || true

step_done

log_msg "Script execution completed successfully."
printf "\n"
steps_summary=$(printf "Steps completed: %02d  •  Log: Logs/dotfiles.log" "$step_num")
printf "  ${cyan}╭──────────────────────────────────────────────────────────────╮${end}\n"
_ui_box_line "✓ HYPRCONF DEPLOYMENT COMPLETE" "${green}${bold}"
_ui_box_line "$steps_summary" "${muted}"
_ui_box_line "Log out & back in to launch Hyprland (Hyprconf)." "${white}"
printf "  ${cyan}╰──────────────────────────────────────────────────────────────╯${end}\n\n"

# === ___ Script Ends Here ___ === #
