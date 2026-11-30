#!/usr/bin/env bash
# =============================================================================
#  pkg-apply.sh — Streaming multi-distro package updater runner for Quickshell
# =============================================================================
set -u

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PKG_AUTH="$HOME/.hyprconf/hypr/scripts/py/pkg-auth.py"
if [ ! -f "$PKG_AUTH" ]; then
    PKG_AUTH="$(cd -- "$SCRIPT_DIR/../py" && pwd)/pkg-auth.py"
fi

DO_NATIVE=0
DO_PACMAN=0
DO_AUR=0
DO_APT=0
DO_DNF=0
DO_ZYPPER=0
DO_FLATPAK=0
USE_STDIN_AUTH=0

for arg in "$@"; do
    case "$arg" in
        --native)     DO_NATIVE=1 ;;
        --pacman)     DO_PACMAN=1 ;;
        --aur)        DO_AUR=1 ;;
        --apt)        DO_APT=1 ;;
        --dnf|--dnf5) DO_DNF=1 ;;
        --zypper)     DO_ZYPPER=1 ;;
        --flatpak)    DO_FLATPAK=1 ;;
        --stdin-auth) USE_STDIN_AUTH=1 ;;
    esac
done

# If no specific target given, detect system's native manager
if [ "$DO_NATIVE" -eq 0 ] && [ "$DO_PACMAN" -eq 0 ] && [ "$DO_AUR" -eq 0 ] && [ "$DO_APT" -eq 0 ] && [ "$DO_DNF" -eq 0 ] && [ "$DO_ZYPPER" -eq 0 ] && [ "$DO_FLATPAK" -eq 0 ]; then
    DO_NATIVE=1
    if command -v pacman >/dev/null 2>&1; then
        DO_AUR=1
    fi
fi

# Detect native manager if --native is requested
if [ "$DO_NATIVE" -eq 1 ]; then
    if command -v pacman >/dev/null 2>&1; then
        DO_PACMAN=1
    elif command -v apt-get >/dev/null 2>&1; then
        DO_APT=1
    elif command -v dnf5 >/dev/null 2>&1 || command -v dnf >/dev/null 2>&1; then
        DO_DNF=1
    elif command -v zypper >/dev/null 2>&1; then
        DO_ZYPPER=1
    fi
fi

USE_SUDO_ASKPASS=0
TMP_ASKPASS_DIR=""

cleanup_auth() {
    if [ -n "$TMP_ASKPASS_DIR" ] && [ -d "$TMP_ASKPASS_DIR" ]; then
        rm -rf "$TMP_ASKPASS_DIR"
    fi
}
trap cleanup_auth EXIT INT TERM HUP

echo ":: System Package Update in progress..."
echo ":: Initiated at $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

# Configure non-prompting elevation via sudo + SUDO_ASKPASS when credentials are provided/stored
NEEDS_ROOT=0
if [ "$DO_PACMAN" -eq 1 ] || [ "$DO_AUR" -eq 1 ] || [ "$DO_APT" -eq 1 ] || [ "$DO_DNF" -eq 1 ] || [ "$DO_ZYPPER" -eq 1 ]; then
    NEEDS_ROOT=1
fi

if [ "$NEEDS_ROOT" -eq 1 ] && command -v sudo >/dev/null 2>&1; then
    if [ "$USE_STDIN_AUTH" -eq 1 ]; then
        IFS= read -r TRANSIENT_PASS || TRANSIENT_PASS=""
        if [ -n "$TRANSIENT_PASS" ]; then
            SHM_BASE="/dev/shm"
            [ -d "$SHM_BASE" ] && [ -w "$SHM_BASE" ] || SHM_BASE="/tmp"
            TMP_ASKPASS_DIR="$(mktemp -d "$SHM_BASE/hyprconf-askpass.XXXXXX")"
            chmod 700 "$TMP_ASKPASS_DIR"
            ASKPASS_SH="$TMP_ASKPASS_DIR/askpass.sh"
            PASS_FILE="$TMP_ASKPASS_DIR/secret"
            (umask 077 && printf '%s\n' "$TRANSIENT_PASS" > "$PASS_FILE")
            unset TRANSIENT_PASS
            cat > "$ASKPASS_SH" <<EOF
#!/usr/bin/env bash
cat "$PASS_FILE"
EOF
            chmod 700 "$ASKPASS_SH"
            export SUDO_ASKPASS="$ASKPASS_SH"
            if sudo -A -k -v >/dev/null 2>&1; then
                USE_SUDO_ASKPASS=1
                echo ":: Session administrator authentication verified."
            else
                echo ":: AUTH_FAILED"
                echo "✗ Administrator password rejected."
                exit 42
            fi
        fi
    elif [ -f "$PKG_AUTH" ] && python3 "$PKG_AUTH" --has-stored >/dev/null 2>&1; then
        chmod +x "$PKG_AUTH" 2>/dev/null || true
        export SUDO_ASKPASS="$PKG_AUTH"
        if sudo -A -k -v >/dev/null 2>&1; then
            USE_SUDO_ASKPASS=1
            echo ":: Authenticated using saved updater credentials."
        else
            echo ":: AUTH_FAILED"
            echo "✗ Saved administrator password was rejected by sudo."
            exit 42
        fi
    fi
fi

run_elevated() {
    if [ "$USE_SUDO_ASKPASS" -eq 1 ]; then
        sudo -A "$@"
    else
        pkexec "$@"
    fi
}

OVERALL_STATUS=0

# 1. PACMAN (Arch / EndeavourOS / Manjaro)
if [ "$DO_PACMAN" -eq 1 ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  [PACMAN] Updating official repositories..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if [ "$USE_SUDO_ASKPASS" -eq 0 ]; then
        echo ":: Requesting administrator authorization via Polkit..."
    fi

    if command -v pacman >/dev/null 2>&1; then
        run_elevated env LANG=C pacman -Syu --noconfirm --color=always 2>&1 | stdbuf -oL -eL tr '\r' '\n'
        PAC_STATUS="${PIPESTATUS[0]}"
        if [ "$PAC_STATUS" -eq 0 ]; then
            echo ""
            echo "✓ Pacman repositories updated successfully."
        else
            echo ""
            echo "✗ Pacman update finished with code: $PAC_STATUS"
            OVERALL_STATUS=$PAC_STATUS
        fi
    else
        echo "✗ pacman binary not found on this system."
    fi
    echo ""
fi

# 2. APT (Debian / Ubuntu / Pop!_OS / Mint)
if [ "$DO_APT" -eq 1 ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  [APT] Updating Debian/Ubuntu repositories..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if [ "$USE_SUDO_ASKPASS" -eq 0 ]; then
        echo ":: Requesting administrator authorization via Polkit..."
    fi

    if command -v apt-get >/dev/null 2>&1; then
        run_elevated env DEBIAN_FRONTEND=noninteractive apt-get update && run_elevated env DEBIAN_FRONTEND=noninteractive apt-get dist-upgrade -y 2>&1 | stdbuf -oL -eL tr '\r' '\n'
        APT_STATUS="${PIPESTATUS[0]}"
        if [ "$APT_STATUS" -eq 0 ]; then
            echo ""
            echo "✓ APT packages updated successfully."
        else
            echo ""
            echo "✗ APT update finished with code: $APT_STATUS"
            OVERALL_STATUS=$APT_STATUS
        fi
    else
        echo "✗ apt-get binary not found on this system."
    fi
    echo ""
fi

# 3. DNF (Fedora / RHEL / Alma / Rocky)
if [ "$DO_DNF" -eq 1 ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  [DNF] Updating Fedora/RHEL repositories..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if [ "$USE_SUDO_ASKPASS" -eq 0 ]; then
        echo ":: Requesting administrator authorization via Polkit..."
    fi

    DNF_BIN="dnf"
    if command -v dnf5 >/dev/null 2>&1; then
        DNF_BIN="dnf5"
    fi

    if command -v "$DNF_BIN" >/dev/null 2>&1; then
        run_elevated "$DNF_BIN" upgrade -y 2>&1 | stdbuf -oL -eL tr '\r' '\n'
        DNF_STATUS="${PIPESTATUS[0]}"
        if [ "$DNF_STATUS" -eq 0 ]; then
            echo ""
            echo "✓ DNF packages updated successfully."
        else
            echo ""
            echo "✗ DNF update finished with code: $DNF_STATUS"
            OVERALL_STATUS=$DNF_STATUS
        fi
    else
        echo "✗ dnf/dnf5 binary not found on this system."
    fi
    echo ""
fi

# 4. ZYPPER (openSUSE)
if [ "$DO_ZYPPER" -eq 1 ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  [ZYPPER] Updating openSUSE repositories..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    if [ "$USE_SUDO_ASKPASS" -eq 0 ]; then
        echo ":: Requesting administrator authorization via Polkit..."
    fi

    if command -v zypper >/dev/null 2>&1; then
        run_elevated zypper --non-interactive update -y 2>&1 | stdbuf -oL -eL tr '\r' '\n'
        ZYP_STATUS="${PIPESTATUS[0]}"
        if [ "$ZYP_STATUS" -eq 0 ]; then
            echo ""
            echo "✓ Zypper packages updated successfully."
        else
            echo ""
            echo "✗ Zypper update finished with code: $ZYP_STATUS"
            OVERALL_STATUS=$ZYP_STATUS
        fi
    else
        echo "✗ zypper binary not found on this system."
    fi
    echo ""
fi

# 5. AUR (Arch User Repository)
if [ "$DO_AUR" -eq 1 ]; then
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  [AUR] Updating Arch User Repository packages..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

    if command -v paru >/dev/null 2>&1; then
        if [ "$USE_SUDO_ASKPASS" -eq 1 ]; then
            echo ":: Running: paru -Sua --noconfirm --skipreview --sudo sudo --sudoflags -A --sudoloop"
            paru -Sua --noconfirm --skipreview --sudo sudo --sudoflags "-A" --sudoloop 2>&1 | stdbuf -oL -eL tr '\r' '\n'
        else
            echo ":: Running: paru -Sua --noconfirm --skipreview --sudo pkexec"
            paru -Sua --noconfirm --skipreview --sudo pkexec 2>&1 | stdbuf -oL -eL tr '\r' '\n'
        fi
        AUR_STATUS="${PIPESTATUS[0]}"
        if [ "$AUR_STATUS" -eq 0 ]; then
            echo ""
            echo "✓ AUR packages updated successfully."
        else
            echo ""
            echo "✗ AUR update finished with code: $AUR_STATUS"
            OVERALL_STATUS=$AUR_STATUS
        fi
    elif command -v yay >/dev/null 2>&1; then
        if [ "$USE_SUDO_ASKPASS" -eq 1 ]; then
            echo ":: Running: yay -Sua --noconfirm --answerclean None --answerdiff None --sudo sudo --sudoflags -A --sudoloop"
            yay -Sua --noconfirm --answerclean None --answerdiff None --sudo sudo --sudoflags "-A" --sudoloop 2>&1 | stdbuf -oL -eL tr '\r' '\n'
        else
            echo ":: Running: yay -Sua --noconfirm --answerclean None --answerdiff None --sudo pkexec"
            yay -Sua --noconfirm --answerclean None --answerdiff None --sudo pkexec 2>&1 | stdbuf -oL -eL tr '\r' '\n'
        fi
        AUR_STATUS="${PIPESTATUS[0]}"
        if [ "$AUR_STATUS" -eq 0 ]; then
            echo ""
            echo "✓ AUR packages updated successfully."
        else
            echo ""
            echo "✗ AUR update finished with code: $AUR_STATUS"
            OVERALL_STATUS=$AUR_STATUS
        fi
    else
        echo ":: No AUR helper (paru/yay) found. Skipping AUR."
    fi
    echo ""
fi

# 6. FLATPAK (Flathub packages)
if [ "$DO_FLATPAK" -eq 1 ]; then
    if command -v flatpak >/dev/null 2>&1; then
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "  [FLATPAK] Updating Flathub packages..."
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        flatpak update -y 2>&1 | stdbuf -oL -eL tr '\r' '\n'
        FLAT_STATUS="${PIPESTATUS[0]}"
        if [ "$FLAT_STATUS" -eq 0 ]; then
            echo "✓ Flatpaks updated successfully."
        else
            echo "✗ Flatpak update finished with code: $FLAT_STATUS"
            OVERALL_STATUS=$FLAT_STATUS
        fi
    else
        echo ":: flatpak not found. Skipping Flatpak."
    fi
    echo ""
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ "$OVERALL_STATUS" -eq 0 ]; then
    echo "✓ All selected package sources updated successfully."
else
    echo "✗ Update process completed with errors (code $OVERALL_STATUS)."
fi
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
exit $OVERALL_STATUS
