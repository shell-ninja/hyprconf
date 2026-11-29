//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.Mpris
import Quickshell.Io

Scope {
    id: root

    property real wallpaperTimestamp: Date.now()

    FileView {
        id: lockscreenWallWatcher
        path: root.homeDir + "/.hyprconf/hypr/.cache/.wallpaper"
        onFileChanged: root.wallpaperTimestamp = Date.now()
    }

    readonly property string userName: {
        var u = Quickshell.env("USER")
        return (u && u.length > 0) ? u : "user"
    }

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : ("/home/" + userName)
    }

    readonly property string configPath: homeDir + "/.local/share/hyprconf/lockscreen.json"
    readonly property string fallbackConfigPath: homeDir + "/.hyprconf/quickshell/lockscreen.json"

    function getDefaultConfig() {
        return {
            layout: {
                mode: "freeform",
                alignment: "center",
                vertical_offset: 0,
                module_spacing: 20,
                corner_power_buttons: false,
                corner_session_badge: false
            },
            positions: {
                clock: { x: 0.50, y: 0.18, scale: 1.0, preset: "top-center" },
                quote: { x: 0.50, y: 0.20, scale: 1.0, preset: "top-center" },
                user_avatar: { x: 0.50, y: 0.38, scale: 1.0, preset: "center" },
                username: { x: 0.50, y: 0.49, scale: 1.0, preset: "center" },
                session_lock: { x: 0.50, y: 0.53, scale: 1.0, preset: "center" },
                input_field: { x: 0.50, y: 0.60, scale: 1.0, preset: "center" },
                avatar: { x: 0.50, y: 0.52, scale: 1.0, preset: "center" },
                audio_visualizer: { x: 0.50, y: 0.72, scale: 1.0, preset: "bottom-center" },
                weather: { x: 0.50, y: 0.84, scale: 1.0, preset: "custom" },
                media_player: { x: 0.25, y: 0.88, scale: 1.0, preset: "bottom-left" },
                system_stats: { x: 0.50, y: 0.92, scale: 1.0, preset: "bottom-center" },
                power_controls: { x: 0.91, y: 0.07, scale: 1.0, preset: "top-right" },
                status_pill: { x: 0.14, y: 0.92, scale: 1.0, preset: "bottom-left" }
            },
            clock: {
                enabled: true,
                format_24h: false,
                show_am_pm: true,
                size: 84,
                weight: "Light",
                preset: "editorial_split"
            },
            date: {
                enabled: true,
                format: "long"
            },
            avatar: {
                enabled: true,
                theme: "celestial",
                size: 116,
                breathing_enabled: true,
                orbit_satellites_enabled: true,
                glow_enabled: true,
                show_username: true,
                show_status: true
            },
            modules: {
                user_avatar: true,
                username: true,
                session_lock: true,
                input_field: true,
                audio_visualizer: true,
                media_player: false,
                media_always_show: false,
                custom_quote: false,
                quote_text: "Crafting the digital realm.",
                system_stats: true,
                weather_widget: true,
                weather_city: "",
                weather_country: "",
                power_controls: false,
                status_pill: false
            },
            media_player_style: {
                layout: "controller",
                show_album_art: true,
                show_controls: true,
                show_when_paused: true
            },
            power_controls_style: {
                layout: "pill",
                safety_confirm: true,
                show_labels: false
            },
            status_pill_style: {
                show_battery: true,
                show_network: true,
                show_uptime: false
            },
            stats: {
                show_uptime: true,
                show_ram: true,
                show_cpu: true,
                show_disk: false,
                show_battery: true,
                unit_format: "percent",
                separator: "•"
            },
            backdrop: {
                blur: 0.0,
                vignette: 0.0,
                dimming: 0.0
            },
            widget_backgrounds: {
                clock: false,
                quote: true,
                user_avatar: true,
                username: false,
                session_lock: true,
                input_field: true,
                audio_visualizer: true,
                weather: true,
                media_player: true,
                system_stats: true,
                power_controls: true,
                status_pill: true
            }
        }
    }

    function mergeConfig(dest, src) {
        for (var k in src) {
            if (typeof src[k] === "object" && src[k] !== null && !Array.isArray(src[k])) {
                if (!dest[k]) dest[k] = {}
                mergeConfig(dest[k], src[k])
            } else {
                dest[k] = src[k]
            }
        }
    }

    // Dynamic reactive configuration model
    property var cfg: getDefaultConfig()

    readonly property bool isFreeform: Boolean(root.cfg && root.cfg.layout && root.cfg.layout.mode === "freeform" && root.cfg.positions)

    function getModuleNormX(key, defaultNormX) {
        return (root.cfg && root.cfg.positions && root.cfg.positions[key] && root.cfg.positions[key].x !== undefined) ? root.cfg.positions[key].x : defaultNormX
    }

    function getModuleNormY(key, defaultNormY) {
        return (root.cfg && root.cfg.positions && root.cfg.positions[key] && root.cfg.positions[key].y !== undefined) ? root.cfg.positions[key].y : defaultNormY
    }

    property var sysStatsData: null

    Process {
        id: sysStatsProc
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/system-stats.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        root.sysStatsData = JSON.parse(text.trim())
                    } catch(e) {}
                }
            }
        }
    }

    Timer {
        id: sysStatsTimer
        interval: 3000
        repeat: true
        running: !root.unlocked
        onTriggered: {
            if (!root.unlocked && !sysStatsProc.running) {
                sysStatsProc.running = true
            }
        }
    }

    // Formatted System Stats string
    function getSystemStatsString() {
        var parts = []
        var s = (root.cfg && root.cfg.stats) ? root.cfg.stats : {}
        var unit = s.unit_format || "percent"
        var sep = s.separator || "•"
        var d = root.sysStatsData

        if (s.show_uptime !== false) {
            parts.push("Up: " + (d && d.uptime ? d.uptime : "1h 55m"))
        }
        if (s.show_cpu !== false) {
            parts.push("CPU: " + (d && d.cpu_pct !== undefined ? d.cpu_pct + "%" : "14%"))
        }
        if (s.show_ram !== false) {
            var rUsedGb = d ? (d.ram_used_bytes / (1024*1024*1024)).toFixed(1) : "3.8"
            var rTotGb = d ? (d.ram_total_bytes / (1024*1024*1024)).toFixed(1) : "16.0"
            var rMb = d ? Math.round(d.ram_used_bytes / (1024*1024)) : 3891
            var rKb = d ? Math.round(d.ram_used_bytes / 1024) : 3984384
            var rPct = d ? d.ram_pct : 24

            if (unit === "gb" || unit === "bytes") {
                parts.push("RAM: " + rUsedGb + " GB")
            } else if (unit === "mb") {
                parts.push("RAM: " + rMb + " MB")
            } else if (unit === "kb") {
                parts.push("RAM: " + rKb + " KB")
            } else if (unit === "detailed") {
                parts.push("RAM: " + rUsedGb + " / " + rTotGb + " GB")
            } else {
                parts.push("RAM: " + rPct + "%")
            }
        }
        if (s.show_disk) {
            var dFreeGb = d ? Math.round(d.disk_free_bytes / (1024*1024*1024)) : 94
            var dTotGb = d ? Math.round(d.disk_total_bytes / (1024*1024*1024)) : 119
            var dFreeMb = d ? Math.round(d.disk_free_bytes / (1024*1024)) : 95765
            var dFreeKb = d ? Math.round(d.disk_free_bytes / 1024) : 98063360
            var dFreePct = d ? d.disk_free_pct : 79

            if (unit === "gb" || unit === "bytes") {
                parts.push("Disk: " + dFreeGb + " GB free")
            } else if (unit === "mb") {
                parts.push("Disk: " + dFreeMb + " MB free")
            } else if (unit === "kb") {
                parts.push("Disk: " + dFreeKb + " KB free")
            } else if (unit === "detailed") {
                parts.push("Disk: " + dFreeGb + " GB free / " + dTotGb + " GB")
            } else {
                parts.push("Disk: " + dFreePct + "% free")
            }
        }
        if (s.show_battery !== false) {
            if (d && d.battery_pct >= 0) {
                parts.push("Bat: " + d.battery_pct + "%")
            } else if (!d) {
                parts.push("Bat: 85%")
            }
        }

        if (parts.length === 0) {
            return "System Online"
        }
        return parts.join("  " + sep + "  ")
    }

    // Live Weather State & Cache Watcher
    property string weatherTempC: "24"
    property string weatherCond: "Clear"
    property string weatherCityCache: ""
    property string weatherCountryCache: ""

    FileView {
        id: weatherCacheFile
        path: root.homeDir + "/.local/share/hyprconf/.cache/weather.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parseWeatherJson(text())
    }
    FileView {
        id: weatherFallbackCacheFile
        path: root.homeDir + "/.hyprconf/hypr/.cache/weather_cache.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { if (root.weatherCityCache === "") root.parseWeatherJson(text()) }
    }
    function parseWeatherJson(raw) {
        if (!raw || raw.trim().length === 0) return
        try {
            var d = JSON.parse(raw.trim())
            if (d.temp_C !== undefined && d.temp_C !== null) root.weatherTempC = String(d.temp_C)
            else if (d.current && d.current.temp !== undefined) root.weatherTempC = String(Math.round(d.current.temp))
            if (d.condition) root.weatherCond = String(d.condition).trim()
            else if (d.current && d.current.condition) root.weatherCond = String(d.current.condition).trim()
            if (d.city) root.weatherCityCache = String(d.city)
            if (d.country) root.weatherCountryCache = String(d.country)
        } catch(e) {}
    }

    // Load configuration from JSON
    Process {
        id: loadCfgProc
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null || cat \"$2\" 2>/dev/null || echo '{}'", "_", root.configPath, root.fallbackConfigPath]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        var parsed = JSON.parse(text)
                        var base = root.getDefaultConfig()
                        root.mergeConfig(base, parsed)
                        root.cfg = base
                        Qt.callLater(function() {
                            if (!root.unlocked) root.requestGlassRefresh()
                        })
                    } catch(e) {
                        console.log("[lockscreen] Failed to parse config JSON:", e)
                    }
                }
            }
        }
    }

    Timer {
        id: reloadCfgTimer
        interval: 10000
        repeat: true
        running: !root.unlocked
        onTriggered: {
            if (!root.unlocked && !loadCfgProc.running) {
                loadCfgProc.running = true
            }
        }
    }

    readonly property string displayName: {
        var name = (userName && userName.length > 0) ? userName : "User"
        return name.split(/[-_]/).map(function(w) {
            return w.charAt(0).toUpperCase() + w.slice(1).toLowerCase()
        }).join(" ")
    }

    property real avatarTimestamp: Date.now()
    readonly property string primaryAvatar: "file://" + homeDir + "/.hyprconf/hypr/.cache/.face?t=" + avatarTimestamp
    readonly property string secondaryAvatar: "file:///var/lib/AccountsService/icons/" + userName

    property bool avatarFallback: false
    property bool verifying: false
    property bool authError: false
    property bool unlocked: false
    property string statusMessage: ""
    property string passwordBuffer: ""

    // Micro-interactions
    property real keypressBounce: 0.0
    property real keystrokeFlare: 0.0
    property real unlockRingScale: 0.85
    property real unlockRingOpacity: 0.0

    // Continuous Avatar Breathing & Orbit properties
    property real avatarBreath: 0.0
    property real ringGlowPulse: 0.0
    property real avatarRippleScale: 1.0
    property real avatarRippleOpacity: 0.0

    // ── DYNAMIC ISLAND MORPH GEOMETRY & ANIMATION STATES ──────────────────
    readonly property real islandCollapsedWidth: 312
    readonly property real islandCollapsedHeight: 36
    readonly property real islandTopMargin: 10
    readonly property real islandRadius: 18

    // islandEntranceProgress: 0.0 (collapsed island) -> 1.0 (fully expanded lockscreen)
    property real islandEntranceProgress: 0.0
    // unlockShrinkProgress: 0.0 (expanded lockscreen) -> 1.0 (collapsed back into island)
    property real unlockShrinkProgress: 0.0

    // Unified morph progression: 0.0 = collapsed island notch, 1.0 = fully expanded lockscreen
    readonly property real islandProgress: root.unlocked ? Math.max(0.0, 1.0 - root.unlockShrinkProgress) : root.islandEntranceProgress
    property alias entranceProgress: root.islandEntranceProgress

    readonly property real screenW: (Quickshell.screens && Quickshell.screens.length > 0 && Quickshell.screens[0].width > 0) ? Quickshell.screens[0].width : 1920
    readonly property real screenH: (Quickshell.screens && Quickshell.screens.length > 0 && Quickshell.screens[0].height > 0) ? Quickshell.screens[0].height : 1080

    readonly property real islandCurrentWidth: islandCollapsedWidth + (screenW - islandCollapsedWidth) * islandProgress
    readonly property real islandCurrentHeight: islandCollapsedHeight + (screenH - islandCollapsedHeight) * islandProgress
    readonly property real islandCurrentY: islandTopMargin * (1.0 - islandProgress)
    readonly property real islandCurrentRadius: islandRadius * (1.0 - islandProgress)
    readonly property real portalRimStrength: Math.sin(Math.max(0.0, Math.min(1.0, islandProgress)) * Math.PI)

    // Active Media Player Helpers
    readonly property var activePlayer: {
        if (!Mpris.players || !Mpris.players.values || Mpris.players.values.length === 0) return null
        for (var i = 0; i < Mpris.players.values.length; i++) {
            var p = Mpris.players.values[i]
            if (p && p.isPlaying) return p
        }
        return Mpris.players.values[0]
    }
    readonly property bool isMediaPlaying: Boolean(
        activePlayer &&
        activePlayer.isPlaying &&
        activePlayer.trackTitle &&
        activePlayer.trackTitle.trim().length > 0 &&
        activePlayer.trackTitle !== "No Media Playing"
    )
    readonly property string activeTrackTitle: (activePlayer && activePlayer.trackTitle && activePlayer.trackTitle.length > 0)
        ? activePlayer.trackTitle
        : "No Media Playing"
    readonly property string activeTrackArtist: (activePlayer && activePlayer.trackArtist && activePlayer.trackArtist.length > 0)
        ? activePlayer.trackArtist
        : "Paused"

    // Wrong-password animation properties
    property real pillShake: 0
    property real pillScale: 1.0
    property real lockRotation: 0
    property real errorFlash: 0.0

    property real uiHideProgress: 0.0
    property real sceneFadeOut: 1.0

    signal clearAndFocusPassword()
    signal requestFocusInput()
    signal requestGlassRefresh()

    // Inline SVG Helper
    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    // High-res Lock Body SVG tinted with dynamic Theme colors
    readonly property string lockBodySvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">' +
        '<rect x="3.5" y="11" width="17" height="10.5" rx="3" ry="3" fill="' + Theme.alpha(Theme.surface, 0.40) + '"/>' +
        '<circle cx="12" cy="15.5" r="1.3" fill="' + Theme.accent + '"/>' +
        '<path d="M12 16.8v2.2" stroke-width="1.8" stroke="' + Theme.accent + '"/>' +
        '</svg>'
    )

    // High-res Lock Shackle SVG
    readonly property string lockShackleSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M7.2 11V7.2a4.8 4.8 0 0 1 9.6 0V11"/>' +
        '</svg>'
    )

    // High-res Unlocked Lock SVG tinted with dynamic Theme accent
    readonly property string unlockedSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">' +
        '<rect x="3.5" y="11" width="17" height="10.5" rx="3" ry="3" fill="' + Theme.alpha(Theme.accent, 0.25) + '"/>' +
        '<circle cx="12" cy="15.5" r="1.3" fill="' + Theme.accent + '"/>' +
        '<path d="M12 16.8v2.2" stroke-width="1.8" stroke="' + Theme.accent + '"/>' +
        '<path d="M7.2 11V7.2a4.8 4.8 0 0 1 9.6 0"/>' +
        '</svg>'
    )

    readonly property string eyeSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M2.062 12.348a1 1 0 0 1 0-.696 10.75 10.75 0 0 1 19.876 0 1 1 0 0 1 0 .696 10.75 10.75 0 0 1-19.876 0"/>' +
        '<circle cx="12" cy="12" r="3"/>' +
        '</svg>'
    )

    readonly property string eyeOffSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M10.733 5.076a10.744 10.744 0 0 1 11.205 6.575 1 1 0 0 1 0 .696 10.747 10.747 0 0 1-1.444 2.49"/>' +
        '<path d="M14.084 14.158a3 3 0 0 1-4.242-4.242"/>' +
        '<path d="M17.479 17.499a10.75 10.75 0 0 1-15.417-5.151 1 1 0 0 1 0-.696 10.75 10.75 0 0 1 4.446-5.143"/>' +
        '<path d="m2 2 20 20"/>' +
        '</svg>'
    )

    readonly property string arrowRightSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M5 12h14"/><path d="m12 5 7 7-7 7"/>' +
        '</svg>'
    )

    readonly property string alertSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.error + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' +
        '<circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/>' +
        '</svg>'
    )

    readonly property string powerSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M12 2v10"/><path d="M18.4 6.6a9 9 0 1 1-12.77.04"/>' +
        '</svg>'
    )

    readonly property string restartSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/>' +
        '<path d="M3 3v5h5"/>' +
        '<path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16"/>' +
        '<path d="M21 21v-5h-5"/>' +
        '</svg>'
    )

    readonly property string spinnerSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.5" stroke-linecap="round">' +
        '<path d="M12 2a10 10 0 0 1 10 10" stroke-opacity="0.95"/>' +
        '<path d="M12 2a10 10 0 1 0 0 20" stroke-opacity="0.2"/>' +
        '</svg>'
    )

    readonly property string userSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>' +
        '</svg>'
    )

    readonly property string musicSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/>' +
        '</svg>'
    )

    readonly property string prevTrackSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">' +
        '<polygon points="19 20 9 12 19 4 19 20"/><line x1="5" y1="19" x2="5" y2="5"/>' +
        '</svg>'
    )

    readonly property string nextTrackSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">' +
        '<polygon points="5 4 15 12 5 20 5 4"/><line x1="19" y1="5" x2="19" y2="19"/>' +
        '</svg>'
    )

    readonly property string playTrackSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="' + Theme.on_primary + '" stroke="' + Theme.on_primary + '" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">' +
        '<polygon points="6 4 20 12 6 20 6 4"/>' +
        '</svg>'
    )

    readonly property string pauseTrackSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="' + Theme.on_primary + '" stroke="' + Theme.on_primary + '" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">' +
        '<rect x="6" y="4" width="4" height="16" rx="1"/><rect x="14" y="4" width="4" height="16" rx="1"/>' +
        '</svg>'
    )

    readonly property string suspendSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>' +
        '</svg>'
    )

    readonly property string wifiSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M12 20h.01"/><path d="M2 8.82a15 15 0 0 1 20 0"/><path d="M5 12.859a10 10 0 0 1 14 0"/><path d="M8.5 16.429a5 5 0 0 1 7 0"/>' +
        '</svg>'
    )

    readonly property string wifiOffSvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' +
        '<path d="M12 20h.01"/><path d="M8.5 16.429a5 5 0 0 1 7 0"/><line x1="2" y1="2" x2="22" y2="22"/>' +
        '</svg>'
    )

    readonly property string batterySvg: svgUrl(
        '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' +
        '<rect width="16" height="10" x="2" y="7" rx="2" ry="2"/><line x1="22" x2="22" y1="11" y2="13"/>' +
        '</svg>'
    )

    readonly property string cloudSunSvg: svgUrl(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"" + Theme.accent + "\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\">" +
        "<path d=\"M12 2v2\"/><path d=\"m4.93 4.93 1.41 1.41\"/><path d=\"M20 12h2\"/><path d=\"m19.07 4.93-1.41 1.41\"/><path d=\"M15.947 12.65a4 4 0 0 0-5.925-4.128\"/><path d=\"M13 22H7a5 5 0 1 1 4.9-6H13a3 3 0 0 1 0 6z\"/>" +
        "</svg>"
    )

    readonly property string zapSvg: svgUrl(
        "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"" + Theme.accent + "\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\">" +
        "<polygon points=\"13 2 3 14 12 14 11 22 21 10 12 10 13 2\"/>" +
        "</svg>"
    )

    // Dynamic 12-hour/date clock
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property date now: clock.date
    readonly property string hoursStr: {
        var is24h = Boolean(root.cfg && root.cfg.clock && root.cfg.clock.format_24h)
        var h = is24h ? now.getHours() : ((now.getHours() % 12) || 12)
        return (h < 10 ? "0" : "") + h
    }
    readonly property string minutesStr: (now.getMinutes() < 10 ? "0" : "") + now.getMinutes()
    readonly property string timeStr: hoursStr + ":" + minutesStr
    readonly property string amPmStr: (root.cfg && root.cfg.clock && root.cfg.clock.format_24h) ? "" : Qt.formatDateTime(now, "AP")
    readonly property string dateStr: (root.cfg.date && root.cfg.date.format === "compact")
        ? Qt.formatDateTime(now, "ddd, MMM d")
        : Qt.formatDateTime(now, "dddd, MMMM d")
    readonly property string dayUpperStr: Qt.formatDateTime(now, "dddd").toUpperCase()
    readonly property string monthDayStr: Qt.formatDateTime(now, "dd MMM").toUpperCase()
    readonly property string compactDateStr: Qt.formatDateTime(now, "ddd, MMM d")
    readonly property string isoDateStr: Qt.formatDateTime(now, "yyyy-MM-dd") + " // " + Qt.formatDateTime(now, "ddd").toUpperCase()
    readonly property string clockPreset: {
        var raw = (root.cfg && root.cfg.clock && root.cfg.clock.preset) ? String(root.cfg.clock.preset).toLowerCase().replace(/\s+/g, "_") : "editorial_split"
        if (raw === "classic" || raw === "editorial_split" || raw === "mono_telemetry" || raw === "minimal_pill") return raw
        return "editorial_split"
    }

    PamContext {
        id: pam
        user: root.userName
        configDirectory: "pam"
        config: "password"

        onPamMessage: {
            if (pam.responseRequired) {
                pam.respond(root.passwordBuffer)
            }
        }

        onCompleted: function(result) {
            root.verifying = false
            if (result === PamResult.Success) {
                root.authError = false
                root.statusMessage = ""
                root.passwordBuffer = ""
                root.unlocked = true
                unlockHaloAnim.restart()
                unlockShrinkAnim.start()
            } else {
                root.authError = true
                root.statusMessage = "INCORRECT PASSWORD — TRY AGAIN"
                wrongPasswordAnim.restart()
                root.passwordBuffer = ""
                root.clearAndFocusPassword()
            }
        }

        onError: function(err) {
            root.verifying = false
            root.authError = true
            root.statusMessage = "PAM ERROR: " + PamError.toString(err)
            wrongPasswordAnim.restart()
            root.passwordBuffer = ""
            root.clearAndFocusPassword()
        }
    }

    // Micro tactile bounce & keystroke rim flare on typing
    SequentialAnimation {
        id: bounceAnim
        NumberAnimation { target: root; property: "keypressBounce"; to: -2.5; duration: 40; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "keypressBounce"; to: 0.0; duration: 60; easing.type: Easing.OutBounce }
    }

    SequentialAnimation {
        id: keystrokeFlareAnim
        NumberAnimation { target: root; property: "keystrokeFlare"; to: 1.0; duration: 45; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "keystrokeFlare"; to: 0.0; duration: 280; easing.type: Easing.OutCubic }
    }

    ParallelAnimation {
        id: unlockHaloAnim
        NumberAnimation { target: root; property: "unlockRingScale"; from: 0.85; to: 1.95; duration: 320; easing.type: Easing.OutCubic }
        SequentialAnimation {
            NumberAnimation { target: root; property: "unlockRingOpacity"; to: 0.95; duration: 60; easing.type: Easing.OutQuad }
            NumberAnimation { target: root; property: "unlockRingOpacity"; to: 0.0; duration: 260; easing.type: Easing.OutCubic }
        }
    }

    // Organic Avatar Breathing & Halo Glow Pulse (gated by config toggles)
    SequentialAnimation {
        running: !root.unlocked && Boolean(root.cfg && root.cfg.avatar && (root.cfg.avatar.breathing_enabled || root.cfg.avatar.glow_enabled))
        loops: Animation.Infinite
        ParallelAnimation {
            NumberAnimation { target: root; property: "avatarBreath"; to: 1.0; duration: 3200; easing.type: Easing.InOutSine }
            NumberAnimation { target: root; property: "ringGlowPulse"; to: 1.0; duration: 3200; easing.type: Easing.InOutSine }
        }
        ParallelAnimation {
            NumberAnimation { target: root; property: "avatarBreath"; to: 0.0; duration: 3200; easing.type: Easing.InOutSine }
            NumberAnimation { target: root; property: "ringGlowPulse"; to: 0.0; duration: 3200; easing.type: Easing.InOutSine }
        }
    }

    // Keystroke resonance ripple across the avatar ring
    ParallelAnimation {
        id: avatarRippleAnim
        NumberAnimation { target: root; property: "avatarRippleScale"; from: 1.0; to: 1.28; duration: 380; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "avatarRippleOpacity"; from: 0.75; to: 0.0; duration: 380; easing.type: Easing.OutQuad }
    }

    // ── FUTURISTIC APERTURE EXPANSION ON LOCK ─────────────────────────────────
    SequentialAnimation {
        id: islandEntranceAnim
        running: true
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "islandEntranceProgress"
                from: 0.0
                to: 1.0
                duration: 460
                easing.type: Easing.OutExpo
            }
        }
        ScriptAction {
            script: {
                if (!root.unlocked) {
                    root.requestFocusInput()
                    root.requestGlassRefresh()
                }
            }
        }
    }

    // Snappy Damped Wrong-Password Animation
    ParallelAnimation {
        id: wrongPasswordAnim

        SequentialAnimation {
            NumberAnimation { target: root; property: "pillShake"; to: -16; duration: 42; easing.type: Easing.OutQuad }
            NumberAnimation { target: root; property: "pillShake"; to: 14; duration: 48; easing.type: Easing.InOutQuad }
            NumberAnimation { target: root; property: "pillShake"; to: -10; duration: 48; easing.type: Easing.InOutQuad }
            NumberAnimation { target: root; property: "pillShake"; to: 6; duration: 48; easing.type: Easing.InOutQuad }
            NumberAnimation { target: root; property: "pillShake"; to: -2; duration: 42; easing.type: Easing.InOutQuad }
            NumberAnimation { target: root; property: "pillShake"; to: 0; duration: 45; easing.type: Easing.OutSine }
        }

        SequentialAnimation {
            NumberAnimation { target: root; property: "pillScale"; to: 0.95; duration: 55; easing.type: Easing.OutQuad }
            NumberAnimation { target: root; property: "pillScale"; to: 1.02; duration: 90; easing.type: Easing.OutBack }
            NumberAnimation { target: root; property: "pillScale"; to: 1.0; duration: 85; easing.type: Easing.OutSine }
        }

        SequentialAnimation {
            NumberAnimation { target: root; property: "lockRotation"; to: -18; duration: 45; easing.type: Easing.OutQuad }
            NumberAnimation { target: root; property: "lockRotation"; to: 16; duration: 52; easing.type: Easing.InOutQuad }
            NumberAnimation { target: root; property: "lockRotation"; to: -8; duration: 52; easing.type: Easing.InOutQuad }
            NumberAnimation { target: root; property: "lockRotation"; to: 0; duration: 60; easing.type: Easing.OutBack }
        }

        SequentialAnimation {
            NumberAnimation { target: root; property: "errorFlash"; to: 1.0; duration: 60; easing.type: Easing.OutQuad }
            NumberAnimation { target: root; property: "errorFlash"; to: 0.25; duration: 320; easing.type: Easing.OutCubic }
        }
    }

    // ── KINETIC PORTAL COLLAPSE BACK TO DYNAMIC ISLAND ON UNLOCK ─────────────
    SequentialAnimation {
        id: unlockShrinkAnim

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "unlockShrinkProgress"
                from: 0.0
                to: 1.0
                duration: 340
                easing.type: Easing.InOutQuart
            }
        }

        ScriptAction {
            script: {
                sessionLock.locked = false
                quitTimer.start()
            }
        }
    }

    Timer {
        id: quitTimer
        interval: 120
        repeat: false
        onTriggered: Qt.quit()
    }

    function attemptUnlock() {
        if (root.verifying || root.unlocked) return
        if (root.passwordBuffer.length === 0) {
            root.authError = true
            root.statusMessage = "PLEASE ENTER YOUR PASSWORD"
            wrongPasswordAnim.restart()
            return
        }
        root.authError = false
        root.errorFlash = 0.0
        root.statusMessage = ""
        root.verifying = true

        if (pam.active) {
            pam.abort()
        }

        if (!pam.start()) {
            root.verifying = false
            root.authError = true
            root.statusMessage = "COULD NOT START AUTHENTICATION"
            wrongPasswordAnim.restart()
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: true

        WlSessionLockSurface {
            id: surface
            color: "transparent"

            function safeRefreshGlass() {
                if (!root.unlocked && surface.visible && wallpaperImage.status === Image.Ready && glassCapture && glassCapture.sourceItem) {
                    glassCapture.scheduleUpdate()
                }
            }

            Connections {
                target: root
                function onRequestFocusInput() {
                    if (!root.unlocked && passwordField) passwordField.forceActiveFocus()
                }
                function onRequestGlassRefresh() {
                    surface.safeRefreshGlass()
                }
            }

            Component.onCompleted: {
                if (!root.unlocked) passwordField.forceActiveFocus()
            }

            Item {
                id: scene
                anchors.fill: parent
                opacity: root.sceneFadeOut

                MouseArea {
                    anchors.fill: parent
                    onClicked: passwordField.forceActiveFocus()
                }

                // ── DYNAMIC ISLAND EXPANDING / SHRINKING PORTAL ──────────────────
                Item {
                    id: islandMorphCard
                    x: Math.round((surface.width - root.islandCurrentWidth) / 2)
                    y: Math.round(root.islandCurrentY)
                    width: Math.round(root.islandCurrentWidth)
                    height: Math.round(root.islandCurrentHeight)
                    clip: true

                    // Solid Obsidian Background of the Dynamic Island (visible when collapsed or near-collapsed)
                    Rectangle {
                        id: islandBackground
                        anchors.fill: parent
                        radius: root.islandCurrentRadius
                        color: Theme.alpha(Theme.surface, 0.96)
                        opacity: Math.max(0.0, 1.0 - root.islandProgress * 2.6)
                        antialiasing: true
                    }

                    // Futuristic Luminous Aperture Rim + Optical Horizon Sweep during morph
                    Rectangle {
                        z: 20
                        anchors.fill: parent
                        radius: root.islandCurrentRadius
                        color: "transparent"
                        border.width: root.portalRimStrength > 0.02 ? 1.8 : 0
                        border.color: Theme.alpha(Theme.accent, 0.72 * root.portalRimStrength)
                        visible: root.portalRimStrength > 0.02
                        antialiasing: true

                        // Subtle horizontal optical scanner line gliding along the leading aperture edge
                        Rectangle {
                            width: parent.width
                            height: 2
                            y: Math.round((parent.height - height) * (root.unlocked ? (1.0 - root.unlockShrinkProgress) : root.islandEntranceProgress))
                            visible: root.portalRimStrength > 0.05
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: "transparent" }
                                GradientStop { position: 0.25; color: Theme.alpha(Theme.accent, 0.55 * root.portalRimStrength) }
                                GradientStop { position: 0.50; color: Theme.alpha(Theme.primary, 0.90 * root.portalRimStrength) }
                                GradientStop { position: 0.75; color: Theme.alpha(Theme.accent, 0.55 * root.portalRimStrength) }
                                GradientStop { position: 1.0; color: "transparent" }
                            }
                        }
                    }

                    // Content viewport anchored to full screen coordinate space
                    Item {
                        id: contentWrapper
                        x: -islandMorphCard.x
                        y: -islandMorphCard.y
                        width: (surface && surface.width > 0) ? surface.width : 1920
                        height: (surface && surface.height > 0) ? surface.height : 1080

                        // Cached Static Wallpaper Backdrop with smooth dynamic blur
                        Item {
                            id: backdrop
                            anchors.fill: parent
                            opacity: root.unlocked
                                ? Math.max(0.0, 1.0 - root.unlockShrinkProgress * 2.2)
                                : root.islandProgress

                            Rectangle {
                                anchors.fill: parent
                                color: Theme.background
                            }

                            Image {
                                id: wallpaperImage
                                anchors.fill: parent
                                source: "file://" + root.homeDir + "/.hyprconf/hypr/.cache/current_wallpaper.png?t=" + root.wallpaperTimestamp
                                cache: false
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                                asynchronous: true
                                sourceSize: Qt.size((surface && surface.width > 0) ? surface.width : 1920, (surface && surface.height > 0) ? surface.height : 1080)

                                onStatusChanged: {
                                    if (status === Image.Ready) {
                                        surface.safeRefreshGlass()
                                    }
                                }

                                layer.enabled: true
                                layer.effect: MultiEffect {
                                    readonly property real blurVal: (root.cfg && root.cfg.backdrop && root.cfg.backdrop.blur !== undefined) ? root.cfg.backdrop.blur : 0.0
                                    readonly property real dimVal: (root.cfg && root.cfg.backdrop && root.cfg.backdrop.dimming !== undefined) ? root.cfg.backdrop.dimming : 0.0

                                    blurEnabled: blurVal > 0.001
                                    blur: blurVal
                                    blurMax: 32
                                    brightness: -dimVal
                                    saturation: 0.0
                                    contrast: 0.0
                                    onBlurChanged: surface.safeRefreshGlass()
                                    onBrightnessChanged: surface.safeRefreshGlass()
                                }
                            }

                            // Optional subtle dark vignette (only visible when vignette > 0)
                            Rectangle {
                                anchors.fill: parent
                                readonly property real vigVal: (root.cfg && root.cfg.backdrop && root.cfg.backdrop.vignette !== undefined) ? root.cfg.backdrop.vignette : 0.0
                                visible: vigVal > 0.001
                                opacity: root.islandProgress
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, vigVal * 0.40) }
                                    GradientStop { position: 0.4; color: Qt.rgba(0, 0, 0, 0.0) }
                                    GradientStop { position: 0.6; color: Qt.rgba(0, 0, 0, 0.0) }
                                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, vigVal * 0.60) }
                                }
                            }
                        }

                // Modules Area Container (Freeform & Reactive Placement)
                Item {
                    id: modulesContainer
                    anchors.fill: parent
                    opacity: (1.0 - root.uiHideProgress) * (root.unlocked ? Math.max(0.0, 1.0 - root.unlockShrinkProgress * 2.1) : Math.max(0.0, (root.islandEntranceProgress - 0.12) / 0.88))
                    visible: opacity > 0.01

                    transform: [
                        Translate {
                            y: root.unlocked
                                ? (-root.unlockShrinkProgress * 140)
                                : ((1.0 - root.islandEntranceProgress) * -28)
                        },
                        Scale {
                            origin.x: ((typeof surface !== "undefined" && surface && surface.width > 0) ? surface.width : 1920) / 2
                            origin.y: root.islandCollapsedHeight / 2 + root.islandTopMargin
                            xScale: root.unlocked ? Math.max(0.58, 1.0 - root.unlockShrinkProgress * 0.42) : (0.90 + root.islandEntranceProgress * 0.10)
                            yScale: root.unlocked ? Math.max(0.58, 1.0 - root.unlockShrinkProgress * 0.42) : (0.90 + root.islandEntranceProgress * 0.10)
                        }
                    ]

                    readonly property real containerW: modulesContainer.width > 0 ? modulesContainer.width : ((typeof surface !== "undefined" && surface && surface.width > 0) ? surface.width : 1920)
                    readonly property real containerH: modulesContainer.height > 0 ? modulesContainer.height : ((typeof surface !== "undefined" && surface && surface.height > 0) ? surface.height : 1080)

                    function getModuleX(key, defaultNormX, itemWidth) {
                        var p = (root.cfg && root.cfg.positions && root.cfg.positions[key]) ? root.cfg.positions[key] : null
                        var nx = (p && p.x !== undefined) ? p.x : defaultNormX
                        return Math.round(nx * containerW - itemWidth / 2)
                    }

                    function getModuleY(key, defaultNormY, itemHeight) {
                        var p = (root.cfg && root.cfg.positions && root.cfg.positions[key]) ? root.cfg.positions[key] : null
                        var ny = (p && p.y !== undefined) ? p.y : defaultNormY
                        return Math.round(ny * containerH - itemHeight / 2)
                    }

                    function getModuleScale(key, defaultScale) {
                        var p = (root.cfg && root.cfg.positions && root.cfg.positions[key]) ? root.cfg.positions[key] : null
                        var sc = (p && p.scale !== undefined && p.scale > 0) ? p.scale : (defaultScale || 1.0)
                        return Math.max(0.4, Math.min(3.0, sc))
                    }

                    function parseFontWeight(w, fallback) {
                        if (!w) return fallback !== undefined ? fallback : Font.Normal
                        var s = String(w).toLowerCase()
                        if (s === "thin" || s === "100") return Font.Thin
                        if (s === "extralight" || s === "200") return Font.ExtraLight
                        if (s === "light" || s === "300") return Font.Light
                        if (s === "medium" || s === "500") return Font.Medium
                        if (s === "demibold" || s === "semibold" || s === "600") return Font.DemiBold
                        if (s === "bold" || s === "700") return Font.Bold
                        if (s === "extrabold" || s === "800") return Font.ExtraBold
                        if (s === "black" || s === "900") return Font.Black
                        return Font.Normal
                    }

                    function parseToneColor(tone, fallback) {
                        if (!tone) return fallback
                        var t = String(tone).toLowerCase()
                        if (t === "accent") return Theme.accent
                        if (t === "primary") return Theme.primary
                        if (t === "foreground") return Theme.foreground
                        if (t === "muted") return Theme.muted || Theme.alpha(Theme.foreground, 0.60)
                        if (t === "on_primary") return Theme.on_primary
                        if (t.startsWith("#")) return t
                        return fallback
                    }

                    // 1. Clock & AM/PM & Date Module (Granular Adobe Studio Presets)
                    Item {
                        id: clockModule

                        property real sepBlinkOpacity: 1.0

                        SequentialAnimation on sepBlinkOpacity {
                            loops: Animation.Infinite
                            running: Boolean(root.cfg && root.cfg.clock && root.cfg.clock.separator_blinking)
                            NumberAnimation { from: 1.0; to: 0.20; duration: 500; easing.type: Easing.InOutQuad }
                            NumberAnimation { from: 0.20; to: 1.0; duration: 500; easing.type: Easing.InOutQuad }
                        }

                        function parseFontWeight(w, fallback) {
                            if (!w) return fallback !== undefined ? fallback : Font.Normal
                            var s = String(w).toLowerCase()
                            if (s === "thin" || s === "100") return Font.Thin
                            if (s === "extralight" || s === "200") return Font.ExtraLight
                            if (s === "light" || s === "300") return Font.Light
                            if (s === "medium" || s === "500") return Font.Medium
                            if (s === "demibold" || s === "semibold" || s === "600") return Font.DemiBold
                            if (s === "bold" || s === "700") return Font.Bold
                            if (s === "extrabold" || s === "800") return Font.ExtraBold
                            if (s === "black" || s === "900") return Font.Black
                            return Font.Normal
                        }

                        function parseToneColor(tone, fallback) {
                            if (!tone) return fallback
                            var t = String(tone).toLowerCase()
                            if (t === "accent") return Theme.accent
                            if (t === "primary") return Theme.primary
                            if (t === "foreground") return Theme.foreground
                            if (t === "muted") return Theme.muted || Theme.alpha(Theme.foreground, 0.60)
                            if (t === "on_primary") return Theme.on_primary
                            if (t.startsWith("#")) return t
                            return fallback
                        }

                        readonly property real clockPx: (root.cfg && root.cfg.clock && root.cfg.clock.size) ? root.cfg.clock.size : 84

                        // Granular Properties
                        readonly property string hFont: (root.cfg && root.cfg.clock && root.cfg.clock.hours_font_family) ? root.cfg.clock.hours_font_family : (root.clockPreset === "mono_telemetry" ? "JetBrainsMono Nerd Font" : "Outfit")
                        readonly property int hWeight: parseFontWeight((root.cfg && root.cfg.clock && root.cfg.clock.hours_weight) ? root.cfg.clock.hours_weight : (root.clockPreset === "editorial_split" ? "Black" : (root.clockPreset === "classic" ? (root.cfg.clock.weight || "Bold") : "Bold")), Font.Bold)
                        readonly property color hColor: parseToneColor((root.cfg && root.cfg.clock && root.cfg.clock.hours_color_mode) ? root.cfg.clock.hours_color_mode : (root.clockPreset === "classic" ? "accent" : "foreground"), Theme.foreground)
                        readonly property real hSpacing: (root.cfg && root.cfg.clock && root.cfg.clock.hours_letter_spacing !== undefined) ? root.cfg.clock.hours_letter_spacing : (root.clockPreset === "editorial_split" ? -1.5 : (root.clockPreset === "classic" ? 2.0 : 1.0))

                        readonly property string mFont: (root.cfg && root.cfg.clock && root.cfg.clock.minutes_font_family) ? root.cfg.clock.minutes_font_family : hFont
                        readonly property int mWeight: parseFontWeight((root.cfg && root.cfg.clock && root.cfg.clock.minutes_weight) ? root.cfg.clock.minutes_weight : (root.clockPreset === "editorial_split" ? "Light" : (root.clockPreset === "classic" ? (root.cfg.clock.weight || "Light") : "Light")), Font.Light)
                        readonly property color mColor: parseToneColor((root.cfg && root.cfg.clock && root.cfg.clock.minutes_color_mode) ? root.cfg.clock.minutes_color_mode : "accent", Theme.accent)
                        readonly property real mRatio: (root.cfg && root.cfg.clock && root.cfg.clock.minutes_size_ratio !== undefined) ? root.cfg.clock.minutes_size_ratio : 1.0
                        readonly property real mSpacing: (root.cfg && root.cfg.clock && root.cfg.clock.minutes_letter_spacing !== undefined) ? root.cfg.clock.minutes_letter_spacing : (root.clockPreset === "editorial_split" ? 0.5 : 1.0)

                        readonly property string sepGlyph: (root.cfg && root.cfg.clock && root.cfg.clock.separator_glyph !== undefined) ? root.cfg.clock.separator_glyph : ":"
                        readonly property real sepRatio: (root.cfg && root.cfg.clock && root.cfg.clock.separator_size_ratio !== undefined) ? root.cfg.clock.separator_size_ratio : 0.85
                        readonly property color sepColor: parseToneColor((root.cfg && root.cfg.clock && root.cfg.clock.separator_color_mode) ? root.cfg.clock.separator_color_mode : (root.clockPreset === "mono_telemetry" ? "foreground" : "accent"), Theme.accent)

                        readonly property bool hasLine: (root.cfg && root.cfg.clock && root.cfg.clock.show_line !== undefined) ? root.cfg.clock.show_line : (root.clockPreset === "editorial_split" || root.clockPreset === "mono_telemetry")
                        readonly property string lineOrient: (root.cfg && root.cfg.clock && root.cfg.clock.line_orientation) ? root.cfg.clock.line_orientation : (root.clockPreset === "mono_telemetry" ? "horizontal" : "vertical")
                        readonly property real lineThick: (root.cfg && root.cfg.clock && root.cfg.clock.line_thickness !== undefined) ? root.cfg.clock.line_thickness : (root.clockPreset === "mono_telemetry" ? 1 : 2)
                        readonly property real lineLen: (root.cfg && root.cfg.clock && root.cfg.clock.line_length !== undefined) ? root.cfg.clock.line_length : (root.clockPreset === "mono_telemetry" ? 180 : Math.max(36, clockPx * 0.72))
                        readonly property real lineRad: (root.cfg && root.cfg.clock && root.cfg.clock.line_radius !== undefined) ? root.cfg.clock.line_radius : 1
                        readonly property string lineStyle: (root.cfg && root.cfg.clock && root.cfg.clock.line_style) ? root.cfg.clock.line_style : "gradient"
                        readonly property color lineColor: parseToneColor((root.cfg && root.cfg.clock && root.cfg.clock.line_color_mode) ? root.cfg.clock.line_color_mode : "accent", Theme.accent)

                        readonly property bool hasCircle: (root.cfg && root.cfg.clock && root.cfg.clock.show_circle !== undefined) ? root.cfg.clock.show_circle : (root.clockPreset === "minimal_pill")
                        readonly property real circleSize: (root.cfg && root.cfg.clock && root.cfg.clock.circle_size !== undefined) ? root.cfg.clock.circle_size : 8
                        readonly property string circleStyle: (root.cfg && root.cfg.clock && root.cfg.clock.circle_style) ? root.cfg.clock.circle_style : "solid"
                        readonly property color circleColor: parseToneColor((root.cfg && root.cfg.clock && root.cfg.clock.circle_color_mode) ? root.cfg.clock.circle_color_mode : "accent", Theme.accent)
                        readonly property string circlePos: (root.cfg && root.cfg.clock && root.cfg.clock.circle_position) ? root.cfg.clock.circle_position : "left"

                        readonly property string ampmStyle: (root.cfg && root.cfg.clock && root.cfg.clock.am_pm_style) ? root.cfg.clock.am_pm_style : (root.clockPreset === "mono_telemetry" ? "bracketed" : "text")
                        readonly property string ampmFont: (root.cfg && root.cfg.clock && root.cfg.clock.am_pm_font_family) ? root.cfg.clock.am_pm_font_family : (root.clockPreset === "mono_telemetry" ? "JetBrainsMono Nerd Font" : "Outfit")
                        readonly property int ampmWeight: parseFontWeight((root.cfg && root.cfg.clock && root.cfg.clock.am_pm_weight) ? root.cfg.clock.am_pm_weight : "Bold", Font.Bold)
                        readonly property real ampmSize: (root.cfg && root.cfg.clock && root.cfg.clock.am_pm_size !== undefined) ? root.cfg.clock.am_pm_size : (root.clockPreset === "classic" ? 18 : 12)
                        readonly property color ampmColor: parseToneColor((root.cfg && root.cfg.clock && root.cfg.clock.am_pm_color_mode) ? root.cfg.clock.am_pm_color_mode : "accent", Theme.accent)

                        readonly property string dFmt: (root.cfg && root.cfg.date && root.cfg.date.format) ? root.cfg.date.format : (root.clockPreset === "editorial_split" ? "split_lines" : (root.clockPreset === "mono_telemetry" ? "iso" : (root.clockPreset === "minimal_pill" ? "compact" : "long")))
                        readonly property string dFont: (root.cfg && root.cfg.date && root.cfg.date.font_family) ? root.cfg.date.font_family : (root.clockPreset === "mono_telemetry" ? "JetBrainsMono Nerd Font" : "Outfit")
                        readonly property int dWeight: parseFontWeight((root.cfg && root.cfg.date && root.cfg.date.weight) ? root.cfg.date.weight : "Medium", Font.Medium)
                        readonly property real dSize: (root.cfg && root.cfg.date && root.cfg.date.size !== undefined) ? root.cfg.date.size : (root.clockPreset === "minimal_pill" ? 15 : 13)
                        readonly property real dSpacing: (root.cfg && root.cfg.date && root.cfg.date.letter_spacing !== undefined) ? root.cfg.date.letter_spacing : (root.clockPreset === "editorial_split" ? 2.2 : (root.clockPreset === "classic" ? 4.0 : 1.8))
                        readonly property bool dUpper: (root.cfg && root.cfg.date && root.cfg.date.uppercase !== undefined) ? root.cfg.date.uppercase : (root.clockPreset !== "minimal_pill")
                        readonly property color dColor: parseToneColor((root.cfg && root.cfg.date && root.cfg.date.color_mode) ? root.cfg.date.color_mode : "foreground", Theme.alpha(Theme.foreground, 0.75))

                        readonly property real surfRad: (root.cfg && root.cfg.clock && root.cfg.clock.surface_radius !== undefined) ? root.cfg.clock.surface_radius : (root.clockPreset === "minimal_pill" ? height / 2 : 20)
                        readonly property real surfOp: Theme.hyprBlurEnabled ? (((root.cfg && root.cfg.clock && root.cfg.clock.surface_opacity !== undefined) ? root.cfg.clock.surface_opacity : 0.55) * Theme.hyprOpacity) : Theme.hyprOpacity
                        readonly property real surfBw: (root.cfg && root.cfg.clock && root.cfg.clock.surface_border_width !== undefined) ? root.cfg.clock.surface_border_width : 1
                        readonly property bool surfSpec: (root.cfg && root.cfg.clock && root.cfg.clock.surface_specular !== undefined) ? root.cfg.clock.surface_specular : true

                        width: {
                            if (root.clockPreset === "editorial_split") return splitLockRow.implicitWidth + 20
                            if (root.clockPreset === "mono_telemetry") return monoLockCol.implicitWidth + 24
                            if (root.clockPreset === "minimal_pill") return minimalLockRow.implicitWidth + 44
                            return Math.max(timeRow.implicitWidth, dateText.implicitWidth) + 16
                        }
                        height: {
                            if (root.clockPreset === "editorial_split") return splitLockRow.implicitHeight + 16
                            if (root.clockPreset === "mono_telemetry") return monoLockCol.implicitHeight + 16
                            if (root.clockPreset === "minimal_pill") return minimalLockRow.implicitHeight + 22
                            return clockCol.implicitHeight + 12
                        }
                        x: modulesContainer.getModuleX("clock", 0.50, width)
                        y: modulesContainer.getModuleY("clock", 0.18, height)
                        scale: modulesContainer.getModuleScale("clock", 1.0)
                        transformOrigin: Item.Center
                        visible: (root.cfg && root.cfg.clock) ? (root.cfg.clock.enabled !== false) : true

                        // Obsidian Glass Surface Plate
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: root.clockPreset === "minimal_pill" ? 0 : -10
                            radius: clockModule.surfRad
                            clip: true
                            visible: root.clockPreset === "minimal_pill"
                                     ? (Boolean(root.cfg && root.cfg.widget_backgrounds && root.cfg.widget_backgrounds.clock !== false))
                                     : Boolean(root.cfg && root.cfg.widget_backgrounds && root.cfg.widget_backgrounds.clock)
                            color: Theme.alpha(Theme.mix(Theme.background, Theme.surface, 0.55), clockModule.surfOp)
                            border.width: clockModule.surfBw
                            border.color: Theme.alpha(Theme.foreground, 0.16)
                            z: -1

                            Rectangle {
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                height: 1
                                visible: clockModule.surfSpec
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: "transparent" }
                                    GradientStop { position: 0.5; color: Theme.alpha(Theme.foreground, 0.25) }
                                    GradientStop { position: 1.0; color: "transparent" }
                                }
                            }
                        }

                        // ── PRESET 1: CLASSIC ────────────────────────────────
                        Column {
                            id: clockCol
                            anchors.centerIn: parent
                            spacing: 6
                            visible: root.clockPreset === "classic"

                            Row {
                                id: timeRow
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 8

                                // Left Accent Circle
                                Rectangle {
                                    visible: clockModule.hasCircle && clockModule.circlePos === "left"
                                    width: clockModule.circleSize; height: clockModule.circleSize
                                    radius: width / 2
                                    color: clockModule.circleStyle === "outline" ? "transparent" : clockModule.circleColor
                                    border.width: clockModule.circleStyle === "outline" ? 1.5 : 0
                                    border.color: clockModule.circleColor
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    id: timeText
                                    text: root.hoursStr
                                    color: clockModule.hColor
                                    font.family: clockModule.hFont
                                    font.pixelSize: clockModule.clockPx
                                    font.weight: clockModule.hWeight
                                    font.letterSpacing: clockModule.hSpacing
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: clockModule.sepGlyph
                                    color: clockModule.sepColor
                                    font.family: clockModule.hFont
                                    font.pixelSize: Math.round(clockModule.clockPx * clockModule.sepRatio)
                                    font.weight: Font.Light
                                    opacity: clockModule.sepBlinkOpacity
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: -2
                                    visible: clockModule.sepGlyph.length > 0
                                }

                                Text {
                                    text: root.minutesStr
                                    color: clockModule.mColor
                                    font.family: clockModule.mFont
                                    font.pixelSize: Math.round(clockModule.clockPx * clockModule.mRatio)
                                    font.weight: clockModule.mWeight
                                    font.letterSpacing: clockModule.mSpacing
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                // Right Accent Circle
                                Rectangle {
                                    visible: clockModule.hasCircle && clockModule.circlePos === "right"
                                    width: clockModule.circleSize; height: clockModule.circleSize
                                    radius: width / 2
                                    color: clockModule.circleStyle === "outline" ? "transparent" : clockModule.circleColor
                                    border.width: clockModule.circleStyle === "outline" ? 1.5 : 0
                                    border.color: clockModule.circleColor
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                // AM/PM Marker
                                Rectangle {
                                    visible: (root.cfg && root.cfg.clock) ? (!root.cfg.clock.format_24h && root.cfg.clock.show_am_pm) : true
                                    anchors.bottom: timeText.bottom
                                    anchors.bottomMargin: 12
                                    height: clockModule.ampmStyle === "pill" ? 22 : ampmClassicLiveTxt.implicitHeight
                                    width: clockModule.ampmStyle === "pill" ? (ampmClassicLiveTxt.implicitWidth + 14) : ampmClassicLiveTxt.implicitWidth
                                    radius: 11
                                    color: clockModule.ampmStyle === "pill" ? Theme.alpha(clockModule.ampmColor, 0.20) : "transparent"
                                    border.width: clockModule.ampmStyle === "pill" ? 1 : 0
                                    border.color: Theme.alpha(clockModule.ampmColor, 0.50)

                                    Text {
                                        id: ampmClassicLiveTxt
                                        anchors.centerIn: parent
                                        text: clockModule.ampmStyle === "bracketed" ? ("[ " + root.amPmStr + " ]") : root.amPmStr
                                        color: clockModule.ampmColor
                                        font.family: clockModule.ampmFont
                                        font.pixelSize: clockModule.ampmSize
                                        font.weight: clockModule.ampmWeight
                                        font.letterSpacing: 1.5
                                    }
                                }
                            }

                            // Divider Line (horizontal)
                            Rectangle {
                                visible: clockModule.hasLine && clockModule.lineOrient === "horizontal"
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: clockModule.lineLen
                                height: clockModule.lineThick
                                radius: clockModule.lineRad
                                color: clockModule.lineStyle === "solid" ? clockModule.lineColor : "transparent"
                                gradient: clockModule.lineStyle === "gradient" ? classicLineLiveGrad : null
                                Gradient {
                                    id: classicLineLiveGrad
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: "transparent" }
                                    GradientStop { position: 0.5; color: clockModule.lineColor }
                                    GradientStop { position: 1.0; color: "transparent" }
                                }
                            }

                            // Refined Date Line
                            Text {
                                id: dateText
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: (root.cfg && root.cfg.date) ? (root.cfg.date.enabled !== false) : true
                                text: {
                                    var d = root.now
                                    var isUp = clockModule.dUpper
                                    var fmt = clockModule.dFmt
                                    var str = ""
                                    if (fmt === "compact") str = Qt.formatDateTime(d, "ddd, MMM d")
                                    else if (fmt === "iso") str = Qt.formatDateTime(d, "yyyy-MM-dd") + " // " + Qt.formatDateTime(d, "ddd").toUpperCase()
                                    else if (fmt === "minimal") str = Qt.formatDateTime(d, "MMM d")
                                    else str = Qt.formatDateTime(d, "dddd, MMMM d")
                                    return isUp ? str.toUpperCase() : str
                                }
                                color: clockModule.dColor
                                font.family: clockModule.dFont
                                font.pixelSize: clockModule.dSize
                                font.weight: clockModule.dWeight
                                font.letterSpacing: clockModule.dSpacing
                            }
                        }

                        // ── PRESET 2: EDITORIAL SPLIT ────────────────────────
                        Row {
                            id: splitLockRow
                            anchors.centerIn: parent
                            spacing: 16
                            visible: root.clockPreset === "editorial_split"

                            // Left Circle
                            Rectangle {
                                visible: clockModule.hasCircle && clockModule.circlePos === "left"
                                width: clockModule.circleSize; height: clockModule.circleSize
                                radius: width / 2
                                color: clockModule.circleStyle === "outline" ? "transparent" : clockModule.circleColor
                                border.width: clockModule.circleStyle === "outline" ? 1.5 : 0
                                border.color: clockModule.circleColor
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4

                                Text {
                                    text: root.hoursStr
                                    color: clockModule.hColor
                                    font.family: clockModule.hFont
                                    font.pixelSize: clockModule.clockPx
                                    font.weight: clockModule.hWeight
                                    font.letterSpacing: clockModule.hSpacing
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: clockModule.sepGlyph
                                    color: clockModule.sepColor
                                    font.family: clockModule.hFont
                                    font.pixelSize: Math.round(clockModule.clockPx * clockModule.sepRatio)
                                    font.weight: Font.Light
                                    opacity: clockModule.sepBlinkOpacity
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.verticalCenterOffset: -3
                                    visible: clockModule.sepGlyph.length > 0
                                }

                                Text {
                                    text: root.minutesStr
                                    color: clockModule.mColor
                                    font.family: clockModule.mFont
                                    font.pixelSize: Math.round(clockModule.clockPx * clockModule.mRatio)
                                    font.weight: clockModule.mWeight
                                    font.letterSpacing: clockModule.mSpacing
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            // Divider Line (vertical)
                            Rectangle {
                                visible: clockModule.hasLine
                                width: clockModule.lineOrient === "vertical" ? clockModule.lineThick : clockModule.lineLen
                                height: clockModule.lineOrient === "vertical" ? clockModule.lineLen : clockModule.lineThick
                                radius: clockModule.lineRad
                                anchors.verticalCenter: parent.verticalCenter
                                color: clockModule.lineStyle === "solid" ? clockModule.lineColor : "transparent"
                                gradient: clockModule.lineStyle === "gradient" ? splitLiveVertGrad : null
                                Gradient {
                                    id: splitLiveVertGrad
                                    orientation: Gradient.Vertical
                                    GradientStop { position: 0.0; color: clockModule.lineColor }
                                    GradientStop { position: 1.0; color: Theme.alpha(clockModule.lineColor, 0.20) }
                                }
                            }

                            // Stacked Side Metadata (AM/PM & Date)
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3
                                visible: ((root.cfg && root.cfg.date) ? (root.cfg.date.enabled !== false) : true) || ((root.cfg && root.cfg.clock) ? (!root.cfg.clock.format_24h && root.cfg.clock.show_am_pm) : true)

                                // AM/PM
                                Rectangle {
                                    visible: (root.cfg && root.cfg.clock) ? (!root.cfg.clock.format_24h && root.cfg.clock.show_am_pm) : true
                                    height: clockModule.ampmStyle === "pill" ? 20 : ampmLiveSplitTxt.implicitHeight
                                    width: clockModule.ampmStyle === "pill" ? (ampmLiveSplitTxt.implicitWidth + 12) : ampmLiveSplitTxt.implicitWidth
                                    radius: 10
                                    color: clockModule.ampmStyle === "pill" ? Theme.alpha(clockModule.ampmColor, 0.20) : "transparent"
                                    border.width: clockModule.ampmStyle === "pill" ? 1 : 0
                                    border.color: Theme.alpha(clockModule.ampmColor, 0.50)

                                    Text {
                                        id: ampmLiveSplitTxt
                                        anchors.centerIn: parent
                                        text: clockModule.ampmStyle === "bracketed" ? ("[ " + root.amPmStr + " ]") : root.amPmStr
                                        color: clockModule.ampmColor
                                        font.family: clockModule.ampmFont
                                        font.pixelSize: clockModule.ampmSize
                                        font.weight: clockModule.ampmWeight
                                        font.letterSpacing: 1.5
                                    }
                                }

                                // Date Part 1 (Day)
                                Text {
                                    visible: (root.cfg && root.cfg.date) ? (root.cfg.date.enabled !== false) : true
                                    text: {
                                        var d = root.now
                                        var isUp = clockModule.dUpper
                                        var fmt = clockModule.dFmt
                                        if (fmt === "split_lines") {
                                            return isUp ? root.dayUpperStr : Qt.formatDateTime(d, "dddd")
                                        }
                                        return isUp ? Qt.formatDateTime(d, "dddd, MMM d").toUpperCase() : Qt.formatDateTime(d, "dddd, MMM d")
                                    }
                                    color: clockModule.dColor
                                    font.family: clockModule.dFont
                                    font.pixelSize: clockModule.dSize
                                    font.weight: clockModule.dWeight
                                    font.letterSpacing: clockModule.dSpacing
                                }

                                // Date Part 2 (Month & Day, for split_lines)
                                Text {
                                    visible: ((root.cfg && root.cfg.date) ? (root.cfg.date.enabled !== false) : true) && clockModule.dFmt === "split_lines"
                                    text: {
                                        var d = root.now
                                        var isUp = clockModule.dUpper
                                        return isUp ? root.monthDayStr : Qt.formatDateTime(d, "dd MMM")
                                    }
                                    color: Theme.alpha(clockModule.dColor, 0.70)
                                    font.family: clockModule.dFont
                                    font.pixelSize: Math.max(10, clockModule.dSize - 1)
                                    font.weight: Font.Medium
                                    font.letterSpacing: clockModule.dSpacing
                                }
                            }

                            // Right Circle
                            Rectangle {
                                visible: clockModule.hasCircle && clockModule.circlePos === "right"
                                width: clockModule.circleSize; height: clockModule.circleSize
                                radius: width / 2
                                color: clockModule.circleStyle === "outline" ? "transparent" : clockModule.circleColor
                                border.width: clockModule.circleStyle === "outline" ? 1.5 : 0
                                border.color: clockModule.circleColor
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        // ── PRESET 3: MONO TELEMETRY ─────────────────────────
                        Column {
                            id: monoLockCol
                            anchors.centerIn: parent
                            spacing: 6
                            visible: root.clockPreset === "mono_telemetry"

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: (root.cfg && root.cfg.clock) ? (!root.cfg.clock.format_24h && root.cfg.clock.show_am_pm) : true
                                text: "[ LOCAL // " + root.amPmStr + " ]"
                                color: Theme.alpha(clockModule.ampmColor, 0.88)
                                font.family: clockModule.ampmFont
                                font.pixelSize: clockModule.ampmSize
                                font.weight: Font.Bold
                                font.letterSpacing: 1.8
                            }

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 2

                                Text {
                                    text: root.hoursStr
                                    color: clockModule.hColor
                                    font.family: clockModule.hFont
                                    font.pixelSize: clockModule.clockPx
                                    font.weight: clockModule.hWeight
                                    font.letterSpacing: clockModule.hSpacing
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: clockModule.sepGlyph
                                    color: clockModule.sepColor
                                    font.family: clockModule.hFont
                                    font.pixelSize: Math.round(clockModule.clockPx * clockModule.sepRatio)
                                    font.weight: clockModule.hWeight
                                    opacity: clockModule.sepBlinkOpacity
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: clockModule.sepGlyph.length > 0
                                }

                                Text {
                                    text: root.minutesStr
                                    color: clockModule.mColor
                                    font.family: clockModule.mFont
                                    font.pixelSize: Math.round(clockModule.clockPx * clockModule.mRatio)
                                    font.weight: clockModule.mWeight
                                    font.letterSpacing: clockModule.mSpacing
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            Rectangle {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: clockModule.lineLen
                                height: clockModule.lineThick
                                visible: clockModule.hasLine
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: "transparent" }
                                    GradientStop { position: 0.5; color: clockModule.lineColor }
                                    GradientStop { position: 1.0; color: "transparent" }
                                }
                            }

                            Text {
                                id: monoDateTxt
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: (root.cfg && root.cfg.date) ? (root.cfg.date.enabled !== false) : true
                                text: root.isoDateStr
                                color: clockModule.dColor
                                font.family: clockModule.dFont
                                font.pixelSize: clockModule.dSize
                                font.weight: clockModule.dWeight
                                font.letterSpacing: clockModule.dSpacing
                            }
                        }

                        // ── PRESET 4: MINIMAL PILL ───────────────────────────
                        Row {
                            id: minimalLockRow
                            anchors.centerIn: parent
                            spacing: 12
                            visible: root.clockPreset === "minimal_pill"

                            Rectangle {
                                width: clockModule.circleSize; height: clockModule.circleSize
                                radius: width / 2
                                color: clockModule.circleColor
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Text {
                                    text: root.hoursStr
                                    color: clockModule.hColor
                                    font.family: clockModule.hFont
                                    font.pixelSize: Math.max(26, Math.round(clockModule.clockPx * 0.52))
                                    font.weight: clockModule.hWeight
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: clockModule.sepGlyph
                                    color: clockModule.sepColor
                                    font.family: clockModule.hFont
                                    font.pixelSize: Math.max(24, Math.round(clockModule.clockPx * 0.48))
                                    font.weight: Font.Light
                                    opacity: clockModule.sepBlinkOpacity
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: clockModule.sepGlyph.length > 0
                                }

                                Text {
                                    text: root.minutesStr
                                    color: clockModule.mColor
                                    font.family: clockModule.mFont
                                    font.pixelSize: Math.max(26, Math.round(clockModule.clockPx * 0.52 * clockModule.mRatio))
                                    font.weight: clockModule.mWeight
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            Text {
                                visible: (root.cfg && root.cfg.clock) ? (!root.cfg.clock.format_24h && root.cfg.clock.show_am_pm) : true
                                text: root.amPmStr
                                color: clockModule.ampmColor
                                font.family: clockModule.ampmFont
                                font.pixelSize: clockModule.ampmSize
                                font.weight: Font.Bold
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Rectangle {
                                visible: (root.cfg && root.cfg.date) ? (root.cfg.date.enabled !== false) : true
                                width: 4
                                height: 4
                                radius: 2
                                color: Theme.alpha(Theme.foreground, 0.40)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                visible: (root.cfg && root.cfg.date) ? (root.cfg.date.enabled !== false) : true
                                text: root.compactDateStr
                                color: clockModule.dColor
                                font.family: clockModule.dFont
                                font.pixelSize: clockModule.dSize
                                font.weight: clockModule.dWeight
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }

                    // 2a. User Avatar Module (5 Selectable Avatar Themes + Reactive Animations)
                    Item {
                        id: userAvatarModule
                        readonly property real baseSize: (root.cfg && root.cfg.avatar && root.cfg.avatar.size) ? root.cfg.avatar.size : 116
                        readonly property string avTheme: (root.cfg && root.cfg.avatar && root.cfg.avatar.theme) ? root.cfg.avatar.theme : "celestial"
                        readonly property bool avShowBg: !(root.cfg && root.cfg.widget_backgrounds && root.cfg.widget_backgrounds.user_avatar === false)
                        readonly property color stateAccent: root.authError ? Theme.error : (root.verifying ? Theme.secondary : Theme.accent)
                        width: baseSize + 52
                        height: baseSize + 52
                        x: modulesContainer.getModuleX("user_avatar", 0.50, width)
                        y: modulesContainer.getModuleY("user_avatar", 0.38, height)
                        scale: modulesContainer.getModuleScale("user_avatar", 1.0)
                        transformOrigin: Item.Center
                        visible: ((root.cfg && root.cfg.avatar) ? root.cfg.avatar.enabled : true) &&
                                 ((root.cfg && root.cfg.modules) ? (root.cfg.modules.user_avatar !== false) : true)

                        Item {
                            id: avatarSection
                            anchors.centerIn: parent
                            width: userAvatarModule.baseSize + 52
                            height: userAvatarModule.baseSize + 52
                            scale: (0.88 + root.entranceProgress * 0.12) * (avatarHoverArea.containsMouse ? 1.04 : 1.0)
                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

                            // Layer 1: Ethereal Aurora Bloom (Shared subtle backing glow when enabled)
                            Rectangle {
                                anchors.centerIn: parent
                                width: userAvatarModule.baseSize + (userAvatarModule.avTheme === "pulse_wave" ? 30 : 20) + (root.ringGlowPulse * 20)
                                height: width
                                radius: userAvatarModule.avTheme === "monolith" ? 30 : width / 2
                                visible: (root.cfg && root.cfg.avatar) ? root.cfg.avatar.glow_enabled : true
                                opacity: userAvatarModule.avTheme === "monolith" ? (0.20 + root.ringGlowPulse * 0.18) : (0.32 + root.ringGlowPulse * 0.30)
                                color: root.authError
                                    ? Theme.alpha(Theme.error, 0.35 + root.errorFlash * 0.30)
                                    : (root.verifying ? Theme.secondary : Theme.accent)
                                Behavior on color { ColorAnimation { duration: 240 } }
                            }

                            // Layer 2: Keystroke Resonance Ripple Ring & PAM Unlock Halo
                            Rectangle {
                                anchors.centerIn: parent
                                width: userAvatarModule.baseSize + 16
                                height: userAvatarModule.baseSize + 16
                                radius: userAvatarModule.avTheme === "monolith" ? 26 : width / 2
                                scale: root.avatarRippleScale
                                opacity: root.avatarRippleOpacity
                                color: "transparent"
                                border.width: 2.0
                                border.color: Theme.accent
                            }

                            Rectangle {
                                anchors.centerIn: parent
                                width: userAvatarModule.baseSize + 18
                                height: userAvatarModule.baseSize + 18
                                radius: width / 2
                                scale: root.unlockRingScale
                                opacity: root.unlockRingOpacity
                                color: Theme.alpha(Theme.accent, 0.14)
                                border.width: 2.5
                                border.color: Theme.accent
                            }

                            // Theme Variant A: Celestial Orbit Satellites
                            Item {
                                anchors.centerIn: parent
                                width: userAvatarModule.baseSize + 24
                                height: userAvatarModule.baseSize + 24
                                visible: userAvatarModule.avTheme === "celestial" && ((root.cfg && root.cfg.avatar) ? root.cfg.avatar.orbit_satellites_enabled : true)

                                RotationAnimation on rotation {
                                    from: 0
                                    to: 360
                                    duration: root.verifying ? 1000 : (avatarHoverArea.containsMouse ? 2800 : 6500)
                                    loops: Animation.Infinite
                                    running: visible
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: "transparent"
                                    border.width: 1.2
                                    border.color: root.authError
                                        ? Theme.alpha(Theme.error, 0.70)
                                        : (root.verifying ? Theme.alpha(Theme.secondary, 0.85) : Theme.alpha(Theme.accent, 0.35 + root.ringGlowPulse * 0.25))
                                    Behavior on border.color { ColorAnimation { duration: 200 } }
                                }

                                Rectangle {
                                    width: 8; height: 8; radius: 4
                                    x: (parent.width - width) / 2
                                    y: -height / 2
                                    color: root.authError ? Theme.error : Theme.accent
                                    border.width: 1.5; border.color: "#ffffff"
                                }

                                Rectangle {
                                    width: 6; height: 6; radius: 3
                                    x: (parent.width - width) / 2
                                    y: parent.height - height / 2
                                    color: root.authError ? Theme.error : Theme.secondary
                                    border.width: 1; border.color: "#ffffff"
                                }
                            }

                            // Theme Variant B: Cyber HUD Tactical Reticle
                            Item {
                                anchors.centerIn: parent
                                width: userAvatarModule.baseSize + 36
                                height: userAvatarModule.baseSize + 36
                                visible: userAvatarModule.avTheme === "cyber_hud"

                                Canvas {
                                    id: cyberOuterArc
                                    anchors.fill: parent
                                    readonly property color arcColor: userAvatarModule.stateAccent
                                    onArcColorChanged: requestPaint()
                                    onWidthChanged: requestPaint()
                                    RotationAnimation on rotation {
                                        from: 0; to: 360
                                        duration: root.verifying ? 1400 : 9000
                                        loops: Animation.Infinite
                                        running: userAvatarModule.visible && userAvatarModule.avTheme === "cyber_hud" && ((root.cfg && root.cfg.avatar) ? root.cfg.avatar.orbit_satellites_enabled !== false : true)
                                    }
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)
                                        var cx = width / 2, cy = height / 2, r = width / 2 - 4
                                        ctx.strokeStyle = arcColor
                                        ctx.lineWidth = 2.0
                                        ctx.lineCap = "round"
                                        for (var i = 0; i < 4; i++) {
                                            var a0 = i * (Math.PI / 2) + 0.16
                                            ctx.beginPath()
                                            ctx.arc(cx, cy, r, a0, a0 + 0.92)
                                            ctx.stroke()
                                        }
                                    }
                                }

                                Canvas {
                                    id: cyberInnerTicks
                                    anchors.centerIn: parent
                                    width: userAvatarModule.baseSize + 20
                                    height: userAvatarModule.baseSize + 20
                                    readonly property color tickColor: Theme.alpha(userAvatarModule.stateAccent, 0.55)
                                    onTickColorChanged: requestPaint()
                                    onWidthChanged: requestPaint()
                                    RotationAnimation on rotation {
                                        from: 360; to: 0
                                        duration: root.verifying ? 1800 : 14000
                                        loops: Animation.Infinite
                                        running: userAvatarModule.visible && userAvatarModule.avTheme === "cyber_hud" && ((root.cfg && root.cfg.avatar) ? root.cfg.avatar.orbit_satellites_enabled !== false : true)
                                    }
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)
                                        var cx = width / 2, cy = height / 2, r = width / 2 - 2
                                        ctx.strokeStyle = tickColor
                                        ctx.lineWidth = 1.4
                                        for (var i = 0; i < 24; i++) {
                                            var ang = i * (Math.PI * 2 / 24)
                                            var len = (i % 6 === 0) ? 6 : 3
                                            ctx.beginPath()
                                            ctx.moveTo(cx + Math.cos(ang) * (r - len), cy + Math.sin(ang) * (r - len))
                                            ctx.lineTo(cx + Math.cos(ang) * r, cy + Math.sin(ang) * r)
                                            ctx.stroke()
                                        }
                                    }
                                }
                            }

                            // Theme Variant C: Prism Hexagon Geometric Frame
                            Item {
                                anchors.centerIn: parent
                                width: userAvatarModule.baseSize + 34
                                height: userAvatarModule.baseSize + 34
                                visible: userAvatarModule.avTheme === "prism_hex"

                                Canvas {
                                    id: prismHexCanvas
                                    anchors.fill: parent
                                    readonly property color hexColor: userAvatarModule.stateAccent
                                    onHexColorChanged: requestPaint()
                                    onWidthChanged: requestPaint()
                                    RotationAnimation on rotation {
                                        from: 0; to: 360
                                        duration: root.verifying ? 2000 : 18000
                                        loops: Animation.Infinite
                                        running: userAvatarModule.visible && userAvatarModule.avTheme === "prism_hex" && ((root.cfg && root.cfg.avatar) ? root.cfg.avatar.orbit_satellites_enabled !== false : true)
                                    }
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)
                                        var cx = width / 2, cy = height / 2, r = width / 2 - 4
                                        ctx.strokeStyle = hexColor
                                        ctx.lineWidth = 2.0
                                        ctx.beginPath()
                                        for (var i = 0; i < 6; i++) {
                                            var a = i * Math.PI / 3 - Math.PI / 2
                                            var px = cx + Math.cos(a) * r
                                            var py = cy + Math.sin(a) * r
                                            if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py)
                                        }
                                        ctx.closePath()
                                        ctx.stroke()
                                    }
                                }
                            }

                            // Theme Variant D: Pulse Wave Sonar Rings
                            Item {
                                anchors.centerIn: parent
                                width: userAvatarModule.baseSize + 44
                                height: userAvatarModule.baseSize + 44
                                visible: userAvatarModule.avTheme === "pulse_wave"

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: userAvatarModule.baseSize + 18 + root.ringGlowPulse * 14
                                    height: width
                                    radius: width / 2
                                    color: "transparent"
                                    border.width: 1.5
                                    border.color: Theme.alpha(userAvatarModule.stateAccent, 0.55 - root.ringGlowPulse * 0.25)
                                }

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: userAvatarModule.baseSize + 32 + root.ringGlowPulse * 18
                                    height: width
                                    radius: width / 2
                                    color: "transparent"
                                    border.width: 1.0
                                    border.color: Theme.alpha(userAvatarModule.stateAccent, 0.30 - root.ringGlowPulse * 0.20)
                                }
                            }

                            // Layer 4: Outer Concentric Frame / Monolith Card Bezel
                            Rectangle {
                                anchors.centerIn: parent
                                width: userAvatarModule.avTheme === "monolith" ? (userAvatarModule.baseSize + 22) : (userAvatarModule.baseSize + 14)
                                height: width
                                radius: userAvatarModule.avTheme === "monolith" ? 26 : width / 2
                                color: !userAvatarModule.avShowBg
                                    ? "transparent"
                                    : (userAvatarModule.avTheme === "monolith" ? Theme.alpha(Theme.surface, 0.72) : Theme.alpha(Theme.surface, 0.40))
                                border.width: !userAvatarModule.avShowBg ? 0 : (userAvatarModule.avTheme === "monolith" ? 1.5 : 1.5)
                                border.color: root.authError
                                    ? Theme.alpha(Theme.error, 0.80)
                                    : (root.verifying ? Theme.alpha(Theme.accent, 0.90) : Theme.alpha(Theme.accent, userAvatarModule.avTheme === "monolith" ? 0.42 : 0.50))
                                Behavior on border.color { ColorAnimation { duration: 200 } }

                                // Monolith corner status indicator dot
                                Rectangle {
                                    visible: userAvatarModule.avTheme === "monolith"
                                    width: 7; height: 7; radius: 3.5
                                    anchors.top: parent.top; anchors.right: parent.right
                                    anchors.topMargin: 8; anchors.rightMargin: 8
                                    color: userAvatarModule.stateAccent
                                }
                            }

                            // Layer 5: Inner Circular Avatar Container with Breathing Zoom
                            Item {
                                id: avatarContainer
                                readonly property real avatarSize: userAvatarModule.baseSize
                                width: avatarSize
                                height: avatarSize
                                anchors.centerIn: parent
                                scale: (root.cfg && root.cfg.avatar && root.cfg.avatar.breathing_enabled) ? (1.0 + (root.avatarBreath * 0.045)) : 1.0

                                Item {
                                    id: avatarMask
                                    width: avatarContainer.avatarSize
                                    height: avatarContainer.avatarSize
                                    layer.enabled: true
                                    layer.smooth: true
                                    visible: false

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: width / 2
                                        color: "#ffffff"
                                        antialiasing: true
                                    }
                                }

                                Image {
                                    id: rawAvatarImg
                                    anchors.fill: parent
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true
                                    mipmap: true
                                    sourceSize: Qt.size(256, 256)
                                    source: root.primaryAvatar
                                    visible: false

                                    onStatusChanged: {
                                        if (status === Image.Error) {
                                            if (source == root.primaryAvatar) {
                                                source = root.secondaryAvatar
                                            } else {
                                                root.avatarFallback = true
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: root.avatarFallback ? Theme.surface : Theme.background
                                    antialiasing: true

                                    Image {
                                        anchors.centerIn: parent
                                        width: parent.width * 0.45
                                        height: parent.height * 0.45
                                        visible: root.avatarFallback
                                        source: root.userSvg
                                        sourceSize: Qt.size(116, 116)
                                    }
                                }

                                MultiEffect {
                                    anchors.fill: parent
                                    source: rawAvatarImg
                                    visible: !root.avatarFallback && rawAvatarImg.status === Image.Ready
                                    autoPaddingEnabled: false
                                    maskEnabled: true
                                    maskSource: avatarMask
                                    maskThresholdMin: 0.5
                                    maskSpreadAtMin: 1.0
                                }

                                // Lens specular crescent highlight
                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    antialiasing: true
                                    gradient: Gradient {
                                        orientation: Gradient.Vertical
                                        GradientStop { position: 0.0; color: Theme.alpha(Theme.foreground, 0.26) }
                                        GradientStop { position: 0.35; color: Theme.alpha(Theme.foreground, 0.05) }
                                        GradientStop { position: 0.70; color: "transparent" }
                                    }
                                }

                                // Inner crisp border
                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: "transparent"
                                    antialiasing: true
                                    border.width: 1.6
                                    border.color: root.authError ? Theme.alpha(Theme.error, 0.85) : Theme.alpha(Theme.accent, 0.75)
                                    Behavior on border.color { ColorAnimation { duration: 160 } }
                                }
                            }

                            MouseArea {
                                id: avatarHoverArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: passwordField.forceActiveFocus()
                            }
                        }
                    }

                    // 2b. Separated Username Module
                    Item {
                        id: usernameModule

                        readonly property var unStyle: (root.cfg && root.cfg.username_style) ? root.cfg.username_style : {}
                        readonly property string unFont: unStyle.font_family || "Outfit"
                        readonly property int unWeight: modulesContainer.parseFontWeight(unStyle.weight, Font.DemiBold)
                        readonly property color unColor: modulesContainer.parseToneColor(unStyle.color_mode, Theme.foreground)
                        readonly property real unSize: (unStyle.size !== undefined ? unStyle.size : 18)
                        readonly property real unSpacing: (unStyle.letter_spacing !== undefined ? unStyle.letter_spacing : 2)
                        readonly property bool unUpper: Boolean(unStyle.uppercase)

                        width: usernameText.implicitWidth + 24
                        height: usernameText.implicitHeight + 8
                        x: modulesContainer.getModuleX("username", 0.50, width)
                        y: modulesContainer.getModuleY("username", 0.49, height)
                        scale: modulesContainer.getModuleScale("username", 1.0)
                        transformOrigin: Item.Center
                        visible: ((root.cfg && root.cfg.avatar) ? root.cfg.avatar.show_username : true) &&
                                 ((root.cfg && root.cfg.modules) ? (root.cfg.modules.username !== false) : true)

                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            visible: Boolean(root.cfg && root.cfg.widget_backgrounds && root.cfg.widget_backgrounds.username)
                            color: Theme.alpha(Theme.surface, 0.45)
                            border.width: 1
                            border.color: Theme.alpha(Theme.accent, 0.28)
                            z: -1
                        }

                        Text {
                            id: usernameText
                            anchors.centerIn: parent
                            text: parent.unUpper ? root.displayName.toUpperCase() : root.displayName
                            color: parent.unColor
                            font.family: parent.unFont
                            font.pixelSize: parent.unSize
                            font.weight: parent.unWeight
                            font.letterSpacing: parent.unSpacing
                        }
                    }

                    // 2c. Separated Session Lock Status Module
                    Item {
                        id: sessionLockModule

                        readonly property var slStyle: (root.cfg && root.cfg.session_lock_style) ? root.cfg.session_lock_style : {}
                        readonly property string slBadge: slStyle.badge_style || "pill"
                        readonly property bool slShowIcon: slStyle.show_icon !== false
                        readonly property string slText: slStyle.text || "Session Locked"

                        width: sessionStatusRow.implicitWidth + (slBadge === "text" ? 8 : 22)
                        height: sessionStatusRow.implicitHeight + (slBadge === "text" ? 4 : 10)
                        x: modulesContainer.getModuleX("session_lock", 0.50, width)
                        y: modulesContainer.getModuleY("session_lock", 0.53, height)
                        scale: modulesContainer.getModuleScale("session_lock", 1.0)
                        transformOrigin: Item.Center
                        visible: ((root.cfg && root.cfg.avatar) ? root.cfg.avatar.show_status : true) &&
                                 ((root.cfg && root.cfg.modules) ? (root.cfg.modules.session_lock !== false) : true)

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.slBadge === "bracketed" ? 4 : height / 2
                            visible: (parent.slBadge !== "text") && Boolean(root.cfg && root.cfg.widget_backgrounds && root.cfg.widget_backgrounds.session_lock !== false)
                            color: Theme.alpha(Theme.surface, 0.40)
                            border.width: 1
                            border.color: Theme.alpha(Theme.accent, 0.25)
                            z: -1
                        }

                        Row {
                            id: sessionStatusRow
                            anchors.centerIn: parent
                            spacing: 6
                            opacity: 0.85

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6
                                height: 6
                                radius: 3
                                visible: sessionLockModule.slShowIcon && (sessionLockModule.slBadge !== "bracketed")
                                color: root.authError
                                    ? Theme.error
                                    : (root.verifying ? Theme.secondary : Theme.accent)
                                Behavior on color { ColorAnimation { duration: 180 } }

                                SequentialAnimation on opacity {
                                    running: root.verifying
                                    loops: Animation.Infinite
                                    NumberAnimation { from: 0.4; to: 1.0; duration: 400; easing.type: Easing.InOutQuad }
                                    NumberAnimation { from: 1.0; to: 0.4; duration: 400; easing.type: Easing.InOutQuad }
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.authError
                                    ? "Locked (Authentication Failed)"
                                    : (root.verifying
                                        ? "Verifying..."
                                        : (sessionLockModule.slBadge === "bracketed"
                                            ? ("[ " + sessionLockModule.slText.toUpperCase() + " ]")
                                            : sessionLockModule.slText))
                                color: root.authError
                                    ? Theme.error
                                    : (root.verifying ? Theme.secondary : Theme.alpha(Theme.foreground, 0.70))
                                font.family: "Outfit"
                                font.pixelSize: 11
                                font.weight: Font.Normal
                                font.letterSpacing: 1.2
                                Behavior on color { ColorAnimation { duration: 180 } }
                            }
                        }
                    }

                    // 2d. Separated Password Input Field Module (Optical Glass Capsule + Error Badge)
                    Item {
                        id: inputFieldModule

                        readonly property var inStyle: (root.cfg && root.cfg.input_field_style) ? root.cfg.input_field_style : {}
                        readonly property real inW: (inStyle.width !== undefined ? inStyle.width : 380)
                        readonly property real inH: (inStyle.height !== undefined ? inStyle.height : 52)
                        readonly property real inRad: (inStyle.radius !== undefined ? inStyle.radius : 26)
                        readonly property real inOp: (inStyle.glass_opacity !== undefined ? inStyle.glass_opacity : 0.34)
                        readonly property bool inIcon: (inStyle.show_icon !== false)
                        readonly property bool inAccentBorder: (inStyle.border_accent !== false)

                        width: inW
                        height: inH + (errorBadgeContainer.visible ? 34 : 0)
                        x: modulesContainer.getModuleX("input_field", 0.50, width)
                        y: modulesContainer.getModuleY("input_field", 0.60, height)
                        scale: modulesContainer.getModuleScale("input_field", 1.0)
                        transformOrigin: Item.Center
                        visible: (root.cfg && root.cfg.modules) ? (root.cfg.modules.input_field !== false) : true

                        onXChanged: surface.safeRefreshGlass()
                        onYChanged: surface.safeRefreshGlass()
                        onWidthChanged: surface.safeRefreshGlass()
                        onHeightChanged: surface.safeRefreshGlass()
                        onScaleChanged: surface.safeRefreshGlass()

                        // Clear Optical iOS Liquid Glass Capsule
                        Item {
                            id: pillWrapper
                            width: inputFieldModule.inW
                            height: inputFieldModule.inH
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter

                            transform: [
                                Scale {
                                    origin.x: pillWrapper.width / 2
                                    origin.y: pillWrapper.height / 2
                                    xScale: root.pillScale
                                    yScale: root.pillScale
                                },
                                Translate { x: root.pillShake }
                            ]

                            ShaderEffectSource {
                                id: glassCapture
                                sourceItem: (!root.unlocked && surface.visible && wallpaperImage.status === Image.Ready) ? backdrop : null
                                anchors.fill: parent
                                visible: false
                                live: false
                                hideSource: false
                                sourceRect: {
                                    var sc = inputFieldModule.scale || 1.0
                                    var modCenterX = inputFieldModule.x + inputFieldModule.width * 0.5
                                    var modCenterY = inputFieldModule.y + inputFieldModule.height * 0.5
                                    var w = pillWrapper.width * sc
                                    var h = pillWrapper.height * sc
                                    var rx = modCenterX - w * 0.5
                                    var ry = modCenterY + (inputFieldModule.y - modCenterY) * sc
                                    var bw = backdrop.width > 0 ? backdrop.width : root.screenW
                                    var bh = backdrop.height > 0 ? backdrop.height : root.screenH
                                    rx = Math.max(0, Math.min(Math.max(0, bw - w), rx))
                                    ry = Math.max(0, Math.min(Math.max(0, bh - h), ry))
                                    return Qt.rect(rx, ry, Math.max(1, w), Math.max(1, h))
                                }
                            }

                            Item {
                                id: pillMask
                                anchors.fill: parent
                                layer.enabled: true
                                visible: false

                                Rectangle {
                                    anchors.fill: parent
                                    radius: inputFieldModule.inRad
                                    color: "white"
                                    antialiasing: true
                                }
                            }

                            MultiEffect {
                                anchors.fill: parent
                                source: glassCapture
                                autoPaddingEnabled: false
                                blurEnabled: true
                                blurMax: 28
                                blur: 0.48
                                saturation: 0.45
                                contrast: 0.12
                                brightness: -0.04
                                maskEnabled: true
                                maskSource: pillMask
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                                visible: !root.unlocked && glassCapture.sourceItem !== null && Boolean(root.cfg && root.cfg.widget_backgrounds ? root.cfg.widget_backgrounds.input_field !== false : true)
                            }

                            // Glass tint
                            Rectangle {
                                anchors.fill: parent
                                radius: inputFieldModule.inRad
                                antialiasing: true
                                color: (root.cfg && root.cfg.widget_backgrounds && root.cfg.widget_backgrounds.input_field === false)
                                    ? "transparent"
                                    : (root.authError
                                        ? Theme.alpha(Theme.error, 0.22 + root.errorFlash * 0.20)
                                        : (passwordField.activeFocus
                                            ? Theme.alpha(Theme.surface, Math.max(0.24, inputFieldModule.inOp * 0.85))
                                            : Theme.alpha(Theme.surface, inputFieldModule.inOp)))
                                Behavior on color { ColorAnimation { duration: 150 } }
                            }

                            // Vertical specular highlights
                            Rectangle {
                                anchors.fill: parent
                                radius: inputFieldModule.inRad
                                antialiasing: true
                                gradient: Gradient {
                                    orientation: Gradient.Vertical
                                    GradientStop { position: 0.0; color: Theme.alpha(Theme.foreground, 0.35) }
                                    GradientStop { position: 0.18; color: Theme.alpha(Theme.foreground, 0.08) }
                                    GradientStop { position: 0.55; color: "transparent" }
                                    GradientStop { position: 0.86; color: Qt.rgba(0, 0, 0, 0.10) }
                                    GradientStop { position: 1.0; color: Theme.alpha(Theme.foreground, 0.18) }
                                }
                            }

                            // Outer border
                            Rectangle {
                                anchors.fill: parent
                                radius: inputFieldModule.inRad
                                antialiasing: true
                                color: "transparent"
                                border.width: root.unlocked ? 2.0 : (root.authError ? 1.6 : (passwordField.activeFocus ? 1.4 : 1.1))
                                border.color: root.unlocked
                                    ? Theme.accent
                                    : (root.authError
                                        ? Theme.alpha(Theme.error, 0.88)
                                        : (passwordField.activeFocus ? Theme.alpha(Theme.accent, 0.55 + root.keystrokeFlare * 0.45) : (inputFieldModule.inAccentBorder ? Theme.alpha(Theme.accent, 0.45) : Theme.alpha(Theme.foreground, 0.30))))
                                Behavior on border.color { ColorAnimation { duration: 120 } }
                                Behavior on border.width { NumberAnimation { duration: 150 } }
                            }

                            // Inner bevel border
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 1.2
                                radius: Math.max(0, inputFieldModule.inRad - 1)
                                antialiasing: true
                                color: "transparent"
                                border.width: 1
                                border.color: Theme.alpha(Theme.foreground, 0.14)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 18
                                anchors.rightMargin: 12
                                spacing: 12

                                // Lock icon with micro-bounce
                                Item {
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                    visible: inputFieldModule.inIcon
                                    rotation: root.lockRotation

                                    transform: Translate {
                                        y: root.keypressBounce
                                    }

                                    Image {
                                        anchors.fill: parent
                                        source: root.unlocked ? "" : root.lockShackleSvg
                                        sourceSize: Qt.size(44, 44)
                                        opacity: root.verifying ? 0.75 : 0.95
                                        visible: !root.unlocked
                                    }

                                    Image {
                                        anchors.fill: parent
                                        source: root.unlocked ? root.unlockedSvg : root.lockBodySvg
                                        sourceSize: Qt.size(44, 44)
                                        opacity: root.verifying ? 0.75 : 0.95
                                    }
                                }

                                TextField {
                                    id: passwordField
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    focus: true
                                    echoMode: TextInput.Password
                                    passwordCharacter: "●"
                                    placeholderText: root.unlocked ? "Unlocked" : (root.authError ? "Incorrect password" : "Enter password")
                                    placeholderTextColor: root.unlocked ? Theme.accent : (root.authError ? "#fda4af" : Qt.rgba(1, 1, 1, 0.65))
                                    color: "#ffffff"
                                    font.family: (passwordField.echoMode === TextInput.Password)
                                        ? "JetBrainsMono Nerd Font, Noto Sans, Outfit"
                                        : "Outfit, JetBrainsMono Nerd Font, sans-serif"
                                    font.pixelSize: (passwordField.echoMode === TextInput.Password) ? 17 : 15
                                    font.letterSpacing: (passwordField.echoMode === TextInput.Password && text.length > 0) ? 3 : 0.5
                                    selectionColor: Theme.alpha(Theme.accent, 0.45)
                                    selectedTextColor: "#ffffff"
                                    verticalAlignment: TextInput.AlignVCenter
                                    background: null
                                    enabled: !root.verifying && !root.unlocked

                                    onTextChanged: {
                                        root.passwordBuffer = text
                                        if (root.authError && text.length > 0) {
                                            root.authError = false
                                            root.errorFlash = 0.0
                                            root.statusMessage = ""
                                        }
                                        bounceAnim.restart()
                                        keystrokeFlareAnim.restart()
                                        avatarRippleAnim.restart()
                                    }

                                    onAccepted: root.attemptUnlock()

                                    Keys.onEscapePressed: {
                                        text = ""
                                        root.passwordBuffer = ""
                                        root.authError = false
                                        root.statusMessage = ""
                                    }

                                    Connections {
                                        target: root
                                        function onClearAndFocusPassword() {
                                            passwordField.text = ""
                                            passwordField.forceActiveFocus()
                                        }
                                    }
                                }

                                // Show/Hide Password Eye Button
                                Item {
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 28
                                    visible: passwordField.text.length > 0 && !root.verifying

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 14
                                        color: eyeMouse.containsMouse ? Theme.alpha(Theme.accent, 0.25) : "transparent"
                                        Behavior on color { ColorAnimation { duration: 120 } }
                                    }

                                    Image {
                                        anchors.centerIn: parent
                                        width: 17
                                        height: 17
                                        source: passwordField.echoMode === TextInput.Password
                                            ? root.eyeSvg
                                            : root.eyeOffSvg
                                        sourceSize: Qt.size(34, 34)
                                        opacity: eyeMouse.containsMouse ? 0.95 : 0.65
                                        Behavior on opacity { NumberAnimation { duration: 120 } }
                                    }

                                    MouseArea {
                                        id: eyeMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            passwordField.echoMode = (passwordField.echoMode === TextInput.Password)
                                                ? TextInput.Normal
                                                : TextInput.Password
                                            passwordField.forceActiveFocus()
                                        }
                                    }
                                }

                                // Spinner while verifying
                                Item {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    visible: root.verifying

                                    Image {
                                        id: spinnerImg
                                        anchors.centerIn: parent
                                        width: 20
                                        height: 20
                                        source: root.spinnerSvg
                                        sourceSize: Qt.size(40, 40)

                                        RotationAnimation on rotation {
                                            from: 0
                                            to: 360
                                            duration: 800
                                            loops: Animation.Infinite
                                            running: root.verifying
                                        }
                                    }
                                }

                                // Submit Arrow Button
                                Rectangle {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    radius: 16
                                    color: submitMouse.containsMouse
                                        ? Theme.alpha(Theme.accent, 0.45)
                                        : Theme.alpha(Theme.accent, 0.25)
                                    border.width: 1
                                    border.color: submitMouse.containsMouse
                                        ? Theme.alpha(Theme.accent, 0.85)
                                        : Theme.alpha(Theme.accent, 0.50)
                                    visible: passwordField.text.length > 0 && !root.verifying
                                    scale: submitMouse.pressed ? 0.93 : (submitMouse.containsMouse ? 1.06 : 1.0)
                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Behavior on border.color { ColorAnimation { duration: 120 } }

                                    Image {
                                        anchors.centerIn: parent
                                        width: 16
                                        height: 16
                                        source: root.arrowRightSvg
                                        sourceSize: Qt.size(32, 32)
                                        opacity: submitMouse.containsMouse ? 1.0 : 0.85
                                    }

                                    MouseArea {
                                        id: submitMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.attemptUnlock()
                                    }
                                }
                            }
                        }

                        // Animated Error Badge Pill
                        Item {
                            id: errorBadgeContainer
                            width: parent.width
                            height: 28
                            anchors.top: pillWrapper.bottom
                            anchors.topMargin: 6
                            visible: root.authError && root.statusMessage.length > 0

                            Rectangle {
                                id: errorBadge
                                width: errorRow.implicitWidth + 24
                                height: 26
                                radius: 13
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: root.authError ? 0 : -6
                                opacity: root.authError && root.statusMessage.length > 0 ? 1.0 : 0.0
                                color: Theme.alpha(Theme.error, 0.25)
                                border.width: 1
                                border.color: Theme.alpha(Theme.error, 0.70)

                                Behavior on opacity { NumberAnimation { duration: 120 } }
                                Behavior on y { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                                Row {
                                    id: errorRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Image {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 13
                                        height: 13
                                        source: root.alertSvg
                                        sourceSize: Qt.size(26, 26)
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.statusMessage
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 10
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 1.5
                                    }
                                }
                            }
                        }
                    }

                    // 3. Audio Visualizer Widget (Rounded Bars & Symmetrical CAVA Pattern)
                    Item {
                        id: audioVisualizerModule

                        readonly property var vStyle: (root.cfg && root.cfg.visualizer_style) ? root.cfg.visualizer_style : {}
                        readonly property int vCount: (vStyle.bar_count !== undefined ? vStyle.bar_count : 16)
                        readonly property real vBarW: (vStyle.bar_width !== undefined ? vStyle.bar_width : 6)
                        readonly property real vBarSpacing: (vStyle.bar_spacing !== undefined ? vStyle.bar_spacing : 4)
                        readonly property real vBarRad: (vStyle.bar_radius !== undefined ? vStyle.bar_radius : 3)
                        readonly property color vColor: modulesContainer.parseToneColor(vStyle.color_mode, Theme.accent)

                        width: 280
                        height: 52
                        x: modulesContainer.getModuleX("audio_visualizer", 0.50, width)
                        y: modulesContainer.getModuleY("audio_visualizer", 0.72, height)
                        scale: modulesContainer.getModuleScale("audio_visualizer", 1.0)
                        transformOrigin: Item.Center
                        visible: (root.cfg && root.cfg.modules) ? (root.cfg.modules.audio_visualizer !== false) : true

                        LockscreenAudioVisualizer {
                            anchors.centerIn: parent
                            previewMode: false
                            barCount: parent.vCount
                            barWidth: parent.vBarW
                            barSpacing: parent.vBarSpacing
                            barRadius: parent.vBarRad
                            barColor: parent.vColor
                            showBackground: Boolean(root.cfg && root.cfg.widget_backgrounds ? root.cfg.widget_backgrounds.audio_visualizer !== false : true)
                        }
                    }

                    // 4. Weather Forecast Capsule Module
                    Rectangle {
                        id: weatherModule

                        readonly property var wStyle: (root.cfg && root.cfg.weather_style) ? root.cfg.weather_style : {}
                        readonly property string wLayout: wStyle.layout || "capsule"
                        readonly property real wTempSize: (wStyle.temp_size !== undefined ? wStyle.temp_size : 12)
                        readonly property bool wShowCity: (wStyle.show_city !== false)
                        readonly property string wUnit: wStyle.unit || "C"
                        readonly property string wFont: wStyle.font_family || "Outfit"

                        height: wLayout === "stacked" ? 44 : 32
                        width: weatherRow.implicitWidth + 28
                        radius: wLayout === "minimal" ? 0 : (height / 2)
                        color: (wLayout === "minimal" || (root.cfg && root.cfg.widget_backgrounds && root.cfg.widget_backgrounds.weather === false))
                            ? "transparent"
                            : Theme.alpha(Theme.surface, 0.50)
                        border.width: (wLayout === "minimal" || (root.cfg && root.cfg.widget_backgrounds && root.cfg.widget_backgrounds.weather === false)) ? 0 : 1
                        border.color: Theme.alpha(Theme.accent, 0.35)
                        x: modulesContainer.getModuleX("weather", 0.50, width)
                        y: modulesContainer.getModuleY("weather", 0.84, height)
                        scale: modulesContainer.getModuleScale("weather", 1.0)
                        transformOrigin: Item.Center
                        visible: Boolean(root.cfg && root.cfg.modules && root.cfg.modules.weather_widget)

                        Row {
                            id: weatherRow
                            anchors.centerIn: parent
                            spacing: 8
                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 15; height: 15
                                source: root.cloudSunSvg
                                sourceSize: Qt.size(30, 30)
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: {
                                    var cVal = parseFloat(root.weatherTempC)
                                    var tempVal = isNaN(cVal)
                                        ? (weatherModule.wUnit.toLowerCase() === "f" ? "75°F" : "24°C")
                                        : (weatherModule.wUnit.toLowerCase() === "f" ? (Math.round(cVal * 9.0 / 5.0 + 32.0) + "°F") : (Math.round(cVal) + "°C"))
                                    var city = (root.cfg && root.cfg.modules && root.cfg.modules.weather_city) ? root.cfg.modules.weather_city : root.weatherCityCache
                                    var country = (root.cfg && root.cfg.modules && root.cfg.modules.weather_country) ? root.cfg.modules.weather_country : root.weatherCountryCache
                                    var loc = (city.length > 0 && country.length > 0) ? (city + ", " + country) : (city.length > 0 ? city : (country.length > 0 ? country : root.weatherCond))
                                    return weatherModule.wShowCity ? (tempVal + "  •  " + loc) : tempVal
                                }
                                color: Theme.foreground
                                font.family: weatherModule.wFont
                                font.pixelSize: weatherModule.wTempSize
                                font.weight: Font.Medium
                            }
                        }
                    }

                    // 5. Dynamic Custom Quote / Status Message Module
                    Rectangle {
                        id: quoteModule

                        readonly property var qStyle: (root.cfg && root.cfg.quote_style) ? root.cfg.quote_style : {}
                        readonly property string qFont: qStyle.font_family || "Outfit"
                        readonly property bool qItalic: qStyle.italic !== false
                        readonly property real qSize: (qStyle.size !== undefined ? qStyle.size : 12)
                        readonly property bool qDecorations: qStyle.show_decorations !== false
                        readonly property string qText: (root.cfg && root.cfg.modules && root.cfg.modules.quote_text) ? root.cfg.modules.quote_text : ""

                        height: 32
                        width: quoteRow.implicitWidth + 28
                        radius: 16
                        color: (root.cfg && root.cfg.widget_backgrounds && root.cfg.widget_backgrounds.quote === false)
                            ? "transparent"
                            : Theme.alpha(Theme.surface, 0.40)
                        border.width: (root.cfg && root.cfg.widget_backgrounds && root.cfg.widget_backgrounds.quote === false) ? 0 : 1
                        border.color: Theme.alpha(Theme.accent, 0.25)
                        x: modulesContainer.getModuleX("quote", 0.50, width)
                        y: modulesContainer.getModuleY("quote", 0.20, height)
                        scale: modulesContainer.getModuleScale("quote", 1.0)
                        transformOrigin: Item.Center
                        visible: Boolean(root.cfg && root.cfg.modules && root.cfg.modules.custom_quote)

                        Row {
                            id: quoteRow
                            anchors.centerIn: parent
                            spacing: 8

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "“"
                                visible: quoteModule.qDecorations
                                color: Theme.accent
                                font.family: quoteModule.qFont
                                font.pixelSize: quoteModule.qSize + 2
                                font.weight: Font.Bold
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: quoteModule.qText
                                color: Theme.alpha(Theme.foreground, 0.85)
                                font.family: quoteModule.qFont
                                font.pixelSize: quoteModule.qSize
                                font.italic: quoteModule.qItalic
                                font.letterSpacing: 0.8
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "”"
                                visible: quoteModule.qDecorations
                                color: Theme.accent
                                font.family: quoteModule.qFont
                                font.pixelSize: quoteModule.qSize + 2
                                font.weight: Font.Bold
                            }
                        }
                    }

                    // 6. Interactive Media Player Controller Module
                    Rectangle {
                        id: mediaModule
                        readonly property var mpStyle: (root.cfg && root.cfg.media_player_style) ? root.cfg.media_player_style : {}
                        readonly property string mpLayout: mpStyle.layout || "controller"
                        readonly property bool mpShowArt: mpStyle.show_album_art !== false
                        readonly property bool mpShowControls: mpStyle.show_controls !== false
                        readonly property bool mpShowPaused: mpStyle.show_when_paused !== false
                        readonly property bool mpAlwaysShow: Boolean(root.cfg && root.cfg.modules && root.cfg.modules.media_always_show)
                        readonly property bool mpShowBg: Boolean(root.cfg && root.cfg.widget_backgrounds ? root.cfg.widget_backgrounds.media_player !== false : true)
                        readonly property bool mpHasPlayer: Boolean(root.activePlayer && root.activePlayer.trackTitle && root.activePlayer.trackTitle.trim().length > 0 && root.activePlayer.trackTitle !== "No Media Playing")
                        readonly property string mpArtUrl: (root.activePlayer && root.activePlayer.trackArtUrl) ? root.activePlayer.trackArtUrl : ""

                        width: mpLayout === "compact" ? 304 : (mpLayout === "card" ? 320 : 344)
                        height: mpLayout === "compact" ? 50 : (mpLayout === "card" ? 102 : 66)
                        radius: mpLayout === "card" ? 18 : (height / 2)
                        color: mpShowBg ? Theme.alpha(Theme.surface, 0.52) : "transparent"
                        border.width: mpShowBg ? 1 : 0
                        border.color: Theme.alpha(Theme.accent, 0.35)
                        x: modulesContainer.getModuleX("media_player", 0.25, width)
                        y: modulesContainer.getModuleY("media_player", 0.88, height)
                        scale: modulesContainer.getModuleScale("media_player", 1.0)
                        transformOrigin: Item.Center
                        visible: Boolean(
                            root.cfg && root.cfg.modules && root.cfg.modules.media_player &&
                            (root.isMediaPlaying || (mpHasPlayer && mpShowPaused) || mpAlwaysShow)
                        )

                        Column {
                            anchors.fill: parent
                            anchors.margins: mediaModule.mpLayout === "card" ? 12 : 9
                            spacing: mediaModule.mpLayout === "card" ? 8 : 0

                            RowLayout {
                                width: parent.width
                                height: mediaModule.mpLayout === "card" ? 44 : parent.height
                                spacing: 10

                                // Album Art / Music Icon
                                Rectangle {
                                    visible: mediaModule.mpShowArt
                                    Layout.preferredWidth: mediaModule.mpLayout === "compact" ? 32 : 44
                                    Layout.preferredHeight: mediaModule.mpLayout === "compact" ? 32 : 44
                                    radius: mediaModule.mpLayout === "card" ? 10 : (width / 2)
                                    color: Theme.alpha(Theme.accent, 0.20)
                                    border.width: 1
                                    border.color: Theme.alpha(Theme.accent, 0.48)
                                    clip: true

                                    Image {
                                        id: mediaArtImg
                                        anchors.fill: parent
                                        source: mediaModule.mpArtUrl
                                        fillMode: Image.PreserveAspectCrop
                                        smooth: true
                                        visible: source.toString().length > 0 && status === Image.Ready
                                    }

                                    Image {
                                        anchors.centerIn: parent
                                        width: 16; height: 16
                                        source: root.musicSvg
                                        sourceSize: Qt.size(32, 32)
                                        visible: !mediaArtImg.visible
                                    }
                                }

                                // Track Title & Artist
                                Column {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 1

                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: mediaModule.mpHasPlayer ? root.activeTrackTitle : "No Media Playing"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: mediaModule.mpLayout === "compact" ? 11 : 12
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: mediaModule.mpHasPlayer ? (root.activeTrackArtist + (root.isMediaPlaying ? "" : " • Paused")) : "Idle"
                                        color: Theme.alpha(Theme.foreground, 0.65)
                                        font.family: "Outfit"
                                        font.pixelSize: 10
                                    }
                                }

                                // Inline Transport Controls (controller & compact layouts)
                                Row {
                                    visible: mediaModule.mpShowControls && mediaModule.mpLayout !== "card"
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 4

                                    Rectangle {
                                        width: 26; height: 26; radius: 13
                                        color: mpPrevMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : "transparent"
                                        scale: mpPrevMouse.pressed ? 0.88 : 1.0
                                        opacity: (root.activePlayer && root.activePlayer.canGoPrevious !== false) ? 1.0 : 0.40
                                        Image { anchors.centerIn: parent; width: 12; height: 12; source: root.prevTrackSvg; sourceSize: Qt.size(24, 24) }
                                        MouseArea {
                                            id: mpPrevMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: if (root.activePlayer) root.activePlayer.previous()
                                        }
                                    }

                                    Rectangle {
                                        width: 30; height: 30; radius: 15
                                        color: Theme.accent
                                        scale: mpPlayMouse.pressed ? 0.90 : (mpPlayMouse.containsMouse ? 1.07 : 1.0)
                                        opacity: root.activePlayer ? 1.0 : 0.50
                                        Behavior on scale { NumberAnimation { duration: 120 } }
                                        Image {
                                            anchors.centerIn: parent; width: 13; height: 13
                                            source: root.isMediaPlaying ? root.pauseTrackSvg : root.playTrackSvg
                                            sourceSize: Qt.size(26, 26)
                                        }
                                        MouseArea {
                                            id: mpPlayMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: if (root.activePlayer) root.activePlayer.togglePlaying()
                                        }
                                    }

                                    Rectangle {
                                        width: 26; height: 26; radius: 13
                                        color: mpNextMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : "transparent"
                                        scale: mpNextMouse.pressed ? 0.88 : 1.0
                                        opacity: (root.activePlayer && root.activePlayer.canGoNext !== false) ? 1.0 : 0.40
                                        Image { anchors.centerIn: parent; width: 12; height: 12; source: root.nextTrackSvg; sourceSize: Qt.size(24, 24) }
                                        MouseArea {
                                            id: mpNextMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: if (root.activePlayer) root.activePlayer.next()
                                        }
                                    }
                                }
                            }

                            // Card Layout Bottom Control Strip
                            RowLayout {
                                visible: mediaModule.mpLayout === "card"
                                width: parent.width
                                height: 28

                                Row {
                                    spacing: 6
                                    Layout.alignment: Qt.AlignVCenter
                                    Rectangle {
                                        width: 6; height: 6; radius: 3
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: root.isMediaPlaying ? Theme.accent : Theme.alpha(Theme.foreground, 0.35)
                                    }
                                    Text {
                                        text: root.isMediaPlaying ? "PLAYING" : (mediaModule.mpHasPlayer ? "PAUSED" : "IDLE")
                                        color: Theme.alpha(Theme.foreground, 0.65)
                                        font.family: "Outfit"; font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.0
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Row {
                                    visible: mediaModule.mpShowControls
                                    spacing: 6
                                    Layout.alignment: Qt.AlignVCenter

                                    Rectangle {
                                        width: 26; height: 26; radius: 13
                                        color: cardPrevMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : "transparent"
                                        Image { anchors.centerIn: parent; width: 12; height: 12; source: root.prevTrackSvg; sourceSize: Qt.size(24, 24) }
                                        MouseArea {
                                            id: cardPrevMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: if (root.activePlayer) root.activePlayer.previous()
                                        }
                                    }

                                    Rectangle {
                                        width: 28; height: 28; radius: 14
                                        color: Theme.accent
                                        Image {
                                            anchors.centerIn: parent; width: 12; height: 12
                                            source: root.isMediaPlaying ? root.pauseTrackSvg : root.playTrackSvg
                                            sourceSize: Qt.size(24, 24)
                                        }
                                        MouseArea {
                                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: if (root.activePlayer) root.activePlayer.togglePlaying()
                                        }
                                    }

                                    Rectangle {
                                        width: 26; height: 26; radius: 13
                                        color: cardNextMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : "transparent"
                                        Image { anchors.centerIn: parent; width: 12; height: 12; source: root.nextTrackSvg; sourceSize: Qt.size(24, 24) }
                                        MouseArea {
                                            id: cardNextMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: if (root.activePlayer) root.activePlayer.next()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 7. Quick Power Controls Pill Module (Suspend / Reboot / Shutdown with Confirm)
                    Rectangle {
                        id: powerControlsModule
                        readonly property var pwStyle: (root.cfg && root.cfg.power_controls_style) ? root.cfg.power_controls_style : {}
                        readonly property string pwLayout: pwStyle.layout || "pill"
                        readonly property bool pwConfirm: pwStyle.safety_confirm !== false
                        readonly property bool pwLabels: Boolean(pwStyle.show_labels)
                        readonly property bool pwShowBg: Boolean(root.cfg && root.cfg.widget_backgrounds ? root.cfg.widget_backgrounds.power_controls !== false : true)
                        property string pendingAction: ""

                        Timer {
                            id: pwConfirmTimer
                            interval: 2600
                            repeat: false
                            onTriggered: powerControlsModule.pendingAction = ""
                        }

                        function triggerPowerAction(actionKey, cmdArgs) {
                            if (pwConfirm && pendingAction !== actionKey) {
                                pendingAction = actionKey
                                pwConfirmTimer.restart()
                                return
                            }
                            pendingAction = ""
                            pwConfirmTimer.stop()
                            Quickshell.execDetached(cmdArgs)
                        }

                        width: pwRow.implicitWidth + 16
                        height: 40
                        radius: 20
                        color: pwShowBg ? Theme.alpha(Theme.surface, 0.50) : "transparent"
                        border.width: pwShowBg ? 1 : 0
                        border.color: pendingAction.length > 0 ? Theme.error : Theme.alpha(Theme.accent, 0.35)
                        x: modulesContainer.getModuleX("power_controls", 0.91, width)
                        y: modulesContainer.getModuleY("power_controls", 0.07, height)
                        scale: modulesContainer.getModuleScale("power_controls", 1.0)
                        transformOrigin: Item.Center
                        visible: Boolean(root.cfg && root.cfg.modules && root.cfg.modules.power_controls)

                        Row {
                            id: pwRow
                            anchors.centerIn: parent
                            spacing: 6

                            Repeater {
                                model: [
                                    { key: "suspend", label: "Sleep", icon: root.suspendSvg, cmd: ["systemctl", "suspend"] },
                                    { key: "reboot", label: "Reboot", icon: root.restartSvg, cmd: ["systemctl", "reboot"] },
                                    { key: "shutdown", label: "Power", icon: root.powerSvg, cmd: ["systemctl", "poweroff"] }
                                ]

                                Rectangle {
                                    readonly property bool isArmed: powerControlsModule.pendingAction === modelData.key
                                    readonly property bool showText: isArmed || powerControlsModule.pwLabels
                                    height: 28
                                    radius: 14
                                    width: showText ? (pwBtnInner.implicitWidth + 14) : 28
                                    color: isArmed
                                        ? Theme.alpha(Theme.error, 0.32)
                                        : (pwBtnMouse.containsMouse ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.background, 0.35))
                                    border.width: 1
                                    border.color: isArmed ? Theme.error : (pwBtnMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.14))
                                    Behavior on width { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

                                    Row {
                                        id: pwBtnInner
                                        anchors.centerIn: parent
                                        spacing: 5
                                        Image {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 13; height: 13
                                            source: modelData.icon
                                            sourceSize: Qt.size(26, 26)
                                        }
                                        Text {
                                            visible: isArmed || powerControlsModule.pwLabels
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: isArmed ? ("Confirm " + modelData.label + "?") : modelData.label
                                            color: isArmed ? Theme.error : Theme.foreground
                                            font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.DemiBold
                                        }
                                    }

                                    MouseArea {
                                        id: pwBtnMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: powerControlsModule.triggerPowerAction(modelData.key, modelData.cmd)
                                    }
                                }
                            }
                        }
                    }

                    // 8. Connectivity & Power Status Pill Module
                    Rectangle {
                        id: statusPillModule
                        readonly property var stStyle: (root.cfg && root.cfg.status_pill_style) ? root.cfg.status_pill_style : {}
                        readonly property bool stBat: stStyle.show_battery !== false
                        readonly property bool stNet: stStyle.show_network !== false
                        readonly property bool stUp: Boolean(stStyle.show_uptime)
                        readonly property bool stShowBg: Boolean(root.cfg && root.cfg.widget_backgrounds ? root.cfg.widget_backgrounds.status_pill !== false : true)
                        readonly property var sd: root.sysStatsData
                        readonly property real batPct: (sd && sd.battery_pct !== undefined) ? sd.battery_pct : -1
                        readonly property string batPctText: (batPct >= 99.95 ? "100" : (batPct <= 0.05 ? "0" : (Math.round(batPct * 10) / 10).toFixed(1))) + "%"
                        readonly property bool isOnline: Boolean(sd && sd.net_online)
                        readonly property string netKind: (sd && sd.net_type) ? sd.net_type : "offline"

                        width: Math.max(120, stRow.implicitWidth + 24)
                        height: 34
                        radius: 17
                        color: stShowBg ? Theme.alpha(Theme.surface, 0.48) : "transparent"
                        border.width: stShowBg ? 1 : 0
                        border.color: Theme.alpha(Theme.accent, 0.32)
                        x: modulesContainer.getModuleX("status_pill", 0.14, width)
                        y: modulesContainer.getModuleY("status_pill", 0.92, height)
                        scale: modulesContainer.getModuleScale("status_pill", 1.0)
                        transformOrigin: Item.Center
                        visible: Boolean(root.cfg && root.cfg.modules && root.cfg.modules.status_pill)

                        Row {
                            id: stRow
                            anchors.centerIn: parent
                            spacing: 12

                            Row {
                                visible: statusPillModule.stNet
                                spacing: 5
                                anchors.verticalCenter: parent.verticalCenter
                                Image {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 13; height: 13
                                    source: statusPillModule.isOnline ? root.wifiSvg : root.wifiOffSvg
                                    sourceSize: Qt.size(26, 26)
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: statusPillModule.isOnline
                                        ? (statusPillModule.netKind === "wifi" ? "Wi-Fi" : "Ethernet")
                                        : "Offline"
                                    color: statusPillModule.isOnline ? Theme.foreground : Theme.alpha(Theme.foreground, 0.55)
                                    font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Medium
                                }
                            }

                            Rectangle {
                                visible: statusPillModule.stNet && (statusPillModule.stBat && statusPillModule.batPct >= 0 || statusPillModule.stUp)
                                width: 1; height: 12; color: Theme.alpha(Theme.foreground, 0.18)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Row {
                                visible: statusPillModule.stBat && statusPillModule.batPct >= 0
                                spacing: 5
                                anchors.verticalCenter: parent.verticalCenter
                                Image {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 14; height: 14
                                    source: root.batterySvg
                                    sourceSize: Qt.size(28, 28)
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: statusPillModule.batPctText + (statusPillModule.sd && statusPillModule.sd.battery_status === "Charging" ? "+" : "")
                                    color: Theme.foreground
                                    font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Medium
                                }
                            }

                            Rectangle {
                                visible: statusPillModule.stBat && statusPillModule.batPct >= 0 && statusPillModule.stUp
                                width: 1; height: 12; color: Theme.alpha(Theme.foreground, 0.18)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                visible: statusPillModule.stUp
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Up " + (statusPillModule.sd && statusPillModule.sd.uptime ? statusPillModule.sd.uptime : "1h 12m")
                                color: Theme.alpha(Theme.foreground, 0.80)
                                font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Medium
                            }
                        }
                    }

                    // 7. System Stats Graph Module (CPU, GPU, RAM Smooth Area Graphs)
                    Item {
                        id: statsModule

                        readonly property var ssStyle: (root.cfg && root.cfg.system_stats_style) ? root.cfg.system_stats_style : {}
                        readonly property string ssMode: ssStyle.display_mode || "graphs"
                        readonly property real ssThick: (ssStyle.graph_thickness !== undefined ? ssStyle.graph_thickness : 2)

                        width: 320
                        height: 76
                        x: modulesContainer.getModuleX("system_stats", 0.50, width)
                        y: modulesContainer.getModuleY("system_stats", 0.92, height)
                        scale: modulesContainer.getModuleScale("system_stats", 1.0)
                        transformOrigin: Item.Center
                        visible: Boolean(root.cfg && root.cfg.modules && root.cfg.modules.system_stats)

                        LockscreenSystemGraph {
                            anchors.fill: parent
                            statsData: root.sysStatsData
                            previewMode: false
                            displayMode: parent.ssMode
                            graphThickness: parent.ssThick
                            showBackground: Boolean(root.cfg && root.cfg.widget_backgrounds ? root.cfg.widget_backgrounds.system_stats !== false : true)
                        }
                    }
                }

                    } // close contentWrapper

                    // High-precision Anti-Aliased Island Outer Border
                    Rectangle {
                        id: islandBorder
                        anchors.fill: parent
                        radius: root.islandCurrentRadius
                        color: "transparent"
                        border.width: root.islandProgress >= 0.999 ? 0 : 1.5
                        border.color: root.unlocked
                            ? Theme.alpha(Theme.accent, 0.90)
                            : Theme.alpha(Theme.accent, 0.50)
                        antialiasing: true
                        z: 100
                    }

                    // Mini Dynamic Island Content (Shown when collapsed or near-collapsed)
                    Item {
                        id: compactIslandBar
                        anchors.fill: parent
                        opacity: Math.max(0.0, 1.0 - root.islandProgress * 3.0)
                        visible: opacity > 0.01
                        z: 101

                        Row {
                            anchors.centerIn: parent
                            spacing: 10

                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 14
                                height: 14
                                source: root.unlocked ? root.unlockedSvg : root.lockBodySvg
                                sourceSize: Qt.size(28, 28)
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.unlocked ? "UNLOCKED" : "SYSTEM LOCKED"
                                color: root.unlocked ? Theme.accent : Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                font.letterSpacing: 2
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6
                                height: 6
                                radius: 3
                                color: root.unlocked ? Theme.accent : Theme.alpha(Theme.accent, 0.70)
                            }
                        }
                    }
                } // close islandMorphCard

                Timer {
                    interval: 500
                    running: !root.unlocked
                    repeat: false
                    onTriggered: {
                        if (!root.unlocked) {
                            passwordField.forceActiveFocus()
                            surface.safeRefreshGlass()
                        }
                    }
                }
            }
        }
    }
}
