<a id="top"></a>

<h1 align="center">Hyprconf — Minimalist Obsidian Hyprland & Quickshell Desktop</h1>
<p align="center">
  <b>v1.0.3</b> &bull; Crafted by <b><a href="https://github.com/shell-ninja">Shell Ninja</a></b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Hyprland-Wayland-00c8ff?style=for-the-badge&logo=hyprland&logoColor=white" alt="Hyprland" />
  <img src="https://img.shields.io/badge/Quickshell-Qt6%20QML-41cd52?style=for-the-badge&logo=qt&logoColor=white" alt="Quickshell" />
  <img src="https://img.shields.io/badge/Release-v1.0.3-89b4fa?style=for-the-badge" alt="v1.0.3" />
  <img src="https://img.shields.io/badge/License-GPL--3.0-f38ba8?style=for-the-badge" alt="License" />
</p>

<br>

A streamlined, obsidian-styled **Hyprland** desktop environment powered natively by **Quickshell**. Featuring an interactive morphing **Dynamic Island** notch (with **Prism Blade**, **Orbital**, and **Minimal Rail** themes), an adaptive **Full Top Bar**, zero-latency Wayland layer shell integration, **Material You (M3)** wallpaper-derived color harmonization (including **Kvantum/Dolphin**, **Kitty**, **Neovim**, and **Fastfetch**), Qt6 RHI shader effects, an extensible plugin ecosystem, and a unified Settings Studio.

> [!NOTE]
> See **[RELEASE_NOTES_v1.0.3.md](RELEASE_NOTES_v1.0.3.md)** for the full `v1.0.3` changelog and bug-fix breakdown. For initial system deployment and automatic dependency installation across Arch/CachyOS/Fedora/Debian, visit **[hyprconf-install](https://github.com/shell-ninja/hyprconf-install)**.

<br>

<div align="center">
  <a href="#screenshots"><kbd> Visual Showcase </kbd></a>&ensp;&ensp;
  <a href="#features"><kbd> Features </kbd></a>&ensp;&ensp;
  <a href="#shortcuts"><kbd> Shortcuts </kbd></a>&ensp;&ensp;
  <a href="#structure"><kbd> Configuration </kbd></a>&ensp;&ensp;
  <a href="#update"><kbd> Updater </kbd></a>&ensp;&ensp;
  <a href="#contributing"><kbd> Contributing </kbd></a>
</div>

<br>

---

<a id="screenshots"></a>

## Visual Showcase

### Desktop & Workspace Layout
<div align="center">
  <img src="ss/overview1.png" width="49%" alt="Obsidian Minimalist Desktop with Collapsed Dynamic Island" />
  <img src="ss/overview2.png" width="49%" alt="Multi-Window Tiled Workflow" />
</div>

<br>

### Dynamic Island Command Center & Settings
<div align="center">
  <img src="ss/control-center.png" width="49%" alt="Dynamic Island Morphing Control Center & Audio Diagnostics" />
  <img src="ss/overview-with-dynamic-island-settings.png" width="49%" alt="Quickshell Unified Settings — Dynamic Island Configuration" />
</div>

<br>

### Custom Application Launchers
<div align="center">
  <img src="ss/menu1.png" width="49%" alt="Quickshell Application Launcher" />
  <img src="ss/menu-selector.png" width="49%" alt="Launcher Style Switcher (Slanted Split Quad & Panoramic Grid)" />
</div>

<br>

### Dynamic Theming & System Widgets
<div align="center">
  <img src="ss/wallpaper-selector.png" width="49%" alt="Dynamic Island Wallpaper & Color Palette Harmonizer" />
  <img src="ss/pkg-updater.png" width="49%" alt="Quickshell System Package Updater" />
</div>

<br>

### Morphing Lockscreen & Personalization Canvas
<div align="center">
  <img src="ss/lockscreen.png" width="49%" alt="Dynamic Island Morphing Lockscreen with PAM Auth" />
  <img src="ss/lockscreen-settings.png" width="49%" alt="WYSIWYG Lockscreen Settings & Draggable Canvas" />
</div>

<br>

---

<a id="features"></a>

## Key Features

### Dynamic Island (`quickshell/island`) & Top Bar (`quickshell/bar`)
- **3 Switchable Island Themes**: Choose between **Prism Blade**, **Orbital**, and **Minimal Dual-Rail** collapsed bars with water-drop perimeter relocation travel between top and bottom screen edges.
- **Persistent Telemetry & Notifications**: Every island theme displays live CAVA audio visualizer waves (when playing), workspace indicators, clock, laptop battery / network status, **unread notification bell & count badge**, and active **System Mode icon** (**Normal**, **Game**, **Class**).
- **3-Page Carousel Dashboard**: Smooth spring physics expand the notch into a full 3-page command center:
  - **Page 1: Weather**: 7-day forecast and 24-hour Bezier hourly curve powered by Open-Meteo with photorealistic `WeatherAtmosphere` glass optics and offline-resilient location persistence.
  - **Page 2: Control Center**: `$USER@$HOSTNAME` profile header, Layout presets (*Minimal Focus*, *Symmetric Deck*, *Media Studio*), native **Wi-Fi**, **Ethernet**, **Bluetooth**, **PipeWire Mixer**, **Night Light**, and **Idle Inhibitor** dialogs.
  - **Page 3: System Status & Process Network**: Real-time CPU, RAM, GPU, storage metrics, and an embedded sub-page for live per-process network traffic and socket tracking.
- **Full Top Bar Mode**: Switch anytime (<kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>B</kbd>) to a modular top bar with Floating Islands or Glass Screen Frame styling and animated `matrix` / `thunder` trail wings.
- **Fullscreen Auto-Hide**: Detects fullscreen games, media players, or browser F11 mode and cleanly releases exclusive zones.
- **Native Polkit Agent**: Password authorization flows morph seamlessly right out of the island notch.
- **Quick Reload**: Press <kbd>Ctrl</kbd> + <kbd>Esc</kbd> anytime to restart Quickshell and all desktop widgets.

### Quickshell Application Dock (`quickshell/dock`)
- **Native Wayland Layer Shell**: High-performance obsidian glass dock built natively with Quickshell and Qt6 QML.
- **Dynamic Window Tracking**: Subscribes to `Hyprland.toplevels` to track active windows with dynamic running dots and active window highlights.
- **3 Adaptive Visibility Modes**:
  - **Always On**: Sets exclusive zones to reserve desktop workspace margin.
  - **Auto Hide**: Slides off-screen and smoothly reveals when cursor touches the 3px edge trigger strip.
  - **Smart Hide (Window Dodge)**: Intelligently stays visible on empty workspaces, then automatically slides off-screen when windows open.
- **Obsidian Glass Context Menu**: Right-click any app to toggle "Pin to Dock", launch a new instance, or close active windows.
- **Settings Studio Customization**: Configure dock position (Bottom, Top, Left, Right), opacity, icon sizes (32px - 64px), pill radius, hide delays, and hover physics (Parabolic Zoom, Float & Lift, Accent Glow, Flat) via the Quickshell Settings App (`DockSection.qml`).

### Material You (M3) Dynamic Colorscheme (`hypr-colors.py`)
- **Wallpaper Hue Clustering**: Groups wallpaper pixels into 24 discrete hue bins (15° separation) to discover contrasting color harmonies present in the image.
- **7 Authentic Variants**:
  - **Vibrant**: Highest chroma saturation boost.
  - **Muted**: Soft, calm dominant background tones.
  - **Expressive**: Contrasting secondary pop tone (≥ 50° divergent hue).
  - **Warm**: Warmest amber, copper, and coral accents found in the image.
  - **Cool**: Deep blue, cyan, and glacial teal highlights.
  - **Pastel**: Soft, luminous high-lightness accent.
  - **Original**: Natural, raw sampled dominant color.
- **System-Wide Hot Reload**: Synchronously re-themes Hyprland window borders (with cursor-tracking RHI spotlight border effects), Kitty terminal (including live open sessions), Neovim, GTK3/GTK4, **Kvantum & KDE/Dolphin** (`Hyprconf.colors`), Btop, **Fastfetch** presets, and Quickshell widgets in real time.

### Wallpaper & Live Media Selector (`quickshell/island/WallpaperView.qml`)
- **Integrated Browser & GLSL Transitions**: Preview and apply wallpapers with native `wallfx` GPU outline-sketch and contagion reveal transitions (`awww` / `swww` backend).
- **Color Variant Dropdown**: Choose between the 7 color harmony variants on the fly with live palette regeneration.
- **Live / Video Wallpapers**: Full support for `.mp4`, `.webm`, `.mkv`, and `.gif` using hardware-accelerated `mpvpaper`.
- **Wallhaven Integration**: Search and sync community wallpapers directly into your local library with persistent selection across reboots and updates.

### Settings Studio, Fastfetch Studio & Plugins (`quickshell/settings`)
- **Unified Settings Studio**: Categorized HUD tabs for Hyprland effects, Display & Monitors, Island styles, Top Bar Studio, Application Dock, Widgets, WYSIWYG Lockscreen Studio, Weather, Keybinds, Package Updates, **Fastfetch Studio**, and **Plugins**.
- **Plugin Ecosystem**: Install optional integrations such as **Media Downloader** (`yt-dlp` 1,800+ sites, accessible via <kbd>Super</kbd> + <kbd>Y</kbd>) and **Code Theme Synchronizer** (VS Code / VSCodium / Antigravity IDE) directly from Settings.

### Custom App Launchers & Spotlight (`quickshell/launcher`)
- **Style 1 (Slanted Split Quad)** & **Style 2 (Panoramic Grid)**: Fast, keyboard-navigable application launchers with live category filtering, instant desktop/Flatpak/Snap app discovery, and **Spotlight Omnibar** (calculator, 26-currency converter, 11-category unit converter, emoji search, AI terminal prompt).
- Toggle between styles with <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>D</kbd>.

### Dynamic Island Lockscreen (`quickshell/lockscreen`)
- Expands from the Dynamic Island notch with an **obsidian aperture + optical scanner** lock/unlock transition upon <kbd>Super</kbd> + <kbd>L</kbd>.
- Smooth PAM authentication, draggable WYSIWYG widget modules, avatar themes, media controller, and weather readout.

---

<a id="shortcuts"></a>

## Essential Keyboard Shortcuts

| Shortcut | Action | Description |
|---|---|---|
| <kbd>Super</kbd> + <kbd>Return</kbd> | Terminal | Open Kitty terminal |
| <kbd>Super</kbd> + <kbd>Space</kbd> / <kbd>Super</kbd> + <kbd>D</kbd> | App Launcher | Open Quickshell application launcher |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>Space</kbd> | **Toggle Dock** | **Show / hide Quickshell Application Dock** |
| <kbd>Super</kbd> + <kbd>W</kbd> | Wallpaper Picker | Open Quickshell Dynamic Island wallpaper selector |
| <kbd>Ctrl</kbd> + <kbd>Esc</kbd> | **Reload Shell** | **Restart Quickshell & Dynamic Island** |
| <kbd>Super</kbd> + <kbd>F</kbd> | Fullscreen | Toggle fullscreen mode (auto-hides island) |
| <kbd>Super</kbd> + <kbd>Q</kbd> | Close Window | Close active window |
| <kbd>Super</kbd> + <kbd>E</kbd> | File Manager | Open Dolphin / Thunar |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>E</kbd> | Yazi | Open terminal file manager |
| <kbd>Super</kbd> + <kbd>V</kbd> | Quick Paste | Open cursor-anchored clipboard popup (`Super+Shift+V` floats Kitty) |
| <kbd>Super</kbd> + <kbd>X</kbd> | Power Menu | Open Dynamic Island / Top Bar power & logout menu |
| <kbd>Super</kbd> + <kbd>Y</kbd> | Media Downloader | Open Media Downloader plugin UI (prompts Settings install if missing) |
| <kbd>Super</kbd> + <kbd>Alt</kbd> + <kbd>M</kbd> | System Mode | Cycle Normal, Game, and Class desktop modes |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>B</kbd> | Toggle Top UI | Switch between Dynamic Island and Full Top Bar |
| <kbd>Super</kbd> + <kbd>L</kbd> | Lock Screen | Lock screen via Quickshell aperture morph |
| <kbd>Print</kbd> | Screenshot | Open Quickshell screenshot studio (with Satty annotation) |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>,</kbd> | Settings | Open Unified Quickshell Settings application |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>H</kbd> | Keybinds Help | Interactive keybinding search & dispatcher |

> [!TIP]
> Press <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>H</kbd> anywhere to search all available keybindings interactively.

---

<a id="structure"></a>

## Configuration Architecture

All dotfiles reside under `~/.hyprconf/`:

```
~/.hyprconf/
├── hypr/
│   ├── hyprland.conf          # Main entrypoint loader
│   ├── configs/               # Modular Lua configurations
│   │   ├── env.lua            # Environment variables & Wayland flags
│   │   ├── exec.lua           # Autostart daemons & background processes
│   │   ├── keybinds.lua       # Keybindings & window management
│   │   ├── windowrules.lua    # Window & layer rules
│   │   └── animations.lua     # Bezier curves and animation curves
│   ├── scripts/
│   │   ├── py/hypr-colors.py  # M3 color harmony extraction engine
│   │   ├── py/weather.py      # Open-Meteo weather fetcher & daemon
│   │   ├── sh/qs-dock.sh      # Quickshell Dock lifecycle daemon
│   │   ├── sh/qs-island.sh    # Dynamic Island controller
│   │   └── sh/qs-reload.sh    # Quickshell & Island reload supervisor
│   └── Wallpaper/             # Static & Live wallpaper collections
├── quickshell/
│   ├── dock/                  # Application Dock layer shell & context menu
│   ├── island/                # 3-Page Dynamic Island notch (Weather, Control, System)
│   ├── launcher/              # Custom app launcher (Style 1 & 2)
│   ├── lockscreen/            # Morphing PAM lockscreen
│   ├── widgets/               # Desktop System Monitor, Weather & Visualizer
│   ├── settings/              # Unified Hyprland & Quickshell Settings app
│   └── Theme.qml              # Live-reloaded reactive theme tokens
├── kitty/                     # Terminal configs & auto-synced colorscheme
├── nvim/                      # Neovim configuration & dynamic palette
└── .version                   # Active version release tag (v1.0.3)
```

> [!NOTE]
> AI coding assistants and contributors should refer to **[AGENTS.md](AGENTS.md)** for exhaustive details on project structure, QML theming contracts, state persistence, and script workflows before making modifications.

---

<a id="update"></a>

## Updates & Versioning

Hyprconf follows a clean release model (`v1.0.3`):

- **Background Watchdog**: Runs automatically via `hyprconf.sh --daemon`, checking every 6 hours for new updates against [shell-ninja/hyprconf](https://github.com/shell-ninja/hyprconf).
- **Notifications**: When an update is detected, a desktop notification with an **"Update Now"** button and audio chime is sent.
- **Manual Update**: Run the interactive Gum-powered updater anytime:
  ```bash
  bash ~/.hyprconf/hypr/scripts/sh/hyprconf.sh
  ```

---

<a id="contributing"></a>

## Contributing & Developer Guidelines

Contributions, bug reports, and suggestions are welcome!

1. Read **[AGENTS.md](AGENTS.md)** to understand the architecture, state isolation, and styling standards.
2. Fork the repository.
3. Create a topic branch: `git checkout -b feature/my-enhancement`.
4. Commit your changes: `git commit -m "feat: Add new feature"`.
5. Push to your fork and submit a Pull Request against the `main` or release branch.

---

## Acknowledgements & Credits

- **[Shell Ninja](https://github.com/shell-ninja)** — Concept, design, and implementation.
- **[Quickshell](https://quickshell.outfoxxed.me/)** — Flexible Qt/QML desktop shell framework for Wayland.
