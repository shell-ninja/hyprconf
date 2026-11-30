# Hyprconf v1.0.3 — Release Notes

> **Tag**: `v1.0.3` (`qs-v1.0.3` — Quickshell Qt6 Desktop Environment)  
> **Compositor Target**: Hyprland (Wayland)  

---

## Highlights & Executive Summary

Hyprconf **v1.0.3** expands the Quickshell desktop shell across Dynamic Island, Top Bar, Lockscreen, Settings Studio, Plugins, and cross-distro compatibility (Arch, Fedora, Debian). Highlights include the **Full Top Bar with Obsidian HUD popups**, **Dynamic Island theme telemetry (notifications & active system mode icons across all 3 themes)**, **Fastfetch Studio**, **Media Downloader & Code Theme Sync plugins**, **Kvantum + KDE/Dolphin wallpaper color synchronization**, **cursor-tracking Qt6 RHI spotlight borders**, a **futuristic aperture/optical scanner lockscreen animation**, and major reliability fixes for app indexing, weather persistence, Wallhaven wallpapers, and Satty `0.23.0`.

---

## New Features & Enhancements

### 1. Dynamic Island Themes, Notifications & System Mode Telemetry
- **All 3 Island Themes (`Prism Blade`, `Orbital`, `Minimal Rail`)**:
  - Unified collapsed-bar status indicators so **Notification Bell + unread badge** appears across all three themes (including `minimal_rail`).
  - Added an interactive **System Mode indicator** (`Normal`, `Game`, `Class`) directly inside every collapsed Island theme (`CollapsedBar.qml`) synced live with `system_mode.state` and OSD updates; clicking cycles modes on the fly.
- **Calibrated Liquid Water-Drop Perimeter Travel**:
  - Refined `IslandTravel` + `IslandShape` ghost-echo smear physics for top ↔ bottom edge transitions.
- **Native Control Center Dialogs & Presets**:
  - Added dedicated **Bluetooth**, **Ethernet** (native NM backend replacing `nmtui`), **PipeWire Audio Mixer**, **Night Light** (auto timezone & manual schedule timers), **Idle Inhibitor (Caffeine)**, and Control Center layout presets (*Minimal Focus*, *Symmetric Deck*, *Media Studio*).
- **Instant Window Switcher (`Alt + Tab`)**:
  - Supports Hyprland `alttab` submap with immediate commit on Alt release and expandable `SwitcherView` inside Dynamic Island when Island mode is active.

### 2. Top Bar (`quickshell/bar`) & Top Bar Studio
- **3-Tab Top Bar HUD Studio**: Switch between **Floating Islands** and **Glass Screen Frame** modes with configurable `matrix` and fractal `thunder` lightning trail bridges (`BarTrailBridge`).
- **Modular Popups**: Shared Island `WeatherPage` + optical `WeatherAtmosphere` canvas inside the Bar weather popup, wider Notification Center and Network popups, laptop battery readout (`sysfs` + `upower`), and Media Downloader bar widget.

### 3. Plugin System & Media Downloader (`Super + Y`)
- **Plugin Manager (`Settings -> Plugins`)**: Browse, install, configure, enable/disable **Media Downloader** and **Code Theme Synchronizer** (VS Code, VSCodium, Antigravity IDE).
- **Uninstalled Plugin Guard**: Pressing `Super + Y` when Media Downloader is not installed expands the Media Downloader view cleanly with a prompt to install it from Settings (plus an action button to open **Settings → Plugins**).
- **Cross-Distro `yt-dlp` Execution**: Added `curl_cffi` availability gating + automatic impersonation fallback (`downloader.py`) and a post-install dependency hook (`install.sh`) so downloads succeed on Fedora and minimal venv setups.

### 4. Fastfetch Studio & Unified System Theming
- **Fastfetch Studio (`Settings -> Fastfetch`)**: Preset manager across 12 shipped presets with visual, JSONC, and ASCII art editors, real-time debounced live preview, and wallpaper color token sync.
- **Kvantum & KDE/Dolphin Scheme Sync**: `hypr-colors.py` generates `Hyprconf.colors`, configures `dolphinrc`/`kdeglobals`, and avoids `qt6ct` palette overrides so Qt/KDE apps follow the active wallpaper palette.
- **Kitty Live Color Sync & Qt6 RHI Spotlight Borders**: Remote color reload across open Kitty sessions and cursor-tracking border spotlight shader effects across Hyprland borders, Island cards, and Settings.

### 5. Futuristic Lockscreen, WallpaperFX & Persistence
- **Aperture & Optical Scanner Lockscreen**: Redesigned lock/unlock motion (`lockscreen.qml`) with WYSIWYG Canvas presets, avatar themes, media controller, status pills, and repaired liquid glass backdrop blur.
- **Wallhaven Wallpaper Persistence**: Selected Wallhaven wallpapers persist into user state (`~/.local/share/hyprconf/`) and automatically restore across setup, updates, and reboots.
- **Continuous Outline Sketch & Cross-Distro `wallfx`**: Continuous start-to-end outline strokes, Fedora/Debian Qt6 RHI shader compilation (`qsb`) in `setup.sh`, `swww` fallback when `awww` is unavailable, and pure-Python spread fallback when headless CV dependencies are absent.
- **Post-Update Welcome & Streamlined Updater**: Welcome App (`quickshell/welcome`) *What's New* and interactive keybind tester, plus a minimalist Package Updater (`quickshell/updater`) and searchable Quick Paste (`Super + V`).

---

## Bug Fixes

- **Immediate App Launcher Discovery (`app-launcher-index.py`)**: Replaced the blind 1-hour (`3600s`) cache bypass with a fast directory/file `mtime` + GTK config SHA-256 fingerprint (`apps.meta.json`) and added Flatpak/Snap/`XDG_DATA_DIRS` paths, so newly installed or removed apps appear immediately without rebooting or reloading `qs`.
- **Weather Location Persistence Across Reboots**: Stored configured city/country in dedicated `~/.local/share/hyprconf/weather_location.json` synced with `lockscreen.json`, auto-recovered missing config from cached weather, mirrored both `.cache/weather.json` and `weather_cache.json`, and added automatic offline-boot retries across Island, Top Bar, and Settings instead of displaying `"Offline"`.
- **Satty `0.23.0` Config Warnings**: Removed deprecated/unsupported fields (`corner-roundness`, `default-fill-shapes`, `action-on-enter`, `right-click-copy`, `primary-highlighter`) and migrated `[keybinds]` to `"key" = "action"` syntax in `config/satty/config.toml`, eliminating all 14 configuration errors.
- **Settings & Palette Preservation on Update**: Fixed non-lockscreen Settings tabs overwriting `lockscreen.json`, preserved active wallpaper color schemes across `setup.sh` updates, and added keybind templates in `keybinds-updated.lua`.
- **`Super + X` Power Menu IPC & UID Scoping**: Fixed Power Menu launching via IPC in both Dynamic Island and Full Top Bar modes and scoped `pgrep`/`pkill` calls per `UID` for multi-user isolation.
- **Lockscreen & Screenshot Fixes**: Eliminated lock/unlock delay, `flock` race/relock loops, and FBO crashes; fixed Satty image preview canvas issues with `GDK_BACKEND=x11` fallback.
- **Performance & Memory**: Replaced idle Python update notifiers and live screencopy streams with one-shot checks, lazy-loaded popups, and reduced `wallfx` background warmer duplication.

---

## Upgrade Notes for Existing Users

1. Pull the latest branch (`qs-v1.0.3` or `main` once merged) and run:
   ```bash
   bash ~/.hyprconf/setup.sh
   ```
2. Review `~/.hyprconf/hypr/configs/keybinds-updated.lua` for new shortcuts (such as `Super + Y` for Media Downloader, `Super + V` for Quick Paste, `Super + Alt + M` for System Modes, and `Super + Ctrl + B` for Top Bar/Island toggle) if maintaining a custom `~/.local/share/hyprconf/keybinds.lua`.
3. Reload Quickshell with `Ctrl + Esc` (or restart Hyprland session).
