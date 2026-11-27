import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "."

Item {
    id: root
    implicitWidth: 920
    implicitHeight: 650

    readonly property string homeDir: {
        var h = (typeof window !== "undefined" && window && window.homeDir) ? window.homeDir : Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    property bool isDirty: false
    signal changesStaged()

    // ── SVG ICON GENERATORS (CLEAN VECTOR, ZERO GENERIC EMOJIS) ───────────────
    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string arrowUpSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>')
    readonly property string arrowDownSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"/></svg>')
    readonly property string arrowRightSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 18 15 12 9 6"/></svg>')
    readonly property string closeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.error + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>')
    readonly property string plusSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>')
    readonly property string resetSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><polyline points="3 3 3 8 8 8"/></svg>')
    readonly property string sliderVertSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="20" x2="12" y2="4"/><circle cx="12" cy="10" r="3"/></svg>')
    readonly property string sliderHorizSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="4" y1="12" x2="20" y2="12"/><circle cx="14" cy="12" r="3"/></svg>')
    readonly property string moveSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="9" cy="5" r="1.2"/><circle cx="9" cy="12" r="1.2"/><circle cx="9" cy="19" r="1.2"/><circle cx="15" cy="5" r="1.2"/><circle cx="15" cy="12" r="1.2"/><circle cx="15" cy="19" r="1.2"/></svg>')
    readonly property string gearSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>')

    readonly property string boltSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="' + Theme.accent + '" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/></svg>')
    readonly property string desktopSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="3" width="20" height="14" rx="2"/><line x1="8" y1="21" x2="16" y2="21"/><line x1="12" y1="17" x2="12" y2="21"/></svg>')
    readonly property string powerSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.error + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M18.36 6.64a9 9 0 1 1-12.73 0"/><line x1="12" y1="2" x2="12" y2="12"/></svg>')

    function getItemIconSvg(id) {
        if (id === "network") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1.5"/></svg>')
        if (id === "bluetooth") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6.5 6.5 17.5 17.5 12 23 12 1 17.5 6.5 6.5 17.5"/></svg>')
        if (id === "caffeine") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8h1a4 4 0 0 1 0 8h-1"/><path d="M2 8h16v9a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4V8z"/><line x1="6" y1="1" x2="6" y2="4"/><line x1="10" y1="1" x2="10" y2="4"/><line x1="14" y1="1" x2="14" y2="4"/></svg>')
        if (id === "nightlight") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>')
        if (id === "dnd") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="4.93" y1="4.93" x2="19.07" y2="19.07"/></svg>')
        if (id === "performance") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m12 14 4-4"/><path d="M3.34 19a10 10 0 1 1 17.32 0"/></svg>')
        if (id === "gamemode") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="6" width="20" height="12" rx="2"/><line x1="6" y1="12" x2="10" y2="12"/><line x1="8" y1="10" x2="8" y2="14"/><circle cx="15" cy="13" r="1"/><circle cx="18" cy="11" r="1"/></svg>')
        if (id === "mute") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line x1="23" y1="9" x2="17" y2="15"/><line x1="17" y1="9" x2="23" y2="15"/></svg>')
        if (id === "lock") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="11" width="18" height="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/></svg>')
        if (id === "wallpaper") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="8.5" cy="8.5" r="1.5"/><polyline points="21 15 16 10 5 21"/></svg>')
        if (id === "brightness") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg>')
        if (id === "volume") return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14M15.54 8.46a5 5 0 0 1 0 7.07"/></svg>')
        return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="3" y1="9" x2="21" y2="9"/><line x1="9" y1="21" x2="9" y2="9"/></svg>')
    }

    // ── Night Light & Caffeine Inspector State ────────────────────────────────
    property bool ccNightLightEnabled: false
    property string ccNightLightScheduleType: "auto"
    property string ccNightLightStart: "20:00"
    property string ccNightLightEnd: "07:00"
    property int ccNightLightTemp: 4500
    property var ccNightLightSolar: null

    property bool ccCaffeineActive: false
    property int ccCaffeineDuration: 30
    property int ccScreenOffTimeout: 300
    property int ccSuspendTimeout: 1800

    Process {
        id: ccNightLightPoller
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/nightlight-manager.py", "status"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (!text || text.trim().length === 0) return
                try {
                    var data = JSON.parse(text.trim())
                    root.ccNightLightEnabled = Boolean(data.enabled)
                    root.ccNightLightScheduleType = data.schedule_type || "auto"
                    root.ccNightLightStart = data.manual_start || "20:00"
                    root.ccNightLightEnd = data.manual_end || "07:00"
                    root.ccNightLightTemp = data.temperature || 4500
                    root.ccNightLightSolar = data.solar || null
                } catch(e) {}
            }
        }
    }

    Process {
        id: ccCaffeinePoller
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/caffeine-manager.py", "status"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (!text || text.trim().length === 0) return
                try {
                    var data = JSON.parse(text.trim())
                    root.ccCaffeineActive = Boolean(data.active)
                    root.ccCaffeineDuration = data.timer_duration !== undefined ? data.timer_duration : 30
                    root.ccScreenOffTimeout = data.screen_off_timeout || 300
                    root.ccSuspendTimeout = data.suspend_timeout || 1800
                } catch(e) {}
            }
        }
    }

    Process { id: ccNightLightCmd }
    Process { id: ccCaffeineCmd }

    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: {
            if (!ccNightLightPoller.running && !ccNightLightCmd.running) ccNightLightPoller.running = true
            if (!ccCaffeinePoller.running && !ccCaffeineCmd.running) ccCaffeinePoller.running = true
        }
    }

    function saveCcNightLight() {
        ccNightLightCmd.command = [
            "python3", root.homeDir + "/.hyprconf/hypr/scripts/py/nightlight-manager.py",
            "config",
            "--enabled", root.ccNightLightEnabled ? "true" : "false",
            "--schedule-type", root.ccNightLightScheduleType,
            "--start", root.ccNightLightStart,
            "--end", root.ccNightLightEnd,
            "--temp", "" + root.ccNightLightTemp
        ]
        ccNightLightCmd.running = true
        if (typeof window !== "undefined" && window) {
            window.toastMessage = "Night Light Updated"
            window.showSaveToast = true
            if (window.toastTimer) window.toastTimer.restart()
        }
    }

    function saveCcCaffeine() {
        if (root.ccCaffeineActive) {
            ccCaffeineCmd.command = [
                "python3", root.homeDir + "/.hyprconf/hypr/scripts/py/caffeine-manager.py",
                "on", "" + root.ccCaffeineDuration
            ]
        } else {
            ccCaffeineCmd.command = [
                "python3", root.homeDir + "/.hyprconf/hypr/scripts/py/caffeine-manager.py",
                "off"
            ]
        }
        ccCaffeineCmd.running = true
        if (typeof window !== "undefined" && window) {
            window.toastMessage = root.ccCaffeineActive ? ("Idle Inhibitor On (" + (root.ccCaffeineDuration > 0 ? root.ccCaffeineDuration + "m" : "Indefinite") + ")") : "Idle Inhibitor Disabled"
            window.showSaveToast = true
            if (window.toastTimer) window.toastTimer.restart()
        }
    }

    function saveCcIdleTimeouts() {
        ccCaffeineCmd.command = [
            "python3", root.homeDir + "/.hyprconf/hypr/scripts/py/caffeine-manager.py",
            "set-idle-timeouts", "" + root.ccScreenOffTimeout, "" + root.ccSuspendTimeout
        ]
        ccCaffeineCmd.running = true
        if (typeof window !== "undefined" && window) {
            window.toastMessage = "Sleep Timers Updated"
            window.showSaveToast = true
            if (window.toastTimer) window.toastTimer.restart()
        }
    }

    // ── CANONICAL DEFAULT SCHEMA ─────────────────────────────────────────────
    readonly property var defaultSchema: ({
        "sections": [
            { "id": "header", "name": "Header Bar", "desc": "Live clock, current date, RAM load & settings", "enabled": true },
            { "id": "profile", "name": "User Profile Card", "desc": "Avatar, host, uptime, system modes & power actions", "enabled": true },
            { "id": "palette", "name": "Color Palette / Theme Strip", "desc": "Wallpaper extracted swatches & harmony variant pills", "enabled": true },
            { "id": "quick_controls", "name": "Quick Controls Grid", "desc": "4-column matrix hosting quick toggles & volume/brightness sliders", "enabled": true },
            { "id": "notifications", "name": "Notifications & Weather Panel", "desc": "Notification deck, weather pill & active media indicators", "enabled": true },
            { "id": "footer", "name": "Footer Bar", "desc": "Weather button, carousel navigation dots, and system status switch", "enabled": true }
        ],
        "grid": {
            "columns": 4,
            "items": [
                { "id": "network", "type": "toggle", "name": "Network", "x": 0, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "bluetooth", "type": "toggle", "name": "Bluetooth", "x": 1, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "caffeine", "type": "toggle", "name": "Caffeine", "x": 0, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "nightlight", "type": "toggle", "name": "Night Light", "x": 1, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "dnd", "type": "toggle", "name": "DND", "x": 0, "y": 2, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "performance", "type": "toggle", "name": "Performance", "x": 1, "y": 2, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "brightness", "type": "slider", "name": "Brightness", "x": 2, "y": 0, "colSpan": 1, "rowSpan": 3, "orientation": "vertical", "enabled": true },
                { "id": "volume", "type": "slider", "name": "Volume", "x": 3, "y": 0, "colSpan": 1, "rowSpan": 3, "orientation": "vertical", "enabled": true }
            ]
        }
    })

    // Available Module Definitions Catalog
    readonly property var moduleCatalog: [
        { "id": "network", "name": "Network", "type": "toggle", "desc": "Ethernet / Wi-Fi status & switcher" },
        { "id": "bluetooth", "name": "Bluetooth", "type": "toggle", "desc": "Bluetooth controller & device pairing" },
        { "id": "caffeine", "name": "Caffeine", "type": "toggle", "desc": "Hypridle sleep inhibitor toggle" },
        { "id": "nightlight", "name": "Night Light", "type": "toggle", "desc": "Hyprsunset blue light night filter" },
        { "id": "dnd", "name": "DND", "type": "toggle", "desc": "Do Not Disturb notification blocker" },
        { "id": "performance", "name": "Performance", "type": "toggle", "desc": "CPU / GPU performance governor" },
        { "id": "gamemode", "name": "Game Mode", "type": "toggle", "desc": "Zero-latency display with unthrottled scanout" },
        { "id": "mute", "name": "Mute Audio", "type": "toggle", "desc": "Instant mute/unmute primary audio sink" },
        { "id": "lock", "name": "Lock Screen", "type": "toggle", "desc": "Instant session lock screen trigger" },
        { "id": "wallpaper", "name": "Wallpaper Studio", "type": "toggle", "desc": "Open wallpaper browser modal" },
        { "id": "brightness", "name": "Brightness", "type": "slider", "desc": "Display brightness slider" },
        { "id": "volume", "name": "Volume", "type": "slider", "desc": "System master volume slider" }
    ]

    // Presets Catalog (Minimal, Modern & High-Performance Layouts)
    readonly property var presetCatalog: [
        { "id": "classic", "name": "Classic 1x3", "tag": "DEFAULT", "desc": "Dual vertical sliders on right, 6 quick toggle tiles on left" },
        { "id": "focus", "name": "Minimal Focus", "tag": "MINIMAL", "desc": "Flush top, no theme strip, 2 horizontal sliders + 4 toggles" },
        { "id": "symmetry", "name": "Symmetric Deck", "tag": "BALANCED", "desc": "Bookend vertical sliders framing 4 centered toggles" },
        { "id": "studio", "name": "Media Studio", "tag": "CREATOR", "desc": "Wide 4-col console faders, mute tile & media player spotlight" },
        { "id": "horizontal", "name": "Horizontal 2x1", "tag": "SPLIT", "desc": "8 toggle tiles on top with dual 2-col bottom sliders" },
        { "id": "full_width", "name": "Wide 4x1", "tag": "FULL WIDTH", "desc": "Full-width faders spanning across all 4 matrix columns" },
        { "id": "compact", "name": "Streamlined", "tag": "COMPACT", "desc": "Clean 2x2 setup with wide dual switches and sliders" }
    ]

    // ── STATE VARIABLES ──────────────────────────────────────────────────────
    property var savedConfig: null
    property var draftConfig: null
    property string activePresetId: "classic"
    property int selectedItemIndex: -1
    property int leftDeckTab: 0 // 0: Modules & Stack, 1: Active Inspector

    // Dragging state on canvas
    property int draggingIndex: -1
    property real dragStartX: 0
    property real dragStartY: 0
    property int previewTargetCol: 0
    property int previewTargetRow: 0
    property bool isDraggingActive: false

    function cloneObj(obj) {
        return JSON.parse(JSON.stringify(obj))
    }

    function markDirty() {
        root.isDirty = true
        root.changesStaged()
    }

    // ── LOAD & PERSISTENCE ───────────────────────────────────────────────────
    readonly property string configFilePath: {
        var h = Quickshell.env("HOME") || "/home/" + (Quickshell.env("USER") || "user")
        return h + "/.local/share/hyprconf/island.json"
    }

    Process {
        id: initConfigLoader
        command: ["python3", "-c", "import json, os; p=os.path.expanduser('~/.local/share/hyprconf/island.json'); d=json.load(open(p, encoding='utf-8')) if os.path.exists(p) else {}; print(json.dumps(d.get('control_center') or {}))"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (!text || text.trim().length === 0) return
                try {
                    var parsed = JSON.parse(text.trim())
                    if (parsed && parsed.sections && parsed.grid && parsed.grid.items) {
                        root.savedConfig = parsed
                        root.draftConfig = root.cloneObj(parsed)
                    } else {
                        root.savedConfig = root.cloneObj(root.defaultSchema)
                        root.draftConfig = root.cloneObj(root.defaultSchema)
                    }
                } catch(e) {
                    root.savedConfig = root.cloneObj(root.defaultSchema)
                    root.draftConfig = root.cloneObj(root.defaultSchema)
                }
                root.isDirty = false
            }
        }
    }

    function getDraftPayload() {
        return root.draftConfig ? root.cloneObj(root.draftConfig) : root.cloneObj(root.defaultSchema)
    }

    function commitSavedState() {
        if (!root.draftConfig) return
        root.savedConfig = root.cloneObj(root.draftConfig)
        root.isDirty = false

        // Broadcast to running Quickshell Dynamic Island notch via IPC
        var payloadStr = JSON.stringify(root.savedConfig)
        Quickshell.execDetached(["qs", "ipc", "-c", "island", "call", "island", "setControlCenter", payloadStr])
    }

    function discardChanges() {
        if (root.savedConfig) {
            root.draftConfig = root.cloneObj(root.savedConfig)
        } else {
            root.draftConfig = root.cloneObj(root.defaultSchema)
        }
        root.selectedItemIndex = -1
        root.isDirty = false
    }

    function resetDefaults() {
        root.draftConfig = root.cloneObj(root.defaultSchema)
        root.selectedItemIndex = -1
        root.markDirty()
    }

    // ── PRESETS ──────────────────────────────────────────────────────────────
    function applyPreset(name) {
        if (!root.draftConfig) return
        var sec = root.cloneObj(root.defaultSchema.sections)
        var items = []

        if (name === "classic") {
            items = [
                { "id": "network", "type": "toggle", "name": "Network", "x": 0, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "bluetooth", "type": "toggle", "name": "Bluetooth", "x": 1, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "caffeine", "type": "toggle", "name": "Caffeine", "x": 0, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "nightlight", "type": "toggle", "name": "Night Light", "x": 1, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "dnd", "type": "toggle", "name": "DND", "x": 0, "y": 2, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "performance", "type": "toggle", "name": "Performance", "x": 1, "y": 2, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "brightness", "type": "slider", "name": "Brightness", "x": 2, "y": 0, "colSpan": 1, "rowSpan": 3, "orientation": "vertical", "enabled": true },
                { "id": "volume", "type": "slider", "name": "Volume", "x": 3, "y": 0, "colSpan": 1, "rowSpan": 3, "orientation": "vertical", "enabled": true }
            ]
        } else if (name === "focus") {
            // Minimal Focus: flush top (no header/palette), 4 icon toggles + dual horizontal sliders
            for (var s0 = 0; s0 < sec.length; s0++) {
                if (sec[s0].id === "header" || sec[s0].id === "palette") {
                    sec[s0].enabled = false
                } else {
                    sec[s0].enabled = true
                }
            }
            items = [
                { "id": "network", "type": "toggle", "name": "Network", "x": 0, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "bluetooth", "type": "toggle", "name": "Bluetooth", "x": 1, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "caffeine", "type": "toggle", "name": "Caffeine", "x": 2, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "nightlight", "type": "toggle", "name": "Night Light", "x": 3, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "brightness", "type": "slider", "name": "Brightness", "x": 0, "y": 1, "colSpan": 2, "rowSpan": 1, "orientation": "horizontal", "enabled": true },
                { "id": "volume", "type": "slider", "name": "Volume", "x": 2, "y": 1, "colSpan": 2, "rowSpan": 1, "orientation": "horizontal", "enabled": true }
            ]
        } else if (name === "symmetry") {
            // Symmetric Deck: bookend vertical sliders (cols 0 & 3) framing a centered 2x2 toggle matrix
            items = [
                { "id": "brightness", "type": "slider", "name": "Brightness", "x": 0, "y": 0, "colSpan": 1, "rowSpan": 2, "orientation": "vertical", "enabled": true },
                { "id": "network", "type": "toggle", "name": "Network", "x": 1, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "bluetooth", "type": "toggle", "name": "Bluetooth", "x": 2, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "volume", "type": "slider", "name": "Volume", "x": 3, "y": 0, "colSpan": 1, "rowSpan": 2, "orientation": "vertical", "enabled": true },
                { "id": "caffeine", "type": "toggle", "name": "Caffeine", "x": 1, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "nightlight", "type": "toggle", "name": "Night Light", "x": 2, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true }
            ]
        } else if (name === "studio") {
            // Media Studio: profile hidden, wide horizontal console faders, mute toggle & player spotlight
            for (var s1 = 0; s1 < sec.length; s1++) {
                if (sec[s1].id === "profile" || sec[s1].id === "palette") {
                    sec[s1].enabled = false
                } else {
                    sec[s1].enabled = true
                }
            }
            items = [
                { "id": "volume", "type": "slider", "name": "Volume", "x": 0, "y": 0, "colSpan": 4, "rowSpan": 1, "orientation": "horizontal", "enabled": true },
                { "id": "brightness", "type": "slider", "name": "Brightness", "x": 0, "y": 1, "colSpan": 4, "rowSpan": 1, "orientation": "horizontal", "enabled": true },
                { "id": "mute", "type": "toggle", "name": "Mute Audio", "x": 0, "y": 2, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "network", "type": "toggle", "name": "Network", "x": 1, "y": 2, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "bluetooth", "type": "toggle", "name": "Bluetooth", "x": 2, "y": 2, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "performance", "type": "toggle", "name": "Performance", "x": 3, "y": 2, "colSpan": 1, "rowSpan": 1, "enabled": true }
            ]
        } else if (name === "horizontal") {
            items = [
                { "id": "network", "type": "toggle", "name": "Network", "x": 0, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "bluetooth", "type": "toggle", "name": "Bluetooth", "x": 1, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "caffeine", "type": "toggle", "name": "Caffeine", "x": 2, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "nightlight", "type": "toggle", "name": "Night Light", "x": 3, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "dnd", "type": "toggle", "name": "DND", "x": 0, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "performance", "type": "toggle", "name": "Performance", "x": 1, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "gamemode", "type": "toggle", "name": "Game Mode", "x": 2, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "mute", "type": "toggle", "name": "Mute Audio", "x": 3, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "brightness", "type": "slider", "name": "Brightness", "x": 0, "y": 2, "colSpan": 2, "rowSpan": 1, "orientation": "horizontal", "enabled": true },
                { "id": "volume", "type": "slider", "name": "Volume", "x": 2, "y": 2, "colSpan": 2, "rowSpan": 1, "orientation": "horizontal", "enabled": true }
            ]
        } else if (name === "full_width") {
            items = [
                { "id": "network", "type": "toggle", "name": "Network", "x": 0, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "bluetooth", "type": "toggle", "name": "Bluetooth", "x": 1, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "caffeine", "type": "toggle", "name": "Caffeine", "x": 2, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "nightlight", "type": "toggle", "name": "Night Light", "x": 3, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
                { "id": "brightness", "type": "slider", "name": "Brightness", "x": 0, "y": 1, "colSpan": 4, "rowSpan": 1, "orientation": "horizontal", "enabled": true },
                { "id": "volume", "type": "slider", "name": "Volume", "x": 0, "y": 2, "colSpan": 4, "rowSpan": 1, "orientation": "horizontal", "enabled": true }
            ]
        } else if (name === "compact") {
            items = [
                { "id": "network", "type": "toggle", "name": "Network", "x": 0, "y": 0, "colSpan": 2, "rowSpan": 1, "enabled": true },
                { "id": "bluetooth", "type": "toggle", "name": "Bluetooth", "x": 2, "y": 0, "colSpan": 2, "rowSpan": 1, "enabled": true },
                { "id": "brightness", "type": "slider", "name": "Brightness", "x": 0, "y": 1, "colSpan": 2, "rowSpan": 1, "orientation": "horizontal", "enabled": true },
                { "id": "volume", "type": "slider", "name": "Volume", "x": 2, "y": 1, "colSpan": 2, "rowSpan": 1, "orientation": "horizontal", "enabled": true }
            ]
        }

        root.draftConfig = {
            "sections": sec,
            "grid": { "columns": 4, "items": items }
        }
        root.activePresetId = name
        root.selectedItemIndex = -1
        root.markDirty()
    }

    function isPresetActive(presetId) {
        if (root.activePresetId === presetId) return true
        if (!root.draftConfig || !root.draftConfig.grid || !root.draftConfig.grid.items) return false
        var items = root.draftConfig.grid.items
        var sec = root.draftConfig.sections || []
        if (presetId === "classic") {
            return items.length === 8 && items.some(function(i){ return i.id === "brightness" && i.orientation === "vertical" && i.x === 2 })
        }
        if (presetId === "focus") {
            var hDisabled = sec.some(function(s){ return s.id === "header" && !s.enabled })
            return hDisabled && items.length === 6 && items.some(function(i){ return i.id === "brightness" && i.colSpan === 2 && i.y === 1 })
        }
        if (presetId === "symmetry") {
            return items.length === 6 && items.some(function(i){ return i.id === "brightness" && i.x === 0 && i.orientation === "vertical" }) && items.some(function(i){ return i.id === "volume" && i.x === 3 && i.orientation === "vertical" })
        }
        if (presetId === "studio") {
            var pDisabled = sec.some(function(s){ return s.id === "profile" && !s.enabled })
            return pDisabled && items.some(function(i){ return i.id === "volume" && i.colSpan === 4 && i.y === 0 })
        }
        if (presetId === "horizontal") {
            return items.length === 10 && items.some(function(i){ return i.id === "brightness" && i.colSpan === 2 && i.y === 2 })
        }
        if (presetId === "full_width") {
            return items.length === 6 && items.some(function(i){ return i.id === "brightness" && i.colSpan === 4 && i.y === 1 })
        }
        if (presetId === "compact") {
            return items.length === 4 && items.some(function(i){ return i.id === "network" && i.colSpan === 2 })
        }
        return false
    }

    function cyclePreset(delta) {
        if (!root.presetCatalog || root.presetCatalog.length === 0) return
        var currentIndex = -1
        for (var i = 0; i < root.presetCatalog.length; i++) {
            if (root.presetCatalog[i].id === root.activePresetId || root.isPresetActive(root.presetCatalog[i].id)) {
                currentIndex = i
                break
            }
        }
        var nextIndex = 0
        if (currentIndex === -1) {
            nextIndex = delta > 0 ? 0 : root.presetCatalog.length - 1
        } else {
            nextIndex = currentIndex + delta
            if (nextIndex < 0) nextIndex = root.presetCatalog.length - 1
            if (nextIndex >= root.presetCatalog.length) nextIndex = 0
        }
        root.applyPreset(root.presetCatalog[nextIndex].id)
        root.ensurePresetVisible(nextIndex)
    }

    function ensurePresetVisible(index) {
        if (typeof presetFlickable !== "undefined" && presetFlickable) {
            var chipEstimatedW = 105
            var targetX = Math.max(0, Math.min(presetFlickable.contentWidth - presetFlickable.width, (index * (chipEstimatedW + 6)) - (presetFlickable.width / 2) + (chipEstimatedW / 2)))
            presetFlickable.contentX = targetX
        }
    }

    // ── SECTION OPERATIONS ───────────────────────────────────────────────────
    function moveSection(index, delta) {
        if (!root.draftConfig || !root.draftConfig.sections) return
        var targetIndex = index + delta
        if (targetIndex < 0 || targetIndex >= root.draftConfig.sections.length) return
        var list = root.cloneObj(root.draftConfig.sections)
        var temp = list[index]
        list[index] = list[targetIndex]
        list[targetIndex] = temp
        root.draftConfig.sections = list
        root.draftConfig = root.cloneObj(root.draftConfig)
        root.markDirty()
    }

    function toggleSection(index) {
        if (!root.draftConfig || !root.draftConfig.sections) return
        var list = root.cloneObj(root.draftConfig.sections)
        list[index].enabled = !list[index].enabled
        root.draftConfig.sections = list
        root.draftConfig = root.cloneObj(root.draftConfig)
        root.markDirty()
    }

    // ── GRID ITEM OPERATIONS ─────────────────────────────────────────────────
    function getActiveGridItems() {
        if (!root.draftConfig || !root.draftConfig.grid || !root.draftConfig.grid.items) return []
        return root.draftConfig.grid.items
    }

    function getUnplacedModules() {
        var active = getActiveGridItems()
        var placedMap = {}
        for (var i = 0; i < active.length; i++) {
            placedMap[active[i].id] = true
        }
        var unplaced = []
        for (var j = 0; j < root.moduleCatalog.length; j++) {
            var mod = root.moduleCatalog[j]
            if (!placedMap[mod.id]) {
                unplaced.push(mod)
            }
        }
        return unplaced
    }

    function findFirstAvailableSlot(colSpan, rowSpan) {
        var active = getActiveGridItems()
        var occupied = {}
        for (var i = 0; i < active.length; i++) {
            var it = active[i]
            for (var c = it.x; c < it.x + (it.colSpan || 1); c++) {
                for (var r = it.y; r < it.y + (it.rowSpan || 1); r++) {
                    occupied[c + "_" + r] = true
                }
            }
        }

        for (var row = 0; row < 6; row++) {
            for (var col = 0; col <= (4 - colSpan); col++) {
                var canFit = true
                for (var dc = 0; dc < colSpan; dc++) {
                    for (var dr = 0; dr < rowSpan; dr++) {
                        if (occupied[(col + dc) + "_" + (row + dr)]) {
                            canFit = false
                            break
                        }
                    }
                    if (!canFit) break
                }
                if (canFit) {
                    return { "x": col, "y": row }
                }
            }
        }
        return { "x": 0, "y": 3 }
    }

    function addModuleToGrid(modId) {
        if (!root.draftConfig) return
        var mod = null
        for (var i = 0; i < root.moduleCatalog.length; i++) {
            if (root.moduleCatalog[i].id === modId) {
                mod = root.moduleCatalog[i]
                break
            }
        }
        if (!mod) return

        var isSlider = (mod.type === "slider")
        var cSpan = isSlider ? 2 : 1
        var rSpan = 1
        var orient = isSlider ? "horizontal" : "vertical"

        var slot = findFirstAvailableSlot(cSpan, rSpan)
        var newItem = {
            "id": mod.id,
            "type": mod.type,
            "name": mod.name,
            "x": slot.x,
            "y": slot.y,
            "colSpan": cSpan,
            "rowSpan": rSpan,
            "orientation": orient,
            "enabled": true
        }

        var items = root.cloneObj(root.draftConfig.grid.items)
        items.push(newItem)
        root.draftConfig.grid.items = items
        root.draftConfig = root.cloneObj(root.draftConfig)
        root.selectedItemIndex = items.length - 1
        root.leftDeckTab = 1
        root.markDirty()
    }

    function removeItemFromGrid(index) {
        if (!root.draftConfig || !root.draftConfig.grid || !root.draftConfig.grid.items) return
        var items = root.cloneObj(root.draftConfig.grid.items)
        if (index < 0 || index >= items.length) return
        items.splice(index, 1)
        root.draftConfig.grid.items = items
        root.draftConfig = root.cloneObj(root.draftConfig)
        root.selectedItemIndex = -1
        root.markDirty()
    }

    function setItemOrientation(index, orient) {
        if (!root.draftConfig || !root.draftConfig.grid || !root.draftConfig.grid.items) return
        var items = root.cloneObj(root.draftConfig.grid.items)
        if (index < 0 || index >= items.length) return

        var it = items[index]
        if (it.type !== "slider") return

        it.orientation = orient
        if (orient === "horizontal") {
            if (it.rowSpan > 1 && it.colSpan === 1) {
                it.colSpan = Math.min(4, Math.max(2, it.rowSpan))
                it.rowSpan = 1
            }
            if (it.x + it.colSpan > 4) it.x = Math.max(0, 4 - it.colSpan)
        } else {
            it.colSpan = 1
            it.rowSpan = 3
            if (it.x > 3) it.x = 3
        }

        items[index] = it
        root.draftConfig.grid.items = items
        root.draftConfig = root.cloneObj(root.draftConfig)
        root.markDirty()
    }

    function setItemDimensions(index, cols, rows) {
        if (!root.draftConfig || !root.draftConfig.grid || !root.draftConfig.grid.items) return
        var items = root.cloneObj(root.draftConfig.grid.items)
        if (index < 0 || index >= items.length) return

        var it = items[index]
        it.colSpan = Math.max(1, Math.min(4, cols))
        it.rowSpan = Math.max(1, Math.min(4, rows))
        if (it.type === "slider") {
            it.orientation = (it.colSpan > it.rowSpan) ? "horizontal" : "vertical"
        }
        if (it.x + it.colSpan > 4) {
            it.x = Math.max(0, 4 - it.colSpan)
        }

        items[index] = it
        root.draftConfig.grid.items = items
        root.draftConfig = root.cloneObj(root.draftConfig)
        root.markDirty()
    }

    function updateItemPosition(index, newCol, newRow) {
        if (!root.draftConfig || !root.draftConfig.grid || !root.draftConfig.grid.items) return
        var items = root.cloneObj(root.draftConfig.grid.items)
        if (index < 0 || index >= items.length) return

        var it = items[index]
        it.x = Math.max(0, Math.min(4 - (it.colSpan || 1), newCol))
        it.y = Math.max(0, Math.min(5, newRow))
        items[index] = it
        root.draftConfig.grid.items = items
        root.draftConfig = root.cloneObj(root.draftConfig)
        root.markDirty()
    }

    // Compute dynamic row count of active grid
    readonly property int activeGridRowCount: {
        var items = getActiveGridItems()
        var maxR = 2
        for (var i = 0; i < items.length; i++) {
            var it = items[i]
            var bot = (it.y || 0) + (it.rowSpan || 1)
            if (bot > maxR) maxR = bot
        }
        return Math.min(6, maxR)
    }

    // ── LAYOUT ROOT ──────────────────────────────────────────────────────────
    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // ── TOP TERMINAL-STYLE TOOLBAR: BREADCRUMBS & ARCHETYPE PRESETS ──────
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 46
            radius: 12
            color: Theme.alpha(Theme.surface, 0.65)
            border.width: 1
            border.color: Theme.alpha(Theme.foreground, 0.08)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 12

                // Terminal Breadcrumb Title
                Row {
                    spacing: 8
                    Layout.alignment: Qt.AlignVCenter

                    Rectangle {
                        width: 7
                        height: 7
                        radius: 3.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.isDirty ? Theme.accent : Theme.secondary
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: root.isDirty
                            NumberAnimation { from: 0.3; to: 1.0; duration: 600; easing.type: Easing.InOutQuad }
                            NumberAnimation { from: 1.0; to: 0.3; duration: 600; easing.type: Easing.InOutQuad }
                        }
                    }

                    Text {
                        text: "CONTROL_CENTER_STUDIO"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "::"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 11
                        color: Theme.alpha(Theme.foreground, 0.35)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: root.isDirty ? "MODIFIED (UNSAVED)" : "SCHEMA_SYNCED"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: root.isDirty ? Theme.accent : Theme.alpha(Theme.foreground, 0.55)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                Item { Layout.fillWidth: true }

                // Quick Archetype Presets Flickable Container
                Flickable {
                    id: presetFlickable
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    Layout.alignment: Qt.AlignVCenter
                    contentWidth: presetRow.implicitWidth + 24
                    contentHeight: 30
                    flickableDirection: Flickable.HorizontalFlick
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    WheelHandler {
                        target: null
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: function(event) {
                            var delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                            if (delta < 0) {
                                root.cyclePreset(1)
                            } else if (delta > 0) {
                                root.cyclePreset(-1)
                            }
                        }
                    }

                    Row {
                        id: presetRow
                        x: Math.max(0, presetFlickable.width - implicitWidth)
                        spacing: 6

                        Repeater {
                            model: root.presetCatalog

                            Rectangle {
                                required property var modelData
                                height: 26
                                width: presetChipRow.implicitWidth + 22
                                radius: 13
                                color: root.isPresetActive(modelData.id) ?
                                       Theme.alpha(Theme.accent, 0.22) :
                                       (presetMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.12) : Theme.alpha(Theme.surface, 0.80))
                                border.width: 1
                                border.color: root.isPresetActive(modelData.id) ?
                                              Theme.accent :
                                              (presetMouse.containsMouse ? Theme.alpha(Theme.accent, 0.40) : Theme.alpha(Theme.foreground, 0.10))
                                scale: presetMouse.pressed ? 0.95 : (presetMouse.containsMouse ? 1.03 : 1.0)
                                Behavior on scale { NumberAnimation { duration: 100 } }

                                Row {
                                    id: presetChipRow
                                    anchors.centerIn: parent
                                    spacing: 5

                                    Rectangle {
                                        width: 5
                                        height: 5
                                        radius: 2.5
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: Theme.accent
                                        visible: root.isPresetActive(parent.parent.modelData.id)
                                    }

                                    Text {
                                        text: parent.parent.modelData.name
                                        font.family: "Outfit"
                                        font.pixelSize: 10
                                        font.weight: root.isPresetActive(parent.parent.modelData.id) ? Font.Bold : Font.Medium
                                        color: root.isPresetActive(parent.parent.modelData.id) ? Theme.accent : (presetMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.85))
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                MouseArea {
                                    id: presetMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.applyPreset(parent.modelData.id)
                                    onWheel: function(wheel) {
                                        var delta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x
                                        if (delta < 0) {
                                            root.cyclePreset(1)
                                        } else if (delta > 0) {
                                            root.cyclePreset(-1)
                                        }
                                        wheel.accepted = true
                                    }
                                }
                            }
                        }

                        // Reset to Defaults Button
                        Rectangle {
                            height: 26
                            width: resetRow.implicitWidth + 18
                            radius: 13
                            color: resetMouse.containsMouse ? Theme.alpha(Theme.error, 0.20) : Theme.alpha(Theme.surface, 0.80)
                            border.width: 1
                            border.color: resetMouse.containsMouse ? Theme.alpha(Theme.error, 0.45) : Theme.alpha(Theme.foreground, 0.10)
                            scale: resetMouse.pressed ? 0.95 : (resetMouse.containsMouse ? 1.03 : 1.0)
                            Behavior on scale { NumberAnimation { duration: 100 } }

                            Row {
                                id: resetRow
                                anchors.centerIn: parent
                                spacing: 5

                                Image {
                                    width: 11
                                    height: 11
                                    anchors.verticalCenter: parent.verticalCenter
                                    source: root.resetSvg
                                }

                                Text {
                                    text: "Reset"
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    color: resetMouse.containsMouse ? Theme.error : Theme.alpha(Theme.foreground, 0.75)
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                id: resetMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.resetDefaults()
                            }
                        }
                    }
                }
            }
        }

        // ── MAIN WORKSPACE: 2-COLUMN MODULAR DECK & INTERACTIVE BLUEPRINT ─────
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // ═════════════════════════════════════════════════════════════════
            // LEFT COLUMN: LINUX MODULAR DECK & INSPECTOR (~340px)
            // ═════════════════════════════════════════════════════════════════
            Rectangle {
                Layout.preferredWidth: 340
                Layout.fillHeight: true
                radius: 14
                color: Theme.alpha(Theme.surface, 0.70)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.08)
                clip: true

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0

                    // Left Deck Tab Header
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        color: Theme.alpha(Theme.background, 0.50)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.06)

                        RowLayout {
                            anchors.fill: parent
                            spacing: 0

                            // Tab 0: Modules & Stack
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                color: (root.leftDeckTab === 0) ? Theme.alpha(Theme.surface, 0.85) : "transparent"
                                border.width: 0

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 2
                                    color: Theme.accent
                                    visible: (root.leftDeckTab === 0)
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: "Modules & Stack"
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: (root.leftDeckTab === 0) ? Font.Bold : Font.Normal
                                    color: (root.leftDeckTab === 0) ? Theme.accent : Theme.alpha(Theme.foreground, 0.60)
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.leftDeckTab = 0
                                }
                            }

                            // Tab 1: Active Inspector
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                color: (root.leftDeckTab === 1) ? Theme.alpha(Theme.surface, 0.85) : "transparent"
                                border.width: 0

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 2
                                    color: Theme.accent
                                    visible: (root.leftDeckTab === 1)
                                }

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 5

                                    Rectangle {
                                        width: 5; height: 5; radius: 2.5
                                        color: (root.selectedItemIndex >= 0) ? Theme.accent : Theme.alpha(Theme.foreground, 0.3)
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Text {
                                        text: "Tile Inspector"
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                        font.weight: (root.leftDeckTab === 1) ? Font.Bold : Font.Normal
                                        color: (root.leftDeckTab === 1) ? Theme.accent : Theme.alpha(Theme.foreground, 0.60)
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.leftDeckTab = 1
                                }
                            }
                        }
                    }

                    // Deck Tab Contents
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        // ── TAB 0: MODULES & STACK ───────────────────────────
                        Flickable {
                            id: deckFlickable
                            anchors.fill: parent
                            visible: root.leftDeckTab === 0
                            contentWidth: width
                            contentHeight: deckContentCol.implicitHeight + 20
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                            WheelHandler {
                                target: null
                                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                onWheel: function(event) {
                                    deckFlickable.contentY = Math.max(0, Math.min(deckFlickable.contentHeight - deckFlickable.height, deckFlickable.contentY - event.angleDelta.y))
                                }
                            }

                            Column {
                                id: deckContentCol
                                width: parent.width - 20
                                x: 10
                                y: 10
                                spacing: 14

                                // ── 1. ARCHETYPE PRESETS (MINIMAL, CLEAN & MODERN) ──
                                Column {
                                    width: parent.width
                                    spacing: 8

                                    Row {
                                        spacing: 6
                                        Text {
                                            text: "// ARCHETYPE_PRESETS"
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            color: Theme.accent
                                        }
                                        Text {
                                            text: "(Clean & Modern)"
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: 10
                                            color: Theme.alpha(Theme.foreground, 0.45)
                                        }

                                        WheelHandler {
                                            target: null
                                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                            onWheel: function(event) {
                                                var delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                                                if (delta < 0) root.cyclePreset(1)
                                                else if (delta > 0) root.cyclePreset(-1)
                                            }
                                        }
                                    }

                                    Text {
                                        text: "Select a curated layout archetype or customize individual modules below."
                                        font.family: "Outfit"
                                        font.pixelSize: 10
                                        color: Theme.alpha(Theme.foreground, 0.50)
                                        wrapMode: Text.WordWrap
                                        width: parent.width
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 6

                                        Repeater {
                                            model: root.presetCatalog

                                            Rectangle {
                                                required property var modelData
                                                width: parent.width
                                                height: 48
                                                radius: 9
                                                color: root.isPresetActive(modelData.id) ?
                                                       Theme.alpha(Theme.accent, 0.16) :
                                                       (cardMouse.containsMouse ? Theme.alpha(Theme.surface, 0.95) : Theme.alpha(Theme.surface, 0.50))
                                                border.width: 1
                                                border.color: root.isPresetActive(modelData.id) ?
                                                              Theme.accent :
                                                              (cardMouse.containsMouse ? Theme.alpha(Theme.accent, 0.35) : Theme.alpha(Theme.foreground, 0.08))

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 10
                                                    spacing: 8

                                                    Column {
                                                        Layout.fillWidth: true
                                                        Layout.alignment: Qt.AlignVCenter
                                                        spacing: 2

                                                        Row {
                                                            spacing: 6
                                                            Text {
                                                                text: modelData.name
                                                                font.family: "Outfit"
                                                                font.pixelSize: 11
                                                                font.weight: Font.DemiBold
                                                                color: root.isPresetActive(modelData.id) ? Theme.accent : Theme.foreground
                                                            }
                                                            Rectangle {
                                                                height: 14
                                                                width: tagTxt.implicitWidth + 8
                                                                radius: 3
                                                                color: root.isPresetActive(modelData.id) ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.foreground, 0.08)
                                                                anchors.verticalCenter: parent.verticalCenter

                                                                Text {
                                                                    id: tagTxt
                                                                    anchors.centerIn: parent
                                                                    text: modelData.tag
                                                                    font.family: "JetBrains Mono"
                                                                    font.pixelSize: 8
                                                                    font.weight: Font.Bold
                                                                    color: root.isPresetActive(modelData.id) ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)
                                                                }
                                                            }
                                                        }

                                                        Text {
                                                            text: modelData.desc
                                                            font.family: "Outfit"
                                                            font.pixelSize: 9
                                                            color: Theme.alpha(Theme.foreground, 0.55)
                                                            elide: Text.ElideRight
                                                            width: parent.width
                                                        }
                                                    }

                                                    Rectangle {
                                                        width: 22
                                                        height: 22
                                                        radius: 11
                                                        Layout.alignment: Qt.AlignVCenter
                                                        color: root.isPresetActive(modelData.id) ? Theme.accent : (cardMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.15) : "transparent")
                                                        border.width: root.isPresetActive(modelData.id) ? 0 : 1
                                                        border.color: Theme.alpha(Theme.foreground, 0.15)

                                                        Image {
                                                            anchors.centerIn: parent
                                                            width: 10; height: 10
                                                            source: root.arrowRightSvg
                                                            opacity: root.isPresetActive(modelData.id) ? 1.0 : (cardMouse.containsMouse ? 0.9 : 0.4)
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    id: cardMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.applyPreset(parent.modelData.id)
                                                    onWheel: function(wheel) {
                                                        if (wheel.modifiers & Qt.ShiftModifier || Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y)) {
                                                            var delta = wheel.angleDelta.x !== 0 ? wheel.angleDelta.x : wheel.angleDelta.y
                                                            if (delta < 0) root.cyclePreset(1)
                                                            else if (delta > 0) root.cyclePreset(-1)
                                                            wheel.accepted = true
                                                        } else {
                                                            deckFlickable.contentY = Math.max(0, Math.min(deckFlickable.contentHeight - deckFlickable.height, deckFlickable.contentY - wheel.angleDelta.y))
                                                            wheel.accepted = true
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 1
                                    color: Theme.alpha(Theme.foreground, 0.08)
                                }

                                // ── 2. AVAILABLE MODULES TRAY (ADD TO GRID) ───
                                Column {
                                    width: parent.width
                                    spacing: 6

                                    Row {
                                        spacing: 6
                                        Text {
                                            text: "// AVAILABLE_MODULES"
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            color: Theme.accent
                                        }
                                        Text {
                                            text: "(" + root.getUnplacedModules().length + ")"
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: 10
                                            color: Theme.alpha(Theme.foreground, 0.45)
                                        }
                                    }

                                    Text {
                                        text: "Click any module chip below to inject it into the next free slot on the 4-column matrix."
                                        font.family: "Outfit"
                                        font.pixelSize: 10
                                        color: Theme.alpha(Theme.foreground, 0.50)
                                        wrapMode: Text.WordWrap
                                        width: parent.width
                                    }

                                    Flow {
                                        width: parent.width
                                        spacing: 6

                                        Repeater {
                                            model: root.getUnplacedModules()

                                            Rectangle {
                                                required property var modelData
                                                height: 28
                                                width: chipRow.implicitWidth + 16
                                                radius: 8
                                                color: chipMouse.containsMouse ? Theme.alpha(Theme.accent, 0.20) : Theme.alpha(Theme.surface, 0.85)
                                                border.width: 1
                                                border.color: chipMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)
                                                scale: chipMouse.pressed ? 0.94 : (chipMouse.containsMouse ? 1.04 : 1.0)
                                                Behavior on scale { NumberAnimation { duration: 90 } }

                                                Row {
                                                    id: chipRow
                                                    anchors.centerIn: parent
                                                    spacing: 6

                                                    Image {
                                                        width: 12; height: 12
                                                        source: root.plusSvg
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }

                                                    Image {
                                                        width: 13; height: 13
                                                        source: root.getItemIconSvg(parent.parent.modelData.id)
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }

                                                    Text {
                                                        text: parent.parent.modelData.name
                                                        font.family: "Outfit"
                                                        font.pixelSize: 11
                                                        font.weight: Font.DemiBold
                                                        color: chipMouse.containsMouse ? Theme.accent : Theme.foreground
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }
                                                }

                                                MouseArea {
                                                    id: chipMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.addModuleToGrid(parent.modelData.id)
                                                }
                                            }
                                        }

                                        Item {
                                            visible: root.getUnplacedModules().length === 0
                                            width: parent.width
                                            height: 24
                                            Text {
                                                text: "All catalog modules are currently active on the grid."
                                                font.family: "Outfit"
                                                font.pixelSize: 11
                                                font.italic: true
                                                color: Theme.alpha(Theme.foreground, 0.40)
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 1
                                    color: Theme.alpha(Theme.foreground, 0.08)
                                }

                                // ── 3. MAJOR SECTIONS STACK REORDERER ─────────
                                Column {
                                    width: parent.width
                                    spacing: 6

                                    Row {
                                        spacing: 6
                                        Text {
                                            text: "// STACK_SECTIONS"
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            color: Theme.accent
                                        }
                                        Text {
                                            text: "Reorder & Toggle"
                                            font.family: "Outfit"
                                            font.pixelSize: 10
                                            color: Theme.alpha(Theme.foreground, 0.45)
                                        }
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 5

                                        Repeater {
                                            model: root.draftConfig ? root.draftConfig.sections : []

                                            Rectangle {
                                                required property var modelData
                                                required property int index
                                                width: parent.width
                                                height: 38
                                                radius: 8
                                                color: secMouse.containsMouse ? Theme.alpha(Theme.surface, 0.95) : Theme.alpha(Theme.surface, 0.65)
                                                border.width: 1
                                                border.color: secMouse.containsMouse ? Theme.alpha(Theme.accent, 0.35) : Theme.alpha(Theme.foreground, 0.08)

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 8
                                                    anchors.rightMargin: 8
                                                    spacing: 8

                                                    // Monospace Index Badge
                                                    Text {
                                                        text: "0" + (index + 1)
                                                        font.family: "JetBrains Mono"
                                                        font.pixelSize: 10
                                                        font.weight: Font.Bold
                                                        color: parent.parent.modelData.enabled ? Theme.accent : Theme.alpha(Theme.foreground, 0.3)
                                                    }

                                                    // Title
                                                    Column {
                                                        Layout.fillWidth: true
                                                        spacing: 1

                                                        Text {
                                                            text: parent.parent.parent.modelData.name
                                                            font.family: "Outfit"
                                                            font.pixelSize: 12
                                                            font.weight: Font.DemiBold
                                                            color: parent.parent.parent.modelData.enabled ? Theme.foreground : Theme.alpha(Theme.foreground, 0.4)
                                                            elide: Text.ElideRight
                                                        }
                                                    }

                                                    // Move Up Button
                                                    Rectangle {
                                                        width: 20; height: 20; radius: 5
                                                        color: upMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.15) : "transparent"
                                                        visible: index > 0
                                                        Image {
                                                            anchors.centerIn: parent
                                                            width: 11; height: 11
                                                            source: root.arrowUpSvg
                                                        }
                                                        MouseArea {
                                                            id: upMouse
                                                            anchors.fill: parent
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: root.moveSection(index, -1)
                                                        }
                                                    }

                                                    // Move Down Button
                                                    Rectangle {
                                                        width: 20; height: 20; radius: 5
                                                        color: downMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.15) : "transparent"
                                                        visible: index < (root.draftConfig.sections.length - 1)
                                                        Image {
                                                            anchors.centerIn: parent
                                                            width: 11; height: 11
                                                            source: root.arrowDownSvg
                                                        }
                                                        MouseArea {
                                                            id: downMouse
                                                            anchors.fill: parent
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: root.moveSection(index, 1)
                                                        }
                                                    }

                                                    // Toggle Visibility Capsule
                                                    CapsuleSwitch {
                                                        checked: parent.parent.modelData.enabled
                                                        onToggled: {
                                                            root.toggleSection(index)
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    id: secMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    acceptedButtons: Qt.NoButton
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ── TAB 1: ACTIVE TILE INSPECTOR ─────────────────────
                        Flickable {
                            anchors.fill: parent
                            visible: root.leftDeckTab === 1
                            contentWidth: width
                            contentHeight: inspectorCol.implicitHeight + 20
                            clip: true

                            Column {
                                id: inspectorCol
                                width: parent.width - 20
                                x: 10
                                y: 10
                                spacing: 14

                                // Empty State Prompt
                                Item {
                                    visible: (root.selectedItemIndex < 0 || !root.draftConfig || root.selectedItemIndex >= root.draftConfig.grid.items.length)
                                    width: parent.width
                                    height: 180

                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 8
                                        width: parent.width - 20

                                        Rectangle {
                                            width: 36; height: 36; radius: 18
                                            color: Theme.alpha(Theme.accent, 0.15)
                                            border.color: Theme.alpha(Theme.accent, 0.35)
                                            border.width: 1
                                            anchors.horizontalCenter: parent.horizontalCenter

                                            Image {
                                                anchors.centerIn: parent
                                                width: 18; height: 18
                                                source: root.moveSvg
                                            }
                                        }

                                        Text {
                                            text: "NO TILE SELECTED"
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: 11
                                            font.weight: Font.Bold
                                            color: Theme.accent
                                            horizontalAlignment: Text.AlignHCenter
                                            anchors.horizontalCenter: parent.horizontalCenter
                                        }

                                        Text {
                                            text: "Click any toggle tile or slider on the right canvas to inspect its orientation, resize columns/rows, or remove it."
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            color: Theme.alpha(Theme.foreground, 0.50)
                                            wrapMode: Text.WordWrap
                                            horizontalAlignment: Text.AlignHCenter
                                            width: parent.width
                                        }
                                    }
                                }

                                // Active Selection Card
                                Column {
                                    visible: (root.selectedItemIndex >= 0 && root.draftConfig && root.selectedItemIndex < root.draftConfig.grid.items.length)
                                    width: parent.width
                                    spacing: 12

                                    readonly property var currItem: (root.selectedItemIndex >= 0 && root.draftConfig && root.selectedItemIndex < root.draftConfig.grid.items.length)
                                        ? root.draftConfig.grid.items[root.selectedItemIndex]
                                        : null

                                    Row {
                                        spacing: 8
                                        anchors.horizontalCenter: parent.horizontalCenter

                                        Rectangle {
                                            width: 32; height: 32; radius: 8
                                            color: Theme.alpha(Theme.accent, 0.20)
                                            border.color: Theme.accent
                                            border.width: 1
                                            anchors.verticalCenter: parent.verticalCenter

                                            Image {
                                                anchors.centerIn: parent
                                                width: 16; height: 16
                                                source: parent.parent.parent.currItem ? root.getItemIconSvg(parent.parent.parent.currItem.id) : ""
                                            }
                                        }

                                        Column {
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 1

                                            Text {
                                                text: parent.parent.parent.currItem ? parent.parent.parent.currItem.name : ""
                                                font.family: "Outfit"
                                                font.pixelSize: 14
                                                font.weight: Font.Bold
                                                color: Theme.foreground
                                            }

                                            Text {
                                                text: "id: " + (parent.parent.parent.currItem ? parent.parent.parent.currItem.id : "")
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: 10
                                                color: Theme.alpha(Theme.foreground, 0.5)
                                            }
                                        }
                                    }

                                    // Coordinates Readout
                                    Rectangle {
                                        width: parent.width
                                        height: 32
                                        radius: 6
                                        color: Theme.alpha(Theme.surface, 0.85)
                                        border.width: 1
                                        border.color: Theme.alpha(Theme.foreground, 0.08)

                                        Row {
                                            anchors.centerIn: parent
                                            spacing: 12

                                            Text {
                                                text: "Grid Slot: (" + (parent.parent.parent.currItem ? parent.parent.parent.currItem.x : 0) + ", " + (parent.parent.parent.currItem ? parent.parent.parent.currItem.y : 0) + ")"
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: 10
                                                color: Theme.accent
                                            }

                                            Text {
                                                text: "Span: " + (parent.parent.parent.currItem ? parent.parent.parent.currItem.colSpan : 1) + "x" + (parent.parent.parent.currItem ? parent.parent.parent.currItem.rowSpan : 1)
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: 10
                                                color: Theme.foreground
                                            }
                                        }
                                    }

                                    // Slider Orientation Toggle (if slider)
                                    Column {
                                        width: parent.width
                                        spacing: 6
                                        visible: parent.currItem && parent.currItem.type === "slider"

                                        Text {
                                            text: "Orientation"
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                            color: Theme.foreground
                                        }

                                        Row {
                                            spacing: 6
                                            width: parent.width

                                            Rectangle {
                                                width: (parent.width - 6) / 2
                                                height: 30
                                                radius: 8
                                                color: (inspectorCol.currItem && inspectorCol.currItem.orientation !== "horizontal") ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.background, 0.45)
                                                border.width: 1
                                                border.color: (inspectorCol.currItem && inspectorCol.currItem.orientation !== "horizontal") ? Theme.accent : Theme.alpha(Theme.foreground, 0.08)

                                                Row {
                                                    anchors.centerIn: parent
                                                    spacing: 4
                                                    Image {
                                                        width: 12; height: 12
                                                        source: root.sliderVertSvg
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }
                                                    Text {
                                                        text: "Vertical"
                                                        font.family: "Outfit"
                                                        font.pixelSize: 10
                                                        font.weight: Font.DemiBold
                                                        color: (inspectorCol.currItem && inspectorCol.currItem.orientation !== "horizontal") ? Theme.accent : Theme.alpha(Theme.foreground, 0.80)
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.setItemOrientation(root.selectedItemIndex, "vertical")
                                                }
                                            }

                                            Rectangle {
                                                width: (parent.width - 6) / 2
                                                height: 30
                                                radius: 8
                                                color: (inspectorCol.currItem && inspectorCol.currItem.orientation === "horizontal") ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.background, 0.45)
                                                border.width: 1
                                                border.color: (inspectorCol.currItem && inspectorCol.currItem.orientation === "horizontal") ? Theme.accent : Theme.alpha(Theme.foreground, 0.08)

                                                Row {
                                                    anchors.centerIn: parent
                                                    spacing: 4
                                                    Image {
                                                        width: 12; height: 12
                                                        source: root.sliderHorizSvg
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }
                                                    Text {
                                                        text: "Horizontal"
                                                        font.family: "Outfit"
                                                        font.pixelSize: 10
                                                        font.weight: Font.DemiBold
                                                        color: (inspectorCol.currItem && inspectorCol.currItem.orientation === "horizontal") ? Theme.accent : Theme.alpha(Theme.foreground, 0.80)
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.setItemOrientation(root.selectedItemIndex, "horizontal")
                                                }
                                            }
                                        }
                                    }

                                    // Size Span Presets
                                    Column {
                                        width: parent.width
                                        spacing: 6

                                        Text {
                                            text: "Dimensions (Cols × Rows)"
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                            color: Theme.foreground
                                        }

                                        Grid {
                                            columns: 2
                                            spacing: 6
                                            width: parent.width

                                            Repeater {
                                                model: (inspectorCol.currItem && inspectorCol.currItem.type === "slider")
                                                    ? [
                                                        { "c": 1, "r": 3, "label": "1x3 Vertical" },
                                                        { "c": 2, "r": 1, "label": "2x1 Horizontal" },
                                                        { "c": 4, "r": 1, "label": "4x1 Full-Width" },
                                                        { "c": 2, "r": 2, "label": "2x2 Large" }
                                                      ]
                                                    : [
                                                        { "c": 1, "r": 1, "label": "1x1 Standard" },
                                                        { "c": 2, "r": 1, "label": "2x1 Wide" },
                                                        { "c": 4, "r": 1, "label": "4x1 Full Row" },
                                                        { "c": 1, "r": 2, "label": "1x2 Tall" }
                                                      ]

                                                Rectangle {
                                                    required property var modelData
                                                    width: (inspectorCol.width - 6) / 2
                                                    height: 28
                                                    radius: 6
                                                    readonly property bool isCurr: Boolean(inspectorCol.currItem && inspectorCol.currItem.colSpan === modelData.c && inspectorCol.currItem.rowSpan === modelData.r)
                                                    color: isCurr ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.surface, 0.8)
                                                    border.width: 1
                                                    border.color: isCurr ? Theme.accent : Theme.alpha(Theme.foreground, 0.1)

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: parent.modelData.label
                                                        font.family: "Outfit"
                                                        font.pixelSize: 10
                                                        font.weight: parent.isCurr ? Font.Bold : Font.Normal
                                                        color: parent.isCurr ? Theme.accent : Theme.foreground
                                                    }

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.setItemDimensions(root.selectedItemIndex, parent.modelData.c, parent.modelData.r)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // ── NIGHT LIGHT TILE INSPECTOR OPTIONS ───
                                    Column {
                                        width: parent.width
                                        spacing: 8
                                        visible: Boolean(inspectorCol.currItem && inspectorCol.currItem.id === "nightlight")

                                        Rectangle {
                                            width: parent.width; height: 1
                                            color: Theme.alpha(Theme.foreground, 0.08)
                                        }

                                        Text {
                                            text: "Night Light Schedule & Options"
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.Bold
                                            color: Theme.accent
                                        }

                                        Row {
                                            spacing: 6
                                            width: parent.width

                                            // Auto Chip
                                            Rectangle {
                                                width: (parent.width - 6) / 2
                                                height: 28
                                                radius: 6
                                                readonly property bool isSel: root.ccNightLightScheduleType === "auto"
                                                color: isSel ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.surface, 0.8)
                                                border.width: 1
                                                border.color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.1)

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "Auto (Solar / TZ)"
                                                    font.family: "Outfit"
                                                    font.pixelSize: 10
                                                    font.weight: parent.isSel ? Font.Bold : Font.Normal
                                                    color: parent.isSel ? Theme.accent : Theme.foreground
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        root.ccNightLightScheduleType = "auto"
                                                        root.saveCcNightLight()
                                                    }
                                                }
                                            }

                                            // Manual Chip
                                            Rectangle {
                                                width: (parent.width - 6) / 2
                                                height: 28
                                                radius: 6
                                                readonly property bool isSel: root.ccNightLightScheduleType === "manual"
                                                color: isSel ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.surface, 0.8)
                                                border.width: 1
                                                border.color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.1)

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "Manual Hours"
                                                    font.family: "Outfit"
                                                    font.pixelSize: 10
                                                    font.weight: parent.isSel ? Font.Bold : Font.Normal
                                                    color: parent.isSel ? Theme.accent : Theme.foreground
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        root.ccNightLightScheduleType = "manual"
                                                        root.saveCcNightLight()
                                                    }
                                                }
                                            }
                                        }

                                        // Solar Readout if Auto
                                        Rectangle {
                                            width: parent.width
                                            height: 28
                                            radius: 6
                                            color: Theme.alpha(Theme.surface, 0.85)
                                            border.width: 1
                                            border.color: Theme.alpha(Theme.accent, 0.15)
                                            visible: root.ccNightLightScheduleType === "auto"

                                            Row {
                                                anchors.centerIn: parent
                                                spacing: 6
                                                Text {
                                                    text: "Sunset " + (root.ccNightLightSolar ? root.ccNightLightSolar.sunset : "05:11 PM") + " • Sunrise " + (root.ccNightLightSolar ? root.ccNightLightSolar.sunrise : "06:15 AM")
                                                    font.family: "Outfit"
                                                    font.pixelSize: 9
                                                    color: Theme.foreground
                                                }
                                            }
                                        }

                                        // Manual Hours Pickers if Manual
                                        Row {
                                            spacing: 6
                                            width: parent.width
                                            visible: root.ccNightLightScheduleType === "manual"

                                            Column {
                                                width: (parent.width - 6) / 2
                                                spacing: 2
                                                Text { text: "Turn On"; font.family: "Outfit"; font.pixelSize: 9; color: Theme.alpha(Theme.foreground, 0.6) }
                                                ModernDropdown {
                                                    width: parent.width
                                                    model: ["18:00", "19:00", "20:00", "21:00", "22:00"]
                                                    currentValue: root.ccNightLightStart
                                                    onSelected: function(v) {
                                                        root.ccNightLightStart = v
                                                        root.saveCcNightLight()
                                                    }
                                                }
                                            }

                                            Column {
                                                width: (parent.width - 6) / 2
                                                spacing: 2
                                                Text { text: "Turn Off"; font.family: "Outfit"; font.pixelSize: 9; color: Theme.alpha(Theme.foreground, 0.6) }
                                                ModernDropdown {
                                                    width: parent.width
                                                    model: ["05:00", "06:00", "06:30", "07:00", "08:00"]
                                                    currentValue: root.ccNightLightEnd
                                                    onSelected: function(v) {
                                                        root.ccNightLightEnd = v
                                                        root.saveCcNightLight()
                                                    }
                                                }
                                            }
                                        }

                                        // Temperature Readout & Slider
                                        Column {
                                            width: parent.width
                                            spacing: 4

                                            RowLayout {
                                                width: parent.width
                                                Text { text: "Warmth"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.foreground; Layout.fillWidth: true }
                                                Text { text: root.ccNightLightTemp + "K"; font.family: "JetBrains Mono"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.accent }
                                            }

                                            ModernSlider {
                                                width: parent.width
                                                from: 2500
                                                to: 6000
                                                stepSize: 100
                                                value: root.ccNightLightTemp
                                                onMoved: {
                                                    root.ccNightLightTemp = Math.round(value)
                                                    root.saveCcNightLight()
                                                }
                                            }
                                        }
                                    }

                                    // ── CAFFEINE / IDLE INHIBITOR INSPECTOR OPTIONS ──
                                    Column {
                                        width: parent.width
                                        spacing: 8
                                        visible: Boolean(inspectorCol.currItem && inspectorCol.currItem.id === "caffeine")

                                        Rectangle {
                                            width: parent.width; height: 1
                                            color: Theme.alpha(Theme.foreground, 0.08)
                                        }

                                        Text {
                                            text: "Awake Timer Duration"
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.Bold
                                            color: Theme.accent
                                        }

                                        Grid {
                                            columns: 3
                                            spacing: 5
                                            width: parent.width

                                            Repeater {
                                                model: [
                                                    { "label": "Indefinite", "m": 0 },
                                                    { "label": "15m", "m": 15 },
                                                    { "label": "30m", "m": 30 },
                                                    { "label": "1h", "m": 60 },
                                                    { "label": "2h", "m": 120 },
                                                    { "label": "4h", "m": 240 }
                                                ]

                                                Rectangle {
                                                    required property var modelData
                                                    width: (parent.width - 10) / 3
                                                    height: 26
                                                    radius: 5
                                                    readonly property bool isCurr: root.ccCaffeineDuration === modelData.m
                                                    color: isCurr ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.surface, 0.8)
                                                    border.width: 1
                                                    border.color: isCurr ? Theme.accent : Theme.alpha(Theme.foreground, 0.1)

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: parent.modelData.label
                                                        font.family: "Outfit"
                                                        font.pixelSize: 9
                                                        font.weight: parent.isCurr ? Font.Bold : Font.Normal
                                                        color: parent.isCurr ? Theme.accent : Theme.foreground
                                                    }

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            root.ccCaffeineDuration = parent.modelData.m
                                                            root.saveCcCaffeine()
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // Screen Off Policy
                                        Column {
                                            width: parent.width
                                            spacing: 2
                                            Text { text: "Display Sleep Timeout (hypridle)"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.alpha(Theme.foreground, 0.7) }
                                            ModernDropdown {
                                                width: parent.width
                                                model: ["1 minute", "2 minutes", "5 minutes", "10 minutes", "15 minutes", "30 minutes", "Never"]
                                                currentValue: {
                                                    var sec = root.ccScreenOffTimeout
                                                    if (!sec || sec <= 0) return "Never"
                                                    var m = Math.round(sec / 60)
                                                    return m + (m === 1 ? " minute" : " minutes")
                                                }
                                                onSelected: function(v) {
                                                    if (v === "Never") root.ccScreenOffTimeout = 0
                                                    else root.ccScreenOffTimeout = parseInt(v) * 60
                                                    root.saveCcIdleTimeouts()
                                                }
                                            }
                                        }
                                    }

                                    // Remove Tile Button
                                    Rectangle {
                                        width: parent.width
                                        height: 32
                                        radius: 6
                                        color: delMouse.containsMouse ? Theme.alpha(Theme.error, 0.25) : Theme.alpha(Theme.error, 0.12)
                                        border.width: 1
                                        border.color: delMouse.containsMouse ? Theme.error : Theme.alpha(Theme.error, 0.35)

                                        Row {
                                            anchors.centerIn: parent
                                            spacing: 6
                                            Image {
                                                width: 12; height: 12
                                                source: root.closeSvg
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                            Text {
                                                text: "Remove from Grid"
                                                font.family: "Outfit"
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                                color: Theme.error
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                        }

                                        MouseArea {
                                            id: delMouse
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.removeItemFromGrid(root.selectedItemIndex)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ═════════════════════════════════════════════════════════════════
            // RIGHT COLUMN: INTERACTIVE BLUEPRINT CANVAS (WYSIWYG STUDIO)
            // ═════════════════════════════════════════════════════════════════
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 14
                color: Theme.alpha(Theme.background, 0.60)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.08)
                clip: true

                // Technical Blueprint Dot Pattern (Pure QML Canvas)
                Canvas {
                    id: blueprintBg
                    anchors.fill: parent
                    opacity: 0.65
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.fillStyle = Theme.alpha(Theme.accent, 0.10)
                        var step = 20
                        for (var x = 10; x < width; x += step) {
                            for (var y = 10; y < height; y += step) {
                                ctx.beginPath()
                                ctx.arc(x, y, 1.0, 0, Math.PI * 2)
                                ctx.fill()
                            }
                        }
                    }
                }

                // Blueprint Top Bar
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 32
                    color: Theme.alpha(Theme.surface, 0.45)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.06)
                    z: 50

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12

                        Row {
                            spacing: 6
                            Text {
                                text: "// DYNAMIC_ISLAND_VIEWPORT"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.accent
                            }
                            Text {
                                text: "[ 444px WYSIWYG STUDIO ]"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.40)
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "Drag tiles to reorder • Hover for quick actions"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            color: Theme.alpha(Theme.foreground, 0.45)
                        }
                    }
                }

                // Scrollable Live Island Studio Surface
                Flickable {
                    anchors.top: parent.top
                    anchors.topMargin: 36
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    anchors.left: parent.left
                    anchors.right: parent.right
                    contentWidth: width
                    contentHeight: islandNotchMock.implicitHeight + 40
                    clip: true
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    // ── CENTERED DYNAMIC ISLAND NOTCH CONTAINER ──────────────
                    Rectangle {
                        id: islandNotchMock
                        width: 444
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 12
                        radius: 20
                        color: Theme.alpha(Theme.background, 0.94)
                        border.width: 1
                        border.color: Theme.alpha(Theme.accent, 0.35)
                        implicitHeight: notchContentCol.implicitHeight + 28

                        // Subtle Glass Rim Highlight
                        Rectangle {
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width - 24
                            height: 1
                            color: Theme.alpha(Theme.foreground, 0.30)
                        }

                        Column {
                            id: notchContentCol
                            width: parent.width - 24
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 14
                            spacing: 8

                            Repeater {
                                model: root.draftConfig ? root.draftConfig.sections : []

                                Item {
                                    id: sectionContainer
                                    required property var modelData
                                    required property int index
                                    width: parent.width
                                    visible: (root.draftConfig && root.draftConfig.sections && root.draftConfig.sections[index]) ? Boolean(root.draftConfig.sections[index].enabled) : true
                                    height: visible ? (secLoader.implicitHeight) : 0

                                    Loader {
                                        id: secLoader
                                        width: parent.width
                                        sourceComponent: {
                                            var sid = sectionContainer.modelData.id
                                            if (sid === "header") return headerComp
                                            if (sid === "profile") return profileComp
                                            if (sid === "theme_strip" || sid === "palette") return themeComp
                                            if (sid === "quick_controls") return gridComp
                                            if (sid === "notifications") return notifComp
                                            if (sid === "footer") return footerComp
                                            return null
                                        }
                                    }

                                    // Floating Hover Control Bar on Section
                                    Rectangle {
                                        id: secHoverBar
                                        anchors.right: parent.right
                                        anchors.rightMargin: 4
                                        anchors.top: parent.top
                                        anchors.topMargin: 4
                                        height: 22
                                        width: secHoverRow.implicitWidth + 8
                                        radius: 11
                                        color: Theme.alpha(Theme.surface, 0.92)
                                        border.width: 1
                                        border.color: Theme.alpha(Theme.accent, 0.40)
                                        visible: secMouseHover.containsMouse
                                        z: 99

                                        Row {
                                            id: secHoverRow
                                            anchors.centerIn: parent
                                            spacing: 4

                                            Rectangle {
                                                width: 16; height: 16; radius: 8
                                                color: secUpM.containsMouse ? Theme.alpha(Theme.foreground, 0.2) : "transparent"
                                                visible: sectionContainer.index > 0
                                                Image { anchors.centerIn: parent; width: 9; height: 9; source: root.arrowUpSvg }
                                                MouseArea {
                                                    id: secUpM
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.moveSection(sectionContainer.index, -1)
                                                }
                                            }

                                            Rectangle {
                                                width: 16; height: 16; radius: 8
                                                color: secDnM.containsMouse ? Theme.alpha(Theme.foreground, 0.2) : "transparent"
                                                visible: sectionContainer.index < (root.draftConfig.sections.length - 1)
                                                Image { anchors.centerIn: parent; width: 9; height: 9; source: root.arrowDownSvg }
                                                MouseArea {
                                                    id: secDnM
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.moveSection(sectionContainer.index, 1)
                                                }
                                            }

                                            Rectangle {
                                                width: 16; height: 16; radius: 8
                                                color: secCloseM.containsMouse ? Theme.alpha(Theme.error, 0.2) : "transparent"
                                                Image { anchors.centerIn: parent; width: 9; height: 9; source: root.closeSvg }
                                                MouseArea {
                                                    id: secCloseM
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.toggleSection(sectionContainer.index)
                                                }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: secMouseHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.NoButton
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // SECTION MOCK COMPONENTS (FULL OBSIDIAN HIGH-FIDELITY RENDERING)
    // ═════════════════════════════════════════════════════════════════════════

    // 1. Header Component
    Component {
        id: headerComp
        Rectangle {
            width: parent.width
            height: 28
            radius: 8
            color: Theme.alpha(Theme.surface, 0.40)
            border.width: 1
            border.color: Theme.alpha(Theme.foreground, 0.05)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10

                Text {
                    text: "12:45 • Thu, Nov 20"
                    font.family: "Outfit"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: Theme.foreground
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.preferredHeight: 18
                    Layout.preferredWidth: 68
                    radius: 9
                    color: Theme.alpha(Theme.accent, 0.15)
                    border.width: 0.8
                    border.color: Theme.alpha(Theme.accent, 0.35)

                    Text {
                        anchors.centerIn: parent
                        text: "RAM 5.2 GB"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 8
                        font.weight: Font.Bold
                        color: Theme.accent
                    }
                }

                Image {
                    Layout.preferredWidth: 12
                    Layout.preferredHeight: 12
                    source: root.gearSvg
                }
            }
        }
    }

    // 2. Profile Card Component
    Component {
        id: profileComp
        Rectangle {
            width: parent.width
            height: 80
            radius: 14
            color: Theme.alpha(Theme.surface, 0.55)
            border.width: 1
            border.color: Theme.alpha(Theme.foreground, 0.08)
            clip: true

            // Wallpaper background backdrop with dark scrim
            Image {
                anchors.fill: parent
                source: "file://" + (Quickshell.env("HOME") || "/home/" + (Quickshell.env("USER") || "shell-ninja")) + "/.hyprconf/hypr/.cache/current_wallpaper.png"
                fillMode: Image.PreserveAspectCrop
                opacity: 0.18
                asynchronous: true
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.alpha(Theme.background, 0.65)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 12

                // Avatar with real face picture or fallback SN
                Rectangle {
                    Layout.preferredWidth: 48
                    Layout.preferredHeight: 48
                    radius: 24
                    color: Theme.alpha(Theme.accent, 0.25)
                    border.width: 1.5
                    border.color: Theme.accent
                    clip: true

                    Image {
                        id: avatarImg
                        anchors.fill: parent
                        source: "file://" + (Quickshell.env("HOME") || "/home/" + (Quickshell.env("USER") || "shell-ninja")) + "/.hyprconf/hypr/.cache/.face"
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        visible: avatarImg.status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: avatarImg.status !== Image.Ready
                        text: "SN"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.accent
                    }
                }

                // User details
                Column {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: (Quickshell.env("USER") || "shell-ninja")
                        font.family: "Outfit"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    Text {
                        text: (Quickshell.env("USER") || "shell-ninja") + "@archlinux"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        color: Theme.alpha(Theme.foreground, 0.65)
                    }

                    Text {
                        text: "Uptime - Active Session"
                        font.family: "Outfit"
                        font.pixelSize: 9
                        color: Theme.alpha(Theme.foreground, 0.45)
                    }
                }

                // Actions: Mode pill, Settings, Power
                Row {
                    spacing: 6
                    Layout.alignment: Qt.AlignVCenter

                    Rectangle {
                        height: 24
                        width: 76
                        radius: 12
                        color: Theme.alpha(Theme.accent, 0.18)
                        border.width: 0.8
                        border.color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter

                        Row {
                            anchors.centerIn: parent
                            spacing: 4
                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 11; height: 11
                                source: root.desktopSvg
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Normal"
                                font.family: "Outfit"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.accent
                            }
                        }
                    }

                    Rectangle {
                        width: 26; height: 26; radius: 13
                        color: Theme.alpha(Theme.surface, 0.70)
                        border.width: 0.8
                        border.color: Theme.alpha(Theme.foreground, 0.12)
                        anchors.verticalCenter: parent.verticalCenter
                        Image { anchors.centerIn: parent; width: 12; height: 12; source: root.gearSvg }
                    }

                    Rectangle {
                        width: 26; height: 26; radius: 13
                        color: Theme.alpha(Theme.surface, 0.70)
                        border.width: 0.8
                        border.color: Theme.alpha(Theme.foreground, 0.12)
                        anchors.verticalCenter: parent.verticalCenter
                        Image { anchors.centerIn: parent; width: 12; height: 12; source: root.powerSvg }
                    }
                }
            }
        }
    }

    // 3. Theme Strip Component
    Component {
        id: themeComp
        Rectangle {
            width: parent.width
            height: 28
            radius: 8
            color: Theme.alpha(Theme.surface, 0.35)
            border.width: 1
            border.color: Theme.alpha(Theme.foreground, 0.05)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 6

                Row {
                    spacing: 4
                    Repeater {
                        model: [Theme.primary, Theme.secondary, Theme.accent]
                        Rectangle {
                            required property var modelData
                            width: 10; height: 10; radius: 5
                            color: modelData
                            border.width: 0.5
                            border.color: Theme.alpha(Theme.foreground, 0.2)
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Row {
                    spacing: 4
                    Repeater {
                        model: ["Vib", "Orig", "Pastel", "Warm", "Cool", "Muted", "Expr"]
                        Rectangle {
                            required property var modelData
                            required property int index
                            height: 18
                            width: 32
                            radius: 4
                            color: (index === 0) ? Theme.accent : Theme.alpha(Theme.surface, 0.60)
                            Text {
                                anchors.centerIn: parent
                                text: parent.modelData
                                font.family: "Outfit"
                                font.pixelSize: 8
                                font.weight: (index === 0) ? Font.Bold : Font.Normal
                                color: (index === 0) ? Theme.on_primary : Theme.alpha(Theme.foreground, 0.70)
                            }
                        }
                    }
                }
            }
        }
    }

    // 4. Quick Controls Grid Component (Fully Interactive 4-Column Matrix)
    Component {
        id: gridComp
        Item {
            id: gridWrapper
            width: parent.width
            readonly property real colW: (width - 3 * 8) / 4.0
            readonly property real rowH: 48.0
            readonly property real gap: 8.0

            implicitHeight: root.activeGridRowCount * (rowH + gap)

            // Blueprint Guide Grid Slots (Dotted Outlines)
            Grid {
                anchors.fill: parent
                columns: 4
                spacing: gridWrapper.gap

                Repeater {
                    model: 4 * root.activeGridRowCount

                    Rectangle {
                        width: gridWrapper.colW
                        height: gridWrapper.rowH
                        radius: 12
                        color: Theme.alpha(Theme.surface, 0.20)
                        border.width: 1
                        border.color: Theme.alpha(Theme.accent, 0.08)
                    }
                }
            }

            // Snap Ghost Indicator during Active Drag
            Rectangle {
                id: dropGhost
                visible: root.isDraggingActive
                x: root.previewTargetCol * (gridWrapper.colW + gridWrapper.gap)
                y: root.previewTargetRow * (gridWrapper.rowH + gridWrapper.gap)
                width: {
                    if (root.draggingIndex < 0 || !root.draftConfig || root.draggingIndex >= root.draftConfig.grid.items.length) return gridWrapper.colW
                    var it = root.draftConfig.grid.items[root.draggingIndex]
                    var span = it.colSpan || 1
                    return span * gridWrapper.colW + (span - 1) * gridWrapper.gap
                }
                height: {
                    if (root.draggingIndex < 0 || !root.draftConfig || root.draggingIndex >= root.draftConfig.grid.items.length) return gridWrapper.rowH
                    var it = root.draftConfig.grid.items[root.draggingIndex]
                    var span = it.rowSpan || 1
                    return span * gridWrapper.rowH + (span - 1) * gridWrapper.gap
                }
                radius: 12
                color: Theme.alpha(Theme.accent, 0.20)
                border.width: 1.5
                border.color: Theme.accent
                z: 40
            }

            // Interactive Tiles
            Repeater {
                model: root.draftConfig ? root.draftConfig.grid.items : []

                Item {
                    id: tileItem
                    required property var modelData
                    required property int index

                    readonly property int col: modelData.x !== undefined ? modelData.x : 0
                    readonly property int row: modelData.y !== undefined ? modelData.y : 0
                    readonly property int cSpan: modelData.colSpan !== undefined ? modelData.colSpan : 1
                    readonly property int rSpan: modelData.rowSpan !== undefined ? modelData.rowSpan : 1
                    readonly property bool isSelected: (root.selectedItemIndex === index)
                    readonly property bool isDraggingThis: (root.draggingIndex === index && root.isDraggingActive)
                    readonly property bool isSlider: (modelData.type === "slider")
                    readonly property bool isHoriz: isSlider && (modelData.orientation === "horizontal" || cSpan > rSpan)

                    x: isDraggingThis ? dragGhostObj.x : (col * (gridWrapper.colW + gridWrapper.gap))
                    y: isDraggingThis ? dragGhostObj.y : (row * (gridWrapper.rowH + gridWrapper.gap))
                    width: cSpan * gridWrapper.colW + (cSpan - 1) * gridWrapper.gap
                    height: rSpan * gridWrapper.rowH + (rSpan - 1) * gridWrapper.gap
                    z: isDraggingThis ? 100 : (isSelected ? 30 : 10)

                    Behavior on x {
                        enabled: !tileItem.isDraggingThis
                        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                    }
                    Behavior on y {
                        enabled: !tileItem.isDraggingThis
                        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                    }

                    // Tile Obsidian Glass Body
                    Rectangle {
                        id: tileBody
                        anchors.fill: parent
                        radius: 12
                        color: tileItem.isSelected
                            ? Theme.alpha(Theme.surface, 0.95)
                            : (tileMouse.containsMouse ? Theme.alpha(Theme.surface, 0.85) : Theme.alpha(Theme.surface, 0.60))
                        border.width: tileItem.isSelected ? 1.5 : (tileMouse.containsMouse ? 1 : 0.8)
                        border.color: tileItem.isSelected
                            ? Theme.accent
                            : (tileMouse.containsMouse ? Theme.alpha(Theme.accent, 0.50) : Theme.alpha(Theme.foreground, 0.10))
                        clip: true

                        // Slider Fill Rendering (Vertical or Horizontal)
                        Rectangle {
                            id: sliderFill
                            visible: tileItem.isSlider
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.right: tileItem.isHoriz ? undefined : parent.right
                            anchors.top: tileItem.isHoriz ? parent.top : undefined
                            width: tileItem.isHoriz ? (parent.width * 0.65) : parent.width
                            height: tileItem.isHoriz ? parent.height : (parent.height * 0.65)
                            radius: 12
                            color: Theme.alpha(Theme.accent, 0.35)
                        }

                        // Content Layout: Slider vs Standard Toggle Tile
                        Item {
                            anchors.fill: parent

                            // Case A: Vertical Slider Mode
                            Item {
                                anchors.fill: parent
                                visible: tileItem.isSlider && !tileItem.isHoriz

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 8

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "65%"
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Theme.accent
                                    }

                                    Item { width: 1; height: parent.height - 38 }

                                    Image {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 16; height: 16
                                        source: root.getItemIconSvg(tileItem.modelData.id)
                                    }
                                }
                            }

                            // Case B: Horizontal Slider Mode
                            Item {
                                anchors.fill: parent
                                visible: tileItem.isSlider && tileItem.isHoriz

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Image {
                                        Layout.preferredWidth: 15; Layout.preferredHeight: 15
                                        source: root.getItemIconSvg(tileItem.modelData.id)
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: tileItem.modelData.name
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        color: Theme.foreground
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: "65%"
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: Theme.accent
                                    }
                                }
                            }

                            // Case C: Standard Toggle Tile (1x1 or 2x1)
                            Item {
                                anchors.fill: parent
                                visible: !tileItem.isSlider

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Image {
                                        Layout.preferredWidth: 15; Layout.preferredHeight: 15
                                        source: root.getItemIconSvg(tileItem.modelData.id)
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: tileItem.modelData.name
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        color: Theme.foreground
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }

                        // Floating Action Toolbar on Hover
                        Rectangle {
                            id: tileHoverToolbar
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 4
                            height: 20
                            width: toolbarRow.implicitWidth + 6
                            radius: 10
                            color: Theme.alpha(Theme.surface, 0.96)
                            border.width: 1
                            border.color: Theme.alpha(Theme.accent, 0.40)
                            visible: tileMouse.containsMouse && !root.isDraggingActive
                            z: 50

                            Row {
                                id: toolbarRow
                                anchors.centerIn: parent
                                spacing: 3

                                // Orientation Toggle (for sliders)
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    color: orientM.containsMouse ? Theme.alpha(Theme.accent, 0.3) : "transparent"
                                    visible: tileItem.isSlider
                                    Image {
                                        anchors.centerIn: parent
                                        width: 10; height: 10
                                        source: tileItem.isHoriz ? root.sliderVertSvg : root.sliderHorizSvg
                                    }
                                    MouseArea {
                                        id: orientM
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var targetOrient = tileItem.isHoriz ? "vertical" : "horizontal"
                                            root.setItemOrientation(tileItem.index, targetOrient)
                                        }
                                    }
                                }

                                // Dimension Resize Toggle
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    color: resizeM.containsMouse ? Theme.alpha(Theme.foreground, 0.2) : "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: tileItem.cSpan === 1 ? "2x" : "1x"
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: 8
                                        font.weight: Font.Bold
                                        color: Theme.foreground
                                    }
                                    MouseArea {
                                        id: resizeM
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            var nextCols = (tileItem.cSpan === 1) ? 2 : 1
                                            root.setItemDimensions(tileItem.index, nextCols, tileItem.rSpan)
                                        }
                                    }
                                }

                                // Delete / Remove Button
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    color: delM.containsMouse ? Theme.alpha(Theme.error, 0.3) : "transparent"
                                    Image {
                                        anchors.centerIn: parent
                                        width: 9; height: 9
                                        source: root.closeSvg
                                    }
                                    MouseArea {
                                        id: delM
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.removeItemFromGrid(tileItem.index)
                                    }
                                }
                            }
                        }

                        // Tile MouseArea (Drag and Select)
                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.PointingHandCursor

                            onClicked: {
                                root.selectedItemIndex = tileItem.index
                                root.leftDeckTab = 1
                            }

                            onPressed: function(mouse) {
                                root.selectedItemIndex = tileItem.index
                                root.draggingIndex = tileItem.index
                                var pt = tileMouse.mapToItem(gridWrapper, mouse.x, mouse.y)
                                root.dragStartX = pt.x - tileItem.x
                                root.dragStartY = pt.y - tileItem.y
                                dragGhostObj.x = tileItem.x
                                dragGhostObj.y = tileItem.y
                                root.isDraggingActive = true
                            }

                            onPositionChanged: function(mouse) {
                                if (pressed && root.isDraggingActive) {
                                    var pt = tileMouse.mapToItem(gridWrapper, mouse.x, mouse.y)
                                    dragGhostObj.x = Math.max(0, Math.min(gridWrapper.width - tileItem.width, pt.x - root.dragStartX))
                                    dragGhostObj.y = Math.max(0, Math.min(gridWrapper.height - tileItem.height, pt.y - root.dragStartY))

                                    var snapCol = Math.round(dragGhostObj.x / (gridWrapper.colW + gridWrapper.gap))
                                    var snapRow = Math.round(dragGhostObj.y / (gridWrapper.rowH + gridWrapper.gap))
                                    snapCol = Math.max(0, Math.min(4 - tileItem.cSpan, snapCol))
                                    snapRow = Math.max(0, Math.min(5, snapRow))
                                    root.previewTargetCol = snapCol
                                    root.previewTargetRow = snapRow
                                }
                            }

                            onReleased: function() {
                                if (root.isDraggingActive && root.draggingIndex >= 0) {
                                    root.updateItemPosition(root.draggingIndex, root.previewTargetCol, root.previewTargetRow)
                                }
                                root.isDraggingActive = false
                                root.draggingIndex = -1
                            }
                        }
                    }

                    // Temporary tracking object during active mouse drag
                    QtObject {
                        id: dragGhostObj
                        property real x: 0
                        property real y: 0
                    }
                }
            }
        }
    }

    // 5. Notifications & Media Component
    Component {
        id: notifComp
        Rectangle {
            width: parent.width
            height: 64
            radius: 12
            color: Theme.alpha(Theme.surface, 0.45)
            border.width: 1
            border.color: Theme.alpha(Theme.foreground, 0.06)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "Notifications & Media"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: Theme.foreground
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.preferredHeight: 16
                        Layout.preferredWidth: 64
                        radius: 8
                        color: Theme.alpha(Theme.secondary, 0.20)
                        border.width: 0.8
                        border.color: Theme.secondary

                        Text {
                            anchors.centerIn: parent
                            text: "22°C Clear"
                            font.family: "Outfit"
                            font.pixelSize: 8
                            font.weight: Font.DemiBold
                            color: Theme.secondary
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 8
                    color: Theme.alpha(Theme.background, 0.65)
                    border.width: 0.8
                    border.color: Theme.alpha(Theme.foreground, 0.05)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 8

                        Rectangle {
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            radius: 4
                            color: Theme.alpha(Theme.accent, 0.2)
                            Image { anchors.centerIn: parent; width: 12; height: 12; source: root.boltSvg }
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                text: "Desktop Ready"
                                font.family: "Outfit"
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                color: Theme.foreground
                            }
                            Text {
                                text: "Hyprconf Pure Quickshell active"
                                font.family: "Outfit"
                                font.pixelSize: 8
                                color: Theme.alpha(Theme.foreground, 0.5)
                            }
                        }
                    }
                }
            }
        }
    }

    // 6. Footer Component
    Component {
        id: footerComp
        Rectangle {
            width: parent.width
            height: 32
            radius: 8
            color: Theme.alpha(Theme.surface, 0.40)
            border.width: 1
            border.color: Theme.alpha(Theme.foreground, 0.05)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12

                Text {
                    text: "Weather"
                    font.family: "Outfit"
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    color: Theme.alpha(Theme.foreground, 0.6)
                }

                Item { Layout.fillWidth: true }

                Row {
                    spacing: 4
                    Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.alpha(Theme.foreground, 0.3) }
                    Rectangle { width: 14; height: 5; radius: 2.5; color: Theme.accent }
                    Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.alpha(Theme.foreground, 0.3) }
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: "System"
                    font.family: "Outfit"
                    font.pixelSize: 10
                    font.weight: Font.Medium
                    color: Theme.alpha(Theme.foreground, 0.6)
                }
            }
        }
    }
}
