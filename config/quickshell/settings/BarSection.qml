import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "."

Item {
    id: root
    anchors.fill: parent

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    // ── Local Configuration State ───────────────────────────────────────────
    property bool isInitialized: false
    property bool isSaving: false
    property int activeTab: 0                     // 0: Layout & Zones | 1: Style & Frame | 2: Widget Studio

    property string topPanelMode: "island"        // "island" | "bar"
    property int barHeight: 36
    property int marginTop: 6
    property int marginSides: 10
    property int barPadding: 8
    property int widgetSpacing: 6
    property int capsuleRadius: 12
    property int capsulePadding: 6
    property string capsuleStyle: "islands"       // "islands" | "glass"
    property string trailStyle: "matrix"          // "matrix" | "thunder" | "none"
    property bool enableScreenFrame: false
    property int frameThickness: 8
    property int frameCornerRadius: 14
    property real barOpacity: 0.90
    property bool hidePkgWhenEmpty: false

    property var startWidgets: ["workspaces", "tray", "weather"]
    property var centerWidgets: ["power_profile", "media", "clock", "notification"]
    property var endWidgets: ["pkg_update", "quick_toggles", "system_info", "volume", "power"]
    property var widgetSettings: ({})
    property string selectedCustomizerWidget: "visualizer"
    property string customizerCategoryFilter: "All"

    // Add module modal state
    property bool showAddDialog: false
    property string addTargetZone: "start"
    property string addSearchQuery: ""
    property string addSelectedCategory: "All"
    readonly property var categoryList: ["All", "Workspace", "Audio & Media", "Performance", "Utilities", "Quick Toggles"]

    onShowAddDialogChanged: {
        if (root.showAddDialog) {
            root.addSearchQuery = ""
            root.addSelectedCategory = "All"
        }
    }

    // 22 native bar widgets catalog
    readonly property var allAvailableWidgets: [
        { id: "workspaces", name: "Dynamic Workspaces", desc: "Interactive workspace switcher with active indicator", icon: "layout", category: "Workspace" },
        { id: "active_window", name: "Active Window Title", desc: "Focused application icon and window title", icon: "window", category: "Workspace", isNew: true },
        { id: "launcher", name: "App Launcher", desc: "Application grid launcher drawer trigger", icon: "grid", category: "Workspace" },
        { id: "media", name: "Media Player", desc: "Live MPRIS track metadata and playback controls", icon: "music", category: "Audio & Media" },
        { id: "visualizer", name: "Audio Visualizer", desc: "Dynamic multi-bar mini audio equalizer spectrum", icon: "equalizer", category: "Audio & Media", isNew: true },
        { id: "volume", name: "Volume Controller", desc: "Audio sink volume percentage, scroll & quick mixer", icon: "volume", category: "Audio & Media" },
        { id: "system_info", name: "System Monitor", desc: "Real-time RAM, CPU load percentage and disk gauges", icon: "gauge", category: "Performance" },
        { id: "network", name: "Network Speed", desc: "Real-time upload and download throughput (KB/s)", icon: "network", category: "Performance", isNew: true },
        { id: "battery", name: "Battery & Power", desc: "Live battery percentage on laptops or AC power badge", icon: "battery", category: "Performance", isNew: true },
        { id: "bluetooth", name: "Bluetooth Hub", desc: "Paired devices status, battery & native connection manager", icon: "wifi", category: "Utilities", isNew: true },
        { id: "power_profile", name: "Power Profile", desc: "Cycle between Performance, Balanced and Saver modes", icon: "bolt", category: "Performance" },
        { id: "tray", name: "System Tray", desc: "Interactive system tray drawer for background apps", icon: "wifi", category: "Utilities" },
        { id: "weather", name: "Live Weather", desc: "Current temperature, weather condition & forecast", icon: "sun", category: "Utilities" },
        { id: "clock", name: "Clock & Calendar", desc: "Formatted local time and interactive calendar dropdown", icon: "clock", category: "Utilities" },
        { id: "notification", name: "Notifications", desc: "Unread count indicator and notification toast history", icon: "bell", category: "Utilities" },
        { id: "dnd", name: "Do Not Disturb", desc: "Quick toggle to silence notifications and toasts", icon: "dnd", category: "Utilities", isNew: true },
        { id: "pkg_update", name: "Package Updates", desc: "Pending system packages counter and updater launcher", icon: "package", category: "Utilities" },
        { id: "media_downloader", name: "Media Grabber", desc: "Universal video & audio downloader with live progress", icon: "download", category: "Utilities", isNew: true },
        { id: "recorder", name: "Screen Recorder", desc: "Wayland screen & region video capture with live REC indicator", icon: "camera", category: "Utilities", isNew: true },
        { id: "quick_toggles", name: "Quick Toggles", desc: "All-in-one capsule for Mode, Caffeine, Night Light & Clipboard", icon: "coffee", category: "Quick Toggles" },
        { id: "caffeine", name: "Idle Inhibitor", desc: "Standalone display sleep inhibitor toggle", icon: "coffee", category: "Quick Toggles" },
        { id: "nightlight", name: "Night Light", desc: "Standalone blue light filter night mode toggle", icon: "moon", category: "Quick Toggles" },
        { id: "clipboard", name: "Clipboard History", desc: "Standalone clipboard history opener and manager", icon: "clipboard", category: "Quick Toggles" },
        { id: "power", name: "Session Power", desc: "Instant lock, logout, reboot and shutdown launcher", icon: "power", category: "Quick Toggles" }
    ]

    // ── SVG Helpers ─────────────────────────────────────────────────────────
    function svgUrl(svgString) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgString)
    }

    readonly property string upSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>')
    readonly property string downSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"/></svg>')
    readonly property string leftSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="15 18 9 12 15 6"/></svg>')
    readonly property string rightSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 18 15 12 9 6"/></svg>')
    readonly property string trashSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.error + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/><line x1="10" y1="11" x2="10" y2="17"/><line x1="14" y1="11" x2="14" y2="17"/></svg>')
    readonly property string plusSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>')
    readonly property string zapSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/></svg>')
    readonly property string searchSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.alpha(Theme.foreground, 0.6) + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>')
    readonly property string refreshSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/><path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16"/><path d="M16 16h5v5"/></svg>')
    readonly property string slidersSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="4" y1="21" x2="4" y2="14"/><line x1="4" y1="10" x2="4" y2="3"/><line x1="12" y1="21" x2="12" y2="12"/><line x1="12" y1="8" x2="12" y2="3"/><line x1="20" y1="21" x2="20" y2="16"/><line x1="20" y1="12" x2="20" y2="3"/><line x1="1" y1="14" x2="7" y2="14"/><line x1="9" y1="8" x2="15" y2="8"/><line x1="17" y1="16" x2="23" y2="16"/></svg>')

    function getWidgetMeta(id) {
        for (var i = 0; i < allAvailableWidgets.length; i++) {
            if (allAvailableWidgets[i].id === id) return allAvailableWidgets[i]
        }
        var formatted = id.replace(/_/g, " ").replace(/\b\w/g, function(l) { return l.toUpperCase() })
        return { id: id, name: formatted, desc: "Custom modular widget", icon: "app", category: "Other" }
    }

    function getWidgetZone(widgetId) {
        if (root.startWidgets && root.startWidgets.indexOf(widgetId) !== -1) return "Start (Left)"
        if (root.centerWidgets && root.centerWidgets.indexOf(widgetId) !== -1) return "Center"
        if (root.endWidgets && root.endWidgets.indexOf(widgetId) !== -1) return "End (Right)"
        return ""
    }

    function getWidgetZoneStatus(widgetId) {
        if (root.startWidgets.indexOf(widgetId) !== -1) return "Start Zone"
        if (root.centerWidgets.indexOf(widgetId) !== -1) return "Center Zone"
        if (root.endWidgets.indexOf(widgetId) !== -1) return "End Zone"
        return "Not Placed"
    }

    function isWidgetInZone(widgetId, zoneName) {
        if (zoneName === "start") return root.startWidgets && root.startWidgets.indexOf(widgetId) !== -1
        if (zoneName === "center") return root.centerWidgets && root.centerWidgets.indexOf(widgetId) !== -1
        if (zoneName === "end") return root.endWidgets && root.endWidgets.indexOf(widgetId) !== -1
        return false
    }

    readonly property var filteredWidgets: {
        var q = (root.addSearchQuery || "").trim().toLowerCase()
        var cat = root.addSelectedCategory
        var list = []
        for (var i = 0; i < allAvailableWidgets.length; i++) {
            var w = allAvailableWidgets[i]
            if (cat !== "All" && w.category !== cat) continue
            if (q.length > 0) {
                var match = w.name.toLowerCase().indexOf(q) !== -1 ||
                            (w.desc || "").toLowerCase().indexOf(q) !== -1 ||
                            w.id.toLowerCase().indexOf(q) !== -1 ||
                            (w.category || "").toLowerCase().indexOf(q) !== -1
                if (!match) continue
            }
            list.push(w)
        }
        return list
    }

    readonly property var filteredInspectorWidgets: {
        var list = root.allAvailableWidgets
        if (root.customizerCategoryFilter === "In Bar") {
            return list.filter(function(w) {
                return root.startWidgets.indexOf(w.id) !== -1 ||
                       root.centerWidgets.indexOf(w.id) !== -1 ||
                       root.endWidgets.indexOf(w.id) !== -1
            })
        } else if (root.customizerCategoryFilter !== "All") {
            return list.filter(function(w) { return w.category === root.customizerCategoryFilter })
        }
        return list
    }

    function getWidgetSvg(id) {
        var meta = getWidgetMeta(id)
        var icon = meta.icon || "app"
        var inner = ""
        switch (icon) {
            case "grid": inner = '<rect x="3" y="3" width="7" height="7" rx="1.6"/><rect x="14" y="3" width="7" height="7" rx="1.6"/><rect x="3" y="14" width="7" height="7" rx="1.6"/><rect x="14.5" y="14.5" width="6" height="6" rx="1.2" transform="rotate(45 17.5 17.5)"/>'; break
            case "layout": inner = '<rect x="3" y="3" width="18" height="18" rx="2"/><line x1="3" y1="9" x2="21" y2="9"/><line x1="9" y1="21" x2="9" y2="9"/>'; break
            case "window": inner = '<rect x="3" y="4" width="18" height="16" rx="2"/><line x1="3" y1="9" x2="21" y2="9"/><circle cx="6.5" cy="6.5" r="0.8"/><circle cx="9.5" cy="6.5" r="0.8"/>'; break
            case "music": inner = '<path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/>'; break
            case "equalizer": inner = '<path d="M4 10v4M8 7v10M12 4v16M16 8v8M20 11v2"/>'; break
            case "volume": inner = '<path d="M11 5L6 9H3v6h3l5 4V5z"/><path d="M15.5 8.5a5 5 0 0 1 0 7"/><path d="M18.5 5.5a9 9 0 0 1 0 13"/>'; break
            case "gauge": inner = '<path d="M3.5 17.5a9 9 0 1 1 17 0"/><path d="M12 15l4-5"/><circle cx="12" cy="15" r="1"/>'; break
            case "network": inner = '<polyline points="7 10 12 5 17 10"/><line x1="12" y1="5" x2="12" y2="15"/><polyline points="17 14 12 19 7 14"/><line x1="12" y1="19" x2="12" y2="9"/>'; break
            case "battery": inner = '<rect x="2" y="7" width="16" height="10" rx="2"/><line x1="20" y1="11" x2="20" y2="13"/>'; break
            case "bolt": inner = '<path d="M13 2L4 14h7l-1 8 9-12h-7l1-8z"/>'; break
            case "wifi": inner = '<path d="M2 9a15 15 0 0 1 20 0"/><path d="M5.5 12.5a10 10 0 0 1 13 0"/><path d="M9 16a5 5 0 0 1 6 0"/><circle cx="12" cy="19.5" r="0.8"/>'; break
            case "sun": inner = '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M2 12h2M20 12h2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>'; break
            case "clock": inner = '<circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/>'; break
            case "bell": inner = '<path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.7 21a2 2 0 0 1-3.4 0"/>'; break
            case "dnd": inner = '<path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9"/><line x1="2" y1="2" x2="22" y2="22"/>'; break
            case "package": inner = '<path d="M12 2L2 7l10 5 10-5-10-5zM2 17l10 5 10-5M2 12l10 5 10-5"/>'; break
            case "download": inner = '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/>'; break
            case "coffee": inner = '<path d="M5 9h12v5a5 5 0 0 1-5 5h-2a5 5 0 0 1-5-5V9z"/><path d="M17 11h1.5a2.5 2.5 0 0 1 0 5H17"/><path d="M8 3v3M12 3v3"/>'; break
            case "moon": inner = '<path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z"/>'; break
            case "clipboard": inner = '<rect x="5" y="4" width="14" height="17" rx="2"/><rect x="9" y="2.5" width="6" height="3.5" rx="1"/><path d="M9 12h6M9 16h4"/>'; break
            case "power": inner = '<path d="M12 3v9"/><path d="M6.4 6.6a8 8 0 1 0 11.2 0"/>'; break
            default: inner = '<rect x="4" y="4" width="16" height="16" rx="4"/><path d="M9 12h6"/>'; break
        }
        var doc = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' + inner + '</svg>'
        return svgUrl(doc)
    }

    function parseConfig(rawText) {
        if (!rawText || rawText.trim().length === 0) return
        try {
            var cfg = JSON.parse(rawText.trim())
            if (cfg.top_panel) root.topPanelMode = cfg.top_panel
            if (cfg.height !== undefined && !isNaN(parseInt(cfg.height, 10))) root.barHeight = parseInt(cfg.height, 10)
            if (cfg.margin_top !== undefined && !isNaN(parseInt(cfg.margin_top, 10))) root.marginTop = parseInt(cfg.margin_top, 10)
            if (cfg.margin_left !== undefined && !isNaN(parseInt(cfg.margin_left, 10))) root.marginSides = parseInt(cfg.margin_left, 10)
            if (cfg.padding !== undefined && !isNaN(parseInt(cfg.padding, 10))) root.barPadding = parseInt(cfg.padding, 10)
            if (cfg.widget_spacing !== undefined && !isNaN(parseInt(cfg.widget_spacing, 10))) root.widgetSpacing = parseInt(cfg.widget_spacing, 10)
            if (cfg.capsule_radius !== undefined && !isNaN(parseInt(cfg.capsule_radius, 10))) root.capsuleRadius = parseInt(cfg.capsule_radius, 10)
            if (cfg.capsule_padding !== undefined && !isNaN(parseInt(cfg.capsule_padding, 10))) root.capsulePadding = parseInt(cfg.capsule_padding, 10)
            if (cfg.capsule_style !== undefined) root.capsuleStyle = cfg.capsule_style
            if (cfg.trail_style !== undefined) root.trailStyle = cfg.trail_style
            if (cfg.screen_frame !== undefined) root.enableScreenFrame = !!cfg.screen_frame
            else root.enableScreenFrame = (root.capsuleStyle === "glass")
            if (cfg.frame_thickness !== undefined && !isNaN(parseInt(cfg.frame_thickness, 10))) root.frameThickness = parseInt(cfg.frame_thickness, 10)
            if (cfg.frame_corner_radius !== undefined && !isNaN(parseInt(cfg.frame_corner_radius, 10))) root.frameCornerRadius = parseInt(cfg.frame_corner_radius, 10)
            if (cfg.opacity !== undefined && !isNaN(parseFloat(cfg.opacity))) root.barOpacity = parseFloat(cfg.opacity)
            if (cfg.hide_pkg_empty !== undefined) root.hidePkgWhenEmpty = !!cfg.hide_pkg_empty

            if (cfg.start && Array.isArray(cfg.start)) root.startWidgets = cfg.start
            if (cfg.center && Array.isArray(cfg.center)) root.centerWidgets = cfg.center
            if (cfg.end && Array.isArray(cfg.end)) root.endWidgets = cfg.end
            if (cfg.widget_settings && typeof cfg.widget_settings === "object") {
                root.widgetSettings = cfg.widget_settings
            }

            root.isInitialized = true
        } catch(e) {
            console.log("[BarSection] Error parsing bar.json:", e)
            root.isInitialized = true
        }
    }

    // ── READ BAR CONFIG ─────────────────────────────────────────────────────
    Process {
        id: configReader
        command: ["sh", "-c", "cat " + root.homeDir + "/.local/share/hyprconf/bar.json 2>/dev/null || cat " + root.homeDir + "/.hyprconf/quickshell/bar/config.json 2>/dev/null || echo '{}'"]
        running: true
        stdout: StdioCollector {
            onTextChanged: root.parseConfig(text)
            onStreamFinished: root.parseConfig(text)
        }
    }

    // ── SAVE BAR CONFIG ─────────────────────────────────────────────────────
    Process {
        id: barWriter
        onExited: {
            root.isSaving = false
            barReloader.running = true
        }
    }

    Process {
        id: barReloader
        command: ["sh", "-c", "qs ipc -c bar call bar reloadConfig 2>/dev/null || " + root.homeDir + "/.hyprconf/hypr/scripts/sh/qs-bar.sh --restart"]
    }

    Timer {
        id: autoSaveTimer
        interval: 150
        repeat: false
        onTriggered: root.executeSave()
    }

    function triggerAutoSave() {
        if (!root.isInitialized) return
        root.isSaving = true
        autoSaveTimer.restart()
    }

    function getWidgetOption(widgetId, key, fallback) {
        if (!root.widgetSettings || !root.widgetSettings[widgetId]) return fallback
        var val = root.widgetSettings[widgetId][key]
        return (val !== undefined) ? val : fallback
    }

    function setWidgetOption(widgetId, key, value) {
        var s = Object.assign({}, root.widgetSettings)
        if (!s[widgetId]) s[widgetId] = {}
        else s[widgetId] = Object.assign({}, s[widgetId])
        s[widgetId][key] = value
        root.widgetSettings = s
        root.triggerAutoSave()
    }

    function buildPayload(modeOverride) {
        return {
            "top_panel": modeOverride || root.topPanelMode,
            "height": root.barHeight,
            "margin_top": root.marginTop,
            "margin_left": root.marginSides,
            "margin_right": root.marginSides,
            "padding": root.barPadding,
            "widget_spacing": root.widgetSpacing,
            "capsule_radius": root.capsuleRadius,
            "capsule_padding": root.capsulePadding,
            "capsule_style": root.capsuleStyle,
            "trail_style": root.trailStyle,
            "screen_frame": root.enableScreenFrame,
            "frame_thickness": root.frameThickness,
            "frame_corner_radius": root.frameCornerRadius,
            "opacity": root.barOpacity,
            "hide_pkg_empty": root.hidePkgWhenEmpty,
            "start": root.startWidgets,
            "center": root.centerWidgets,
            "end": root.endWidgets,
            "widget_settings": root.widgetSettings
        }
    }

    function executeSave() {
        var jsonStr = JSON.stringify(root.buildPayload(null), null, 2)
        var pyScript = "import os, sys\ndata_str = sys.argv[1]\nfor p in [os.path.expanduser('~/.local/share/hyprconf/bar.json'), os.path.expanduser('~/.hyprconf/quickshell/bar/config.json')]:\n    try:\n        os.makedirs(os.path.dirname(p), exist_ok=True)\n        with open(p, 'w', encoding='utf-8') as f: f.write(data_str)\n    except Exception as e: print(e)\n"
        barWriter.command = ["python3", "-c", pyScript, jsonStr]
        barWriter.running = true
    }

    function resetDefaults() {
        root.barHeight = 36
        root.marginTop = 6
        root.marginSides = 10
        root.barPadding = 8
        root.widgetSpacing = 6
        root.capsuleRadius = 12
        root.capsulePadding = 6
        root.capsuleStyle = "islands"
        root.trailStyle = "matrix"
        root.enableScreenFrame = false
        root.frameThickness = 8
        root.frameCornerRadius = 14
        root.barOpacity = 0.90
        root.hidePkgWhenEmpty = false
        root.startWidgets = ["workspaces", "tray", "weather"]
        root.centerWidgets = ["power_profile", "media", "clock", "notification"]
        root.endWidgets = ["pkg_update", "quick_toggles", "system_info", "volume", "power"]
        root.triggerAutoSave()
    }

    function switchTopPanel(mode) {
        if (root.topPanelMode === mode) return
        root.topPanelMode = mode
        autoSaveTimer.stop()

        var jsonStr = JSON.stringify(root.buildPayload(mode), null, 2)
        var switchScript = "import json, os, subprocess, time\n" +
            "p1 = os.path.expanduser('~/.local/share/hyprconf/bar.json')\n" +
            "p2 = os.path.expanduser('~/.hyprconf/quickshell/bar/config.json')\n" +
            "content = '''" + jsonStr + "'''\n" +
            "for p in [p1, p2]:\n" +
            "    try:\n" +
            "        os.makedirs(os.path.dirname(p), exist_ok=True)\n" +
            "        with open(p, 'w', encoding='utf-8') as f:\n" +
            "            f.write(content)\n" +
            "            f.flush()\n" +
            "            os.fsync(f.fileno())\n" +
            "    except Exception as e: print(e)\n"

        if (mode === "bar") {
            switchScript += "subprocess.run(['bash', os.path.expanduser('~/.hyprconf/hypr/scripts/sh/qs-island.sh'), '--stop'], stderr=subprocess.DEVNULL)\n" +
                "subprocess.run(['pkill', '-9', '-f', '^qs -c island'], stderr=subprocess.DEVNULL)\n" +
                "time.sleep(0.1)\n" +
                "subprocess.run(['bash', os.path.expanduser('~/.hyprconf/hypr/scripts/sh/qs-bar.sh'), '--restart'], stderr=subprocess.DEVNULL)\n"
        } else {
            switchScript += "subprocess.run(['qs', 'ipc', '-c', 'bar', 'call', 'bar', 'quit'], stderr=subprocess.DEVNULL)\n" +
                "subprocess.run(['bash', os.path.expanduser('~/.hyprconf/hypr/scripts/sh/qs-bar.sh'), '--stop'], stderr=subprocess.DEVNULL)\n" +
                "subprocess.run(['pkill', '-9', '-f', '^qs -c bar'], stderr=subprocess.DEVNULL)\n" +
                "time.sleep(0.1)\n" +
                "subprocess.run(['bash', os.path.expanduser('~/.hyprconf/hypr/scripts/sh/qs-island.sh'), '--restart'], stderr=subprocess.DEVNULL)\n"
        }
        Quickshell.execDetached(["python3", "-c", switchScript])
    }

    function moveWidget(zoneName, fromIndex, toIndex) {
        var arr = zoneName === "start" ? root.startWidgets.slice() : (zoneName === "center" ? root.centerWidgets.slice() : root.endWidgets.slice())
        if (toIndex < 0 || toIndex >= arr.length) return
        var item = arr.splice(fromIndex, 1)[0]
        arr.splice(toIndex, 0, item)
        if (zoneName === "start") root.startWidgets = arr
        else if (zoneName === "center") root.centerWidgets = arr
        else root.endWidgets = arr
        root.triggerAutoSave()
    }

    function transferWidget(fromZone, toZone, index) {
        var fromArr = fromZone === "start" ? root.startWidgets.slice() : (fromZone === "center" ? root.centerWidgets.slice() : root.endWidgets.slice())
        var toArr = toZone === "start" ? root.startWidgets.slice() : (toZone === "center" ? root.centerWidgets.slice() : root.endWidgets.slice())
        if (index < 0 || index >= fromArr.length) return
        var item = fromArr.splice(index, 1)[0]
        toArr.push(item)

        if (fromZone === "start") root.startWidgets = fromArr
        else if (fromZone === "center") root.centerWidgets = fromArr
        else root.endWidgets = fromArr

        if (toZone === "start") root.startWidgets = toArr
        else if (toZone === "center") root.centerWidgets = toArr
        else root.endWidgets = toArr

        root.triggerAutoSave()
    }

    function removeWidget(zoneName, index) {
        var arr = zoneName === "start" ? root.startWidgets.slice() : (zoneName === "center" ? root.centerWidgets.slice() : root.endWidgets.slice())
        if (index < 0 || index >= arr.length) return
        arr.splice(index, 1)
        if (zoneName === "start") root.startWidgets = arr
        else if (zoneName === "center") root.centerWidgets = arr
        else root.endWidgets = arr
        root.triggerAutoSave()
    }

    function addWidget(zoneName, widgetId) {
        var arr = zoneName === "start" ? root.startWidgets.slice() : (zoneName === "center" ? root.centerWidgets.slice() : root.endWidgets.slice())
        arr.push(widgetId)
        if (zoneName === "start") root.startWidgets = arr
        else if (zoneName === "center") root.centerWidgets = arr
        else root.endWidgets = arr
        root.selectedCustomizerWidget = widgetId
        root.triggerAutoSave()
        root.showAddDialog = false
        if (typeof window !== "undefined" && window && window.showSaveToast !== undefined) {
            var meta = root.getWidgetMeta(widgetId)
            var zoneLabel = zoneName === "start" ? "Start (Left)" : (zoneName === "center" ? "Center" : "End (Right)")
            window.toastMessage = "Added " + meta.name + " to " + zoneLabel
            window.showSaveToast = true
            if (window.toastTimer) window.toastTimer.restart()
        }
    }

    // ── REUSABLE LOCAL STUDIO COMPONENTS ────────────────────────────────────
    component CompactBarSlider: Item {
        id: sItem
        property string label: ""
        property string unit: " px"
        property real fromVal: 0
        property real toVal: 100
        property real stepVal: 1
        property real currentVal: 0
        property string valueText: ""
        signal edited(real v)

        Layout.fillWidth: true
        width: parent ? parent.width : 200
        implicitWidth: 200
        implicitHeight: sCol.implicitHeight

        Column {
            id: sCol
            width: parent.width
            spacing: 4

            RowLayout {
                id: sLabelRow
                width: parent.width
                Text {
                    text: sItem.label
                    color: Theme.alpha(Theme.foreground, 0.88)
                    font.family: "Outfit"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: sItem.valueText.length > 0 ? sItem.valueText : (sItem.currentVal + sItem.unit)
                    color: Theme.accent
                    font.family: "JetBrainsMono Nerd Font, monospace"
                    font.pixelSize: 11
                    font.bold: true
                }
            }

            ModernSlider {
                id: sSlider
                width: parent.width
                from: sItem.fromVal
                to: sItem.toVal
                stepSize: sItem.stepVal
                value: sItem.currentVal
                onMoved: sItem.edited(value)
            }
        }
    }

    component ZoneEditorColumn: Rectangle {
        id: zCol
        property string zoneKey: "start"
        property string zoneTitle: "Start"
        property string leftTarget: ""
        property string rightTarget: ""
        property color badgeColor: Theme.accent
        property var items: []

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: zoneInnerCol.implicitHeight + 20
        radius: 12
        color: Theme.alpha(Theme.background, 0.56)
        border.width: 1
        border.color: Theme.alpha(Theme.foreground, 0.07)

        ColumnLayout {
            id: zoneInnerCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Rectangle {
                    width: 7; height: 7; radius: 3.5
                    color: zCol.badgeColor
                }
                Text {
                    Layout.fillWidth: true
                    text: zCol.zoneTitle
                    color: Theme.foreground
                    font.family: "Outfit"
                    font.weight: Font.DemiBold
                    font.pixelSize: 12
                }
                Rectangle {
                    implicitWidth: countTxt.implicitWidth + 10
                    height: 18
                    radius: 9
                    color: Theme.alpha(zCol.badgeColor, 0.14)
                    Text {
                        id: countTxt
                        anchors.centerIn: parent
                        text: zCol.items.length
                        color: zCol.badgeColor
                        font.family: "JetBrainsMono Nerd Font, monospace"
                        font.pixelSize: 10
                        font.bold: true
                    }
                }
            }

            Repeater {
                model: zCol.items
                delegate: Rectangle {
                    id: modRow
                    required property string modelData
                    required property int index
                    readonly property bool isSel: root.selectedCustomizerWidget === modRow.modelData
                    readonly property bool isHovered: rowHover.hovered

                    Layout.fillWidth: true
                    height: 36
                    radius: 9
                    color: modRow.isSel
                        ? Theme.alpha(Theme.accent, 0.16)
                        : (modRow.isHovered ? Theme.alpha(Theme.surface, 0.85) : Theme.alpha(Theme.surface, 0.50))
                    border.width: modRow.isSel ? 1 : 0
                    border.color: Theme.alpha(Theme.accent, 0.45)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    HoverHandler { id: rowHover }

                    MouseArea {
                        anchors.fill: parent
                        z: -1
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selectedCustomizerWidget = modRow.modelData
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 6
                        spacing: 7

                        Rectangle {
                            width: 22; height: 22; radius: 6
                            color: Theme.alpha(zCol.badgeColor, 0.14)
                            Image {
                                anchors.centerIn: parent
                                width: 13; height: 13
                                source: root.getWidgetSvg(modRow.modelData)
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root.getWidgetMeta(modRow.modelData).name
                            color: modRow.isSel ? Theme.foreground : Theme.alpha(Theme.foreground, 0.88)
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: modRow.isSel ? Font.DemiBold : Font.Medium
                            elide: Text.ElideRight
                        }

                        // Compact hover/selected action strip so labels never truncate at rest
                        Row {
                            spacing: 3
                            opacity: (modRow.isHovered || modRow.isSel) ? 1.0 : 0.0
                            visible: opacity > 0.02
                            Behavior on opacity { NumberAnimation { duration: 120 } }

                            Rectangle {
                                width: 20; height: 20; radius: 5
                                visible: zCol.leftTarget.length > 0
                                color: Theme.alpha(Theme.background, 0.65)
                                Image { anchors.centerIn: parent; width: 10; height: 10; source: root.leftSvg }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.transferWidget(zCol.zoneKey, zCol.leftTarget, modRow.index) }
                            }
                            Rectangle {
                                width: 20; height: 20; radius: 5
                                visible: modRow.index > 0
                                color: Theme.alpha(Theme.background, 0.65)
                                Image { anchors.centerIn: parent; width: 10; height: 10; source: root.upSvg }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.moveWidget(zCol.zoneKey, modRow.index, modRow.index - 1) }
                            }
                            Rectangle {
                                width: 20; height: 20; radius: 5
                                visible: modRow.index < zCol.items.length - 1
                                color: Theme.alpha(Theme.background, 0.65)
                                Image { anchors.centerIn: parent; width: 10; height: 10; source: root.downSvg }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.moveWidget(zCol.zoneKey, modRow.index, modRow.index + 1) }
                            }
                            Rectangle {
                                width: 20; height: 20; radius: 5
                                visible: zCol.rightTarget.length > 0
                                color: Theme.alpha(Theme.background, 0.65)
                                Image { anchors.centerIn: parent; width: 10; height: 10; source: root.rightSvg }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.transferWidget(zCol.zoneKey, zCol.rightTarget, modRow.index) }
                            }
                            Rectangle {
                                width: 20; height: 20; radius: 5
                                color: Theme.alpha(Theme.error, 0.16)
                                Image { anchors.centerIn: parent; width: 10; height: 10; source: root.trashSvg }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.removeWidget(zCol.zoneKey, modRow.index) }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 30
                radius: 8
                color: addHover.hovered ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.surface, 0.45)
                border.width: 1
                border.color: addHover.hovered ? Theme.alpha(Theme.accent, 0.45) : Theme.alpha(Theme.foreground, 0.08)
                Behavior on color { ColorAnimation { duration: 120 } }
                HoverHandler { id: addHover }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 5
                    Image { width: 11; height: 11; source: root.plusSvg }
                    Text {
                        text: "Add Module"
                        color: Theme.accent
                        font.family: "Outfit"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.addTargetZone = zCol.zoneKey
                        root.showAddDialog = true
                    }
                }
            }
        }
    }

    // ── MAIN STUDIO SHELL (PINNED COMMAND HEADER + 3 CLEAN SUB-TABS) ────────
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 14

        // 1. Pinned Top Interface Bar (Mode Selector + Quick Actions)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: commandCol.implicitHeight + 22
            radius: 14
            color: Theme.alpha(Theme.surface, 0.46)
            border.width: 1
            border.color: Theme.alpha(Theme.foreground, 0.08)

            // Specular top accent hairline
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Theme.alpha(Theme.accent, 0.35) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            ColumnLayout {
                id: commandCol
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    // Master Panel Switcher: Dynamic Island vs Full Top Bar
                    Rectangle {
                        Layout.fillWidth: true
                        height: 36
                        radius: 10
                        color: Theme.alpha(Theme.background, 0.65)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.07)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 3
                            spacing: 4

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 7
                                color: root.topPanelMode === "island" ? Theme.alpha(Theme.accent, 0.18) : "transparent"
                                border.width: root.topPanelMode === "island" ? 1 : 0
                                border.color: Theme.alpha(Theme.accent, 0.45)
                                Behavior on color { ColorAnimation { duration: 140 } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Image {
                                        width: 14; height: 14
                                        source: root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + (root.topPanelMode === "island" ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)) + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="6" width="16" height="6" rx="3"/><line x1="8" y1="16" x2="8" y2="18"/><line x1="12" y1="15" x2="12" y2="19"/><line x1="16" y1="16" x2="16" y2="18"/></svg>')
                                    }
                                    Text {
                                        text: "Dynamic Island"
                                        color: root.topPanelMode === "island" ? Theme.foreground : Theme.alpha(Theme.foreground, 0.65)
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                        font.weight: root.topPanelMode === "island" ? Font.DemiBold : Font.Medium
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.switchTopPanel("island")
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 7
                                color: root.topPanelMode === "bar" ? Theme.alpha(Theme.accent, 0.18) : "transparent"
                                border.width: root.topPanelMode === "bar" ? 1 : 0
                                border.color: Theme.alpha(Theme.accent, 0.45)
                                Behavior on color { ColorAnimation { duration: 140 } }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Image {
                                        width: 14; height: 14
                                        source: root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + (root.topPanelMode === "bar" ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)) + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="4" width="20" height="5" rx="1.5"/><rect x="2" y="12" width="20" height="8" rx="2" stroke-dasharray="2 2"/></svg>')
                                    }
                                    Text {
                                        text: "Full Top Bar"
                                        color: root.topPanelMode === "bar" ? Theme.foreground : Theme.alpha(Theme.foreground, 0.65)
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                        font.weight: root.topPanelMode === "bar" ? Font.DemiBold : Font.Medium
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.switchTopPanel("bar")
                                }
                            }
                        }
                    }

                    // Compact Reload + Reset Pills
                    Rectangle {
                        implicitWidth: reloadRow.implicitWidth + 18
                        height: 36
                        radius: 9
                        color: reloadHover.hovered ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.background, 0.55)
                        border.width: 1
                        border.color: reloadHover.hovered ? Theme.alpha(Theme.accent, 0.40) : Theme.alpha(Theme.foreground, 0.08)
                        HoverHandler { id: reloadHover }
                        RowLayout {
                            id: reloadRow
                            anchors.centerIn: parent
                            spacing: 6
                            Image { width: 12; height: 12; source: root.refreshSvg }
                            Text { text: "Reload"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Medium }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: barReloader.running = true }
                    }

                    Rectangle {
                        implicitWidth: resetRow.implicitWidth + 18
                        height: 36
                        radius: 9
                        color: resetHover.hovered ? Theme.alpha(Theme.error, 0.16) : Theme.alpha(Theme.background, 0.55)
                        border.width: 1
                        border.color: resetHover.hovered ? Theme.alpha(Theme.error, 0.40) : Theme.alpha(Theme.foreground, 0.08)
                        HoverHandler { id: resetHover }
                        RowLayout {
                            id: resetRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text { text: "Reset"; color: resetHover.hovered ? Theme.error : Theme.alpha(Theme.foreground, 0.78); font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Medium }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.resetDefaults() }
                    }
                }

                // 3 Sub-Section Navigation Tabs
                Rectangle {
                    Layout.fillWidth: true
                    height: 34
                    radius: 10
                    color: Theme.alpha(Theme.background, 0.50)

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 3
                        spacing: 4

                        Repeater {
                            model: [
                                { idx: 0, label: "Layout & Zones" },
                                { idx: 1, label: "Style, Frame & Geometry" },
                                { idx: 2, label: "Module Inspector" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool act: root.activeTab === modelData.idx
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 7
                                color: act ? Theme.alpha(Theme.surface, 0.90) : "transparent"
                                border.width: act ? 1 : 0
                                border.color: Theme.alpha(Theme.accent, 0.35)
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: act ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: act ? Font.DemiBold : Font.Medium
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.activeTab = modelData.idx
                                }
                            }
                        }
                    }
                }
            }
        }

        // ════════════════════════════════════════════════════════════════════
        // TAB 0: LAYOUT & ZONES (LIVE PREVIEW + CLEAN 3-ZONE EDITOR)
        // ════════════════════════════════════════════════════════════════════
        ScrollView {
            visible: root.activeTab === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth

            Column {
                width: parent.width - 8
                spacing: 14

                // Live Preview reflecting Glass+Frame vs Frameless vs Floating Islands
                SettingCard {
                    title: "Live Top Bar & Frame Preview"
                    description: root.enableScreenFrame
                        ? ("Continuous terminal-bg bar + " + root.frameThickness + "px screen frame (borderless element groups)")
                        : (root.capsuleStyle === "islands"
                            ? "Floating Obsidian Islands mode with framed widget capsules"
                            : "Full-width Obsidian Glass shelf with framed element pods")

                    Rectangle {
                        width: parent.width
                        height: 62
                        radius: 10
                        color: Theme.alpha(Theme.background, 0.95)
                        clip: true

                        // Optional simulated screen frame left/right/bottom hints
                        Rectangle {
                            visible: root.enableScreenFrame
                            anchors.left: parent.left
                            anchors.top: previewShelf.bottom
                            anchors.bottom: parent.bottom
                            width: Math.max(4, Math.round(root.frameThickness * 0.45))
                            color: Theme.background
                        }
                        Rectangle {
                            visible: root.enableScreenFrame
                            anchors.right: parent.right
                            anchors.top: previewShelf.bottom
                            anchors.bottom: parent.bottom
                            width: Math.max(4, Math.round(root.frameThickness * 0.45))
                            color: Theme.background
                        }

                        // Preview Bar Shelf / Transparent Track
                        Rectangle {
                            id: previewShelf
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.topMargin: (root.enableScreenFrame || root.capsuleStyle === "glass") ? 0 : Math.min(8, root.marginTop)
                            anchors.leftMargin: (root.enableScreenFrame || root.capsuleStyle === "glass") ? 0 : Math.min(14, root.marginSides)
                            anchors.rightMargin: (root.enableScreenFrame || root.capsuleStyle === "glass") ? 0 : Math.min(14, root.marginSides)
                            height: Math.min(34, Math.max(26, root.barHeight - 2))
                            radius: (root.enableScreenFrame || root.capsuleStyle === "glass") ? 0 : Math.min(root.capsuleRadius, height / 2)
                            color: (root.enableScreenFrame || root.capsuleStyle === "glass") ? Theme.alpha(Theme.background, root.barOpacity) : "transparent"
                            border.width: (!root.enableScreenFrame && root.capsuleStyle === "glass") ? 1 : 0
                            border.color: Theme.alpha(Theme.accent, 0.25)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: root.enableScreenFrame ? Math.max(8, root.frameThickness) : 8
                                anchors.rightMargin: root.enableScreenFrame ? Math.max(8, root.frameThickness) : 8

                                // Left Zone Preview Capsule
                                Rectangle {
                                    height: 24
                                    implicitWidth: leftPrevRow.implicitWidth + 10
                                    radius: Math.min(root.capsuleRadius, 12)
                                    color: root.enableScreenFrame ? "transparent" : (root.capsuleStyle === "islands" ? Theme.alpha(Theme.background, 0.90) : Theme.alpha(Theme.surface, 0.75))
                                    border.width: root.enableScreenFrame ? 0 : 1
                                    border.color: Theme.alpha(Theme.accent, 0.28)
                                    Row {
                                        id: leftPrevRow
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Repeater {
                                            model: root.startWidgets.slice(0, 6)
                                            delegate: Item {
                                                width: 18; height: 18
                                                Image { anchors.centerIn: parent; width: 12; height: 12; source: root.getWidgetSvg(modelData) }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectedCustomizerWidget = modelData }
                                            }
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                // Center Zone Preview Capsule
                                Rectangle {
                                    height: 24
                                    implicitWidth: centerPrevRow.implicitWidth + 10
                                    radius: Math.min(root.capsuleRadius, 12)
                                    color: root.enableScreenFrame ? "transparent" : (root.capsuleStyle === "islands" ? Theme.alpha(Theme.background, 0.90) : Theme.alpha(Theme.surface, 0.75))
                                    border.width: root.enableScreenFrame ? 0 : 1
                                    border.color: Theme.alpha(Theme.accent, 0.30)
                                    Row {
                                        id: centerPrevRow
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Repeater {
                                            model: root.centerWidgets.slice(0, 6)
                                            delegate: Item {
                                                width: 18; height: 18
                                                Image { anchors.centerIn: parent; width: 12; height: 12; source: root.getWidgetSvg(modelData) }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectedCustomizerWidget = modelData }
                                            }
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                // Right Zone Preview Capsule
                                Rectangle {
                                    height: 24
                                    implicitWidth: rightPrevRow.implicitWidth + 10
                                    radius: Math.min(root.capsuleRadius, 12)
                                    color: root.enableScreenFrame ? "transparent" : (root.capsuleStyle === "islands" ? Theme.alpha(Theme.background, 0.90) : Theme.alpha(Theme.surface, 0.75))
                                    border.width: root.enableScreenFrame ? 0 : 1
                                    border.color: Theme.alpha(Theme.accent, 0.28)
                                    Row {
                                        id: rightPrevRow
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Repeater {
                                            model: root.endWidgets.slice(0, 7)
                                            delegate: Item {
                                                width: 18; height: 18
                                                Image { anchors.centerIn: parent; width: 12; height: 12; source: root.getWidgetSvg(modelData) }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectedCustomizerWidget = modelData }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Mock app pane hint below shelf
                        Rectangle {
                            anchors.top: previewShelf.bottom
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: root.enableScreenFrame ? Math.max(4, Math.round(root.frameThickness * 0.45)) : 8
                            anchors.rightMargin: root.enableScreenFrame ? Math.max(4, Math.round(root.frameThickness * 0.45)) : 8
                            anchors.bottomMargin: root.enableScreenFrame ? Math.max(4, Math.round(root.frameThickness * 0.45)) : 4
                            radius: root.enableScreenFrame ? Math.min(8, Math.round(root.frameCornerRadius * 0.45)) : 6
                            color: Theme.alpha(Theme.surface, 0.35)
                            Text {
                                anchors.centerIn: parent
                                text: root.enableScreenFrame ? "Active Workspace Area (Framed)" : "Active Workspace Area"
                                color: Theme.alpha(Theme.foreground, 0.32)
                                font.family: "Outfit"
                                font.pixelSize: 10
                            }
                        }
                    }
                }

                // 3-Zone Editor
                SettingCard {
                    title: "Zone Modules"
                    description: "Hover any module to reorder or move across zones • Click a module to inspect its options"

                    RowLayout {
                        width: parent.width
                        spacing: 10

                        ZoneEditorColumn {
                            zoneKey: "start"
                            zoneTitle: "Start (Left)"
                            rightTarget: "center"
                            badgeColor: "#38bdf8"
                            items: root.startWidgets
                        }

                        ZoneEditorColumn {
                            zoneKey: "center"
                            zoneTitle: "Center"
                            leftTarget: "start"
                            rightTarget: "end"
                            badgeColor: Theme.accent
                            items: root.centerWidgets
                        }

                        ZoneEditorColumn {
                            zoneKey: "end"
                            zoneTitle: "End (Right)"
                            leftTarget: "center"
                            badgeColor: "#10b981"
                            items: root.endWidgets
                        }
                    }

                    // Contextual quick jump to Module Inspector for selected widget
                    Rectangle {
                        width: parent.width
                        height: 36
                        radius: 9
                        color: Theme.alpha(Theme.background, 0.55)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 8

                            Image { width: 15; height: 15; source: root.getWidgetSvg(root.selectedCustomizerWidget) }
                            Text {
                                Layout.fillWidth: true
                                text: "Selected: " + root.getWidgetMeta(root.selectedCustomizerWidget).name + " (" + root.getWidgetZoneStatus(root.selectedCustomizerWidget) + ")"
                                color: Theme.alpha(Theme.foreground, 0.85)
                                font.family: "Outfit"
                                font.pixelSize: 12
                            }
                            Rectangle {
                                implicitWidth: cfgRow.implicitWidth + 16
                                height: 24
                                radius: 7
                                color: cfgHover.hovered ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.accent, 0.14)
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.40)
                                HoverHandler { id: cfgHover }
                                RowLayout {
                                    id: cfgRow
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Image { width: 11; height: 11; source: root.slidersSvg }
                                    Text { text: "Configure Module"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.activeTab = 2
                                }
                            }
                        }
                    }
                }
            }
        }

        // ════════════════════════════════════════════════════════════════════
        // TAB 1: STYLE, SCREEN FRAME & GEOMETRY
        // ════════════════════════════════════════════════════════════════════
        ScrollView {
            visible: root.activeTab === 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth

            Column {
                width: parent.width - 8
                spacing: 14

                // Bar Aesthetic Style
                SettingCard {
                    title: "Bar Architecture & Screen Frame"
                    description: "Configure floating wings vs continuous bar, and toggle the terminal-bg perimeter screen frame"

                    RowLayout {
                        width: parent.width
                        spacing: 10

                        // Floating Islands
                        Rectangle {
                            Layout.fillWidth: true
                            height: 58
                            radius: 11
                            color: root.capsuleStyle === "islands" ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                            border.width: root.capsuleStyle === "islands" ? 1.5 : 1
                            border.color: root.capsuleStyle === "islands" ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 10
                                Row {
                                    spacing: 3
                                    Rectangle { width: 9; height: 20; radius: 5; color: Theme.background; border.width: 1; border.color: Theme.accent }
                                    Rectangle { width: 12; height: 20; radius: 5; color: Theme.background; border.width: 1; border.color: Theme.accent }
                                    Rectangle { width: 9; height: 20; radius: 5; color: Theme.background; border.width: 1; border.color: Theme.accent }
                                }
                                Column {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text { text: "Floating Islands"; color: Theme.foreground; font.family: "Outfit"; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                    Text { text: "3 modular floating obsidian wings with transparent gaps"; color: Theme.alpha(Theme.foreground, 0.55); font.family: "Outfit"; font.pixelSize: 11 }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.capsuleStyle = "islands"
                                    root.enableScreenFrame = false
                                    root.triggerAutoSave()
                                }
                            }
                        }

                        // Continuous Terminal-BG Shelf
                        Rectangle {
                            Layout.fillWidth: true
                            height: 58
                            radius: 11
                            color: root.capsuleStyle === "glass" ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                            border.width: root.capsuleStyle === "glass" ? 1.5 : 1
                            border.color: root.capsuleStyle === "glass" ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 10
                                Rectangle {
                                    width: 34; height: 20; radius: 5
                                    color: Theme.background
                                    border.width: 1; border.color: Theme.accent
                                }
                                Column {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text { text: "Full Terminal Shelf"; color: Theme.foreground; font.family: "Outfit"; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                    Text { text: "Edge-to-edge unified bar matching terminal background"; color: Theme.alpha(Theme.foreground, 0.55); font.family: "Outfit"; font.pixelSize: 11 }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.capsuleStyle = "glass"
                                    root.enableScreenFrame = true
                                    root.triggerAutoSave()
                                }
                            }
                        }
                    }

                    // Screen Frame Master Toggle + Geometry Sliders
                    Rectangle {
                        width: parent.width
                        implicitHeight: frameCol.implicitHeight + 24
                        radius: 11
                        color: Theme.alpha(Theme.background, 0.52)
                        border.width: 1
                        border.color: root.enableScreenFrame ? Theme.alpha(Theme.accent, 0.32) : Theme.alpha(Theme.foreground, 0.08)

                        Column {
                            id: frameCol
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 12

                            RowLayout {
                                width: parent.width
                                Column {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: "Perimeter Screen Frame"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }
                                    Text {
                                        text: root.enableScreenFrame
                                            ? "Active: wraps left, right & bottom edges in terminal bg and removes element borders"
                                            : "Disabled: bar element groups display obsidian backgrounds & borders"
                                        color: Theme.alpha(Theme.foreground, 0.55)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                    }
                                }
                                CapsuleSwitch {
                                    checked: root.enableScreenFrame
                                    onToggled: {
                                        root.enableScreenFrame = checked
                                        root.triggerAutoSave()
                                    }
                                }
                            }

                            RowLayout {
                                width: parent.width
                                spacing: 18
                                visible: root.enableScreenFrame

                                CompactBarSlider {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    label: "Frame Edge Thickness"
                                    fromVal: 4; toVal: 24; stepVal: 1
                                    currentVal: root.frameThickness
                                    onEdited: v => { root.frameThickness = Math.round(v); root.triggerAutoSave(); }
                                }

                                CompactBarSlider {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 1
                                    label: "Inner Corner Radius"
                                    fromVal: 6; toVal: 28; stepVal: 1
                                    currentVal: root.frameCornerRadius
                                    onEdited: v => { root.frameCornerRadius = Math.round(v); root.triggerAutoSave(); }
                                }
                            }
                        }
                    }
                }

                // Trail Stream Bridge (Floating Islands)
                SettingCard {
                    title: "Island Trail Stream Bridge"
                    description: root.capsuleStyle === "islands" && !root.enableScreenFrame
                        ? "Animated photonic particle bridges linking the 3 floating islands"
                        : "Switch to Floating Islands (with Screen Frame disabled) to see bridge trails between capsules"
                    opacity: (root.capsuleStyle === "islands" && !root.enableScreenFrame) ? 1.0 : 0.65

                    RowLayout {
                        width: parent.width
                        spacing: 10

                        Repeater {
                            model: [
                                { id: "matrix", name: "Matrix Stream", desc: "Neon accent pulses" },
                                { id: "thunder", name: "Thunder Storm", desc: "Plasma sine wave" },
                                { id: "none", name: "Clean Gaps", desc: "Minimal open space" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool sel: root.trailStyle === modelData.id || (modelData.id === "thunder" && root.trailStyle === "storm")
                                Layout.fillWidth: true
                                height: 48
                                radius: 10
                                color: sel ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.48)
                                border.width: sel ? 1.5 : 1
                                border.color: sel ? Theme.accent : Theme.alpha(Theme.foreground, 0.08)

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 1
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.name
                                        color: sel ? Theme.accent : Theme.foreground
                                        font.family: "Outfit"
                                        font.weight: Font.DemiBold
                                        font.pixelSize: 12
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.desc
                                        color: Theme.alpha(Theme.foreground, 0.50)
                                        font.family: "Outfit"
                                        font.pixelSize: 10
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.trailStyle = modelData.id
                                        root.triggerAutoSave()
                                    }
                                }
                            }
                        }
                    }
                }

                // Balanced 2-Column Geometry & Behavior Card
                SettingCard {
                    title: "Dimensions, Spacing & Visibility"
                    description: "Fine-tune height, capsule geometry, opacity and module behavior"

                    RowLayout {
                        width: parent.width
                        spacing: 20

                        Column {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignTop
                            spacing: 12

                            CompactBarSlider {
                                label: "Bar Height"
                                fromVal: 28; toVal: 52; stepVal: 1
                                currentVal: root.barHeight
                                onEdited: v => { root.barHeight = Math.round(v); root.triggerAutoSave(); }
                            }
                            CompactBarSlider {
                                label: "Capsule Radius"
                                fromVal: 4; toVal: 24; stepVal: 1
                                currentVal: root.capsuleRadius
                                onEdited: v => { root.capsuleRadius = Math.round(v); root.triggerAutoSave(); }
                            }
                            CompactBarSlider {
                                label: "Widget Spacing"
                                fromVal: 2; toVal: 24; stepVal: 1
                                currentVal: root.widgetSpacing
                                onEdited: v => { root.widgetSpacing = Math.round(v); root.triggerAutoSave(); }
                            }
                            CompactBarSlider {
                                label: "Background Opacity"
                                fromVal: 0.10; toVal: 1.0; stepVal: 0.05
                                currentVal: root.barOpacity
                                valueText: Math.round(root.barOpacity * 100) + " %"
                                onEdited: v => { root.barOpacity = parseFloat(v.toFixed(2)); root.triggerAutoSave(); }
                            }
                        }

                        Column {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignTop
                            spacing: 12

                            CompactBarSlider {
                                label: "Top Margin"
                                fromVal: 0; toVal: 24; stepVal: 1
                                currentVal: root.marginTop
                                onEdited: v => { root.marginTop = Math.round(v); root.triggerAutoSave(); }
                            }
                            CompactBarSlider {
                                label: "Side Margins"
                                fromVal: 0; toVal: 48; stepVal: 1
                                currentVal: root.marginSides
                                onEdited: v => { root.marginSides = Math.round(v); root.triggerAutoSave(); }
                            }
                            CompactBarSlider {
                                label: "Capsule Padding"
                                fromVal: 4; toVal: 20; stepVal: 1
                                currentVal: root.capsulePadding
                                onEdited: v => { root.capsulePadding = Math.round(v); root.triggerAutoSave(); }
                            }

                            RowLayout {
                                width: parent.width
                                height: 38
                                Column {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text { text: "Hide Updates When 0"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.Medium }
                                    Text { text: "Auto-hide update pill when empty"; color: Theme.alpha(Theme.foreground, 0.52); font.family: "Outfit"; font.pixelSize: 10 }
                                }
                                CapsuleSwitch {
                                    checked: root.hidePkgWhenEmpty
                                    onToggled: {
                                        root.hidePkgWhenEmpty = checked
                                        root.triggerAutoSave()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ════════════════════════════════════════════════════════════════════
        // TAB 2: MODULE INSPECTOR (MASTER-DETAIL SPLIT VIEW)
        // ════════════════════════════════════════════════════════════════════
        RowLayout {
            visible: root.activeTab === 2
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 12

            // Left Module Selector Rail
            Rectangle {
                Layout.preferredWidth: 255
                Layout.fillHeight: true
                radius: 14
                color: Theme.alpha(Theme.surface, 0.44)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.08)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    Flow {
                        Layout.fillWidth: true
                        spacing: 5
                        Repeater {
                            model: ["All", "In Bar", "Workspace", "Audio & Media", "Performance", "Utilities"]
                            delegate: Rectangle {
                                required property string modelData
                                readonly property bool act: root.customizerCategoryFilter === modelData
                                height: 24
                                implicitWidth: fCatTxt.implicitWidth + 14
                                radius: 7
                                color: act ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                                border.width: 1
                                border.color: act ? Theme.accent : Theme.alpha(Theme.foreground, 0.08)
                                Text {
                                    id: fCatTxt
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: act ? Theme.accent : Theme.alpha(Theme.foreground, 0.72)
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    font.weight: act ? Font.DemiBold : Font.Normal
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.customizerCategoryFilter = modelData
                                }
                            }
                        }
                    }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.filteredInspectorWidgets

                        delegate: Rectangle {
                            id: railItem
                            required property var modelData
                            readonly property bool sel: root.selectedCustomizerWidget === modelData.id
                            width: ListView.view.width
                            height: 36
                            radius: 8
                            color: sel ? Theme.alpha(Theme.accent, 0.18) : (railHover.hovered ? Theme.alpha(Theme.background, 0.65) : Theme.alpha(Theme.background, 0.35))
                            border.width: sel ? 1 : 0
                            border.color: Theme.alpha(Theme.accent, 0.45)
                            HoverHandler { id: railHover }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 9
                                spacing: 8
                                Image { width: 14; height: 14; source: root.getWidgetSvg(modelData.id) }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: sel ? Theme.accent : Theme.foreground
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: sel ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight
                                }
                                Rectangle {
                                    width: 6; height: 6; radius: 3
                                    color: {
                                        if (root.startWidgets.indexOf(modelData.id) !== -1) return "#38bdf8"
                                        if (root.centerWidgets.indexOf(modelData.id) !== -1) return Theme.accent
                                        if (root.endWidgets.indexOf(modelData.id) !== -1) return "#10b981"
                                        return Theme.alpha(Theme.foreground, 0.18)
                                    }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectedCustomizerWidget = modelData.id
                            }
                        }
                    }
                }
            }

            // Right Module Detail Panel
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 14
                color: Theme.alpha(Theme.surface, 0.44)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.08)

                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 16
                    clip: true
                    contentWidth: availableWidth

                    ColumnLayout {
                        width: parent.width
                        spacing: 16

                        // Selected Module Header
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            Rectangle {
                                width: 42; height: 42; radius: 11
                                color: Theme.alpha(Theme.accent, 0.16)
                                border.width: 1; border.color: Theme.alpha(Theme.accent, 0.40)
                                Image { anchors.centerIn: parent; width: 20; height: 20; source: root.getWidgetSvg(root.selectedCustomizerWidget) }
                            }

                            Column {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    text: root.getWidgetMeta(root.selectedCustomizerWidget).name
                                    font.family: "Outfit"; font.pixelSize: 16; font.weight: Font.Bold; color: Theme.foreground
                                }
                                Text {
                                    width: parent.width
                                    text: root.getWidgetMeta(root.selectedCustomizerWidget).desc
                                    font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.58)
                                    wrapMode: Text.WordWrap
                                }
                            }

                            Rectangle {
                                height: 24
                                implicitWidth: zBadgeTxt.implicitWidth + 16
                                radius: 12
                                color: Theme.alpha(Theme.accent, 0.14)
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.35)
                                Text {
                                    id: zBadgeTxt
                                    anchors.centerIn: parent
                                    text: root.getWidgetZoneStatus(root.selectedCustomizerWidget)
                                    font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.accent
                                }
                            }
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.alpha(Theme.foreground, 0.08) }

                        // ── AUDIO SPECTRUM VISUALIZER OPTIONS ──────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "visualizer"
                            Layout.fillWidth: true
                            spacing: 14

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Text { text: "Equalizer Growth Direction"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Repeater {
                                        model: [
                                            { id: "bottom", label: "Bottom Baseline (Upward)" },
                                            { id: "center", label: "Centered (Outward)" },
                                            { id: "top", label: "Top Baseline (Downward)" }
                                        ]
                                        Rectangle {
                                            required property var modelData
                                            height: 30; implicitWidth: modeText.implicitWidth + 20; radius: 8
                                            color: root.getWidgetOption("visualizer", "alignment", "bottom") === modelData.id ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                                            border.width: 1
                                            border.color: root.getWidgetOption("visualizer", "alignment", "bottom") === modelData.id ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                            Text {
                                                id: modeText; anchors.centerIn: parent; text: modelData.label
                                                font.family: "Outfit"; font.pixelSize: 11
                                                color: root.getWidgetOption("visualizer", "alignment", "bottom") === modelData.id ? Theme.accent : Theme.alpha(Theme.foreground, 0.80)
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setWidgetOption("visualizer", "alignment", modelData.id) }
                                        }
                                    }
                                }
                            }

                            CompactBarSlider {
                                label: "Number of Spectrum Bars"; unit: " bars"
                                fromVal: 4; toVal: 16; stepVal: 1
                                currentVal: root.getWidgetOption("visualizer", "bars", 8)
                                onEdited: v => root.setWidgetOption("visualizer", "bars", Math.round(v))
                            }
                            CompactBarSlider {
                                label: "Bar Width"; fromVal: 2.0; toVal: 6.0; stepVal: 0.5
                                currentVal: root.getWidgetOption("visualizer", "bar_width", 3.0)
                                valueText: Number(root.getWidgetOption("visualizer", "bar_width", 3.0)).toFixed(1) + " px"
                                onEdited: v => root.setWidgetOption("visualizer", "bar_width", parseFloat(v.toFixed(1)))
                            }
                            CompactBarSlider {
                                label: "Bar Gap / Spacing"; fromVal: 1.5; toVal: 6.0; stepVal: 0.5
                                currentVal: root.getWidgetOption("visualizer", "spacing", 2.5)
                                valueText: Number(root.getWidgetOption("visualizer", "spacing", 2.5)).toFixed(1) + " px"
                                onEdited: v => root.setWidgetOption("visualizer", "spacing", parseFloat(v.toFixed(1)))
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "Hide Visualizer When Idle"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                    Text { text: "Only show when audio is actively playing"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) }
                                }
                                CapsuleSwitch {
                                    checked: !!root.getWidgetOption("visualizer", "hide_when_idle", false)
                                    onToggled: root.setWidgetOption("visualizer", "hide_when_idle", checked)
                                }
                            }
                        }

                        // ── DYNAMIC WORKSPACES OPTIONS ─────────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "workspaces"
                            Layout.fillWidth: true
                            spacing: 14

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Text { text: "Workspace Symbol Aesthetic"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    Repeater {
                                        model: [
                                            { id: "kanji", label: "Kanji (一 二 三 四 五)" },
                                            { id: "number", label: "Numbers (1 2 3 4 5)" },
                                            { id: "glyph", label: "Glyphs (✦ ◈ ◆ ❖ ⬡)" },
                                            { id: "dot", label: "Dots (• • • • •)" }
                                        ]
                                        Rectangle {
                                            required property var modelData
                                            height: 30; implicitWidth: wsOptText.implicitWidth + 20; radius: 8
                                            color: root.getWidgetOption("workspaces", "style", "kanji") === modelData.id ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                                            border.width: 1
                                            border.color: root.getWidgetOption("workspaces", "style", "kanji") === modelData.id ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                            Text {
                                                id: wsOptText; anchors.centerIn: parent; text: modelData.label
                                                font.family: "Outfit"; font.pixelSize: 11
                                                color: root.getWidgetOption("workspaces", "style", "kanji") === modelData.id ? Theme.accent : Theme.alpha(Theme.foreground, 0.80)
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setWidgetOption("workspaces", "style", modelData.id) }
                                        }
                                    }
                                }
                            }
                            CompactBarSlider {
                                label: "Visible Workspace Count"; unit: " slots"
                                fromVal: 3; toVal: 10; stepVal: 1
                                currentVal: root.getWidgetOption("workspaces", "count", 5)
                                onEdited: v => root.setWidgetOption("workspaces", "count", Math.round(v))
                            }
                        }

                        // ── CLOCK & CALENDAR OPTIONS ───────────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "clock"
                            Layout.fillWidth: true
                            spacing: 14

                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "24-Hour Time Format"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                    Text { text: "Display 14:30 instead of 02:30 PM"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) }
                                }
                                CapsuleSwitch { checked: !!root.getWidgetOption("clock", "format_24h", true); onToggled: root.setWidgetOption("clock", "format_24h", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "Show Live Seconds"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                    Text { text: "Show real-time seconds ticking counter"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) }
                                }
                                CapsuleSwitch { checked: !!root.getWidgetOption("clock", "show_seconds", false); onToggled: root.setWidgetOption("clock", "show_seconds", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "Show Calendar Date Chip"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                    Text { text: "Display weekday and short date alongside time"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) }
                                }
                                CapsuleSwitch { checked: root.getWidgetOption("clock", "show_date", true) !== false; onToggled: root.setWidgetOption("clock", "show_date", checked) }
                            }
                        }

                        // ── ACTIVE WINDOW TITLE OPTIONS ────────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "active_window"
                            Layout.fillWidth: true
                            spacing: 14

                            CompactBarSlider {
                                label: "Max Title Characters"; unit: " chars"
                                fromVal: 12; toVal: 50; stepVal: 2
                                currentVal: root.getWidgetOption("active_window", "max_length", 28)
                                onEdited: v => root.setWidgetOption("active_window", "max_length", Math.round(v))
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "Show Application Icon"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                    Text { text: "Show vector icon before window title"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) }
                                }
                                CapsuleSwitch { checked: root.getWidgetOption("active_window", "show_icon", true) !== false; onToggled: root.setWidgetOption("active_window", "show_icon", checked) }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 6
                                Text { text: "Empty Workspace Fallback Label"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                Flow {
                                    Layout.fillWidth: true; spacing: 8
                                    Repeater {
                                        model: ["Desktop", "Hyprland", "Workspace", "Empty"]
                                        Rectangle {
                                            required property string modelData
                                            height: 30; implicitWidth: fbText.implicitWidth + 20; radius: 7
                                            color: root.getWidgetOption("active_window", "fallback", "Desktop") === modelData ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                                            border.width: 1
                                            border.color: root.getWidgetOption("active_window", "fallback", "Desktop") === modelData ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                            Text { id: fbText; anchors.centerIn: parent; text: modelData; font.family: "Outfit"; font.pixelSize: 11; color: root.getWidgetOption("active_window", "fallback", "Desktop") === modelData ? Theme.accent : Theme.alpha(Theme.foreground, 0.80) }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setWidgetOption("active_window", "fallback", modelData) }
                                        }
                                    }
                                }
                            }
                        }

                        // ── BATTERY & AC POWER OPTIONS ─────────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "battery"
                            Layout.fillWidth: true
                            spacing: 14

                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "Show Percentage Value"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                    Text { text: "Display numerical charge percentage beside icon"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) }
                                }
                                CapsuleSwitch { checked: root.getWidgetOption("battery", "show_percent", true) !== false; onToggled: root.setWidgetOption("battery", "show_percent", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "Show AC Badge on Desktops"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                    Text { text: "Display AC power indicator without a battery"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) }
                                }
                                CapsuleSwitch { checked: root.getWidgetOption("battery", "show_on_desktop", true) !== false; onToggled: root.setWidgetOption("battery", "show_on_desktop", checked) }
                            }
                        }

                        // ── NETWORK SPEED MONITOR OPTIONS ──────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "network"
                            Layout.fillWidth: true
                            spacing: 14

                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "Show Direction Arrows (↓ & ↑)"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                    Text { text: "Show arrow glyphs before download/upload rates"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) }
                                }
                                CapsuleSwitch { checked: root.getWidgetOption("network", "show_arrows", true) !== false; onToggled: root.setWidgetOption("network", "show_arrows", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "Compact Mode (Download Only)"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                    Text { text: "Show download throughput only to save bar width"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) }
                                }
                                CapsuleSwitch { checked: !!root.getWidgetOption("network", "compact", false); onToggled: root.setWidgetOption("network", "compact", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "Show Network Icon"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                    Text { text: "Display Wifi / Ethernet icon before readouts"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) }
                                }
                                CapsuleSwitch { checked: root.getWidgetOption("network", "show_icon", true) !== false; onToggled: root.setWidgetOption("network", "show_icon", checked) }
                            }
                        }

                        // ── SYSTEM MONITOR OPTIONS ─────────────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "system_info"
                            Layout.fillWidth: true
                            spacing: 14

                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show RAM Memory Load"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display memory usage in gigabytes"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: root.getWidgetOption("system_info", "show_ram", true) !== false; onToggled: root.setWidgetOption("system_info", "show_ram", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show CPU Load"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display CPU utilization percentage"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: root.getWidgetOption("system_info", "show_cpu", true) !== false; onToggled: root.setWidgetOption("system_info", "show_cpu", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show Root Disk Usage"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display root partition disk space occupied"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: !!root.getWidgetOption("system_info", "show_disk", false); onToggled: root.setWidgetOption("system_info", "show_disk", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show Gauge Icon"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display speedometer icon beside telemetry"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: root.getWidgetOption("system_info", "show_icon", true) !== false; onToggled: root.setWidgetOption("system_info", "show_icon", checked) }
                            }
                        }

                        // ── MEDIA PLAYER OPTIONS ───────────────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "media"
                            Layout.fillWidth: true
                            spacing: 14

                            CompactBarSlider {
                                label: "Max Track Characters"; unit: " chars"
                                fromVal: 12; toVal: 40; stepVal: 2
                                currentVal: root.getWidgetOption("media", "max_length", 22)
                                onEdited: v => root.setWidgetOption("media", "max_length", Math.round(v))
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show Artist Name"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display 'Track • Artist' instead of title only"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: root.getWidgetOption("media", "show_artist", true) !== false; onToggled: root.setWidgetOption("media", "show_artist", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show Music Wave Icon"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display animated media icon"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: root.getWidgetOption("media", "show_icon", true) !== false; onToggled: root.setWidgetOption("media", "show_icon", checked) }
                            }
                        }

                        // ── VOLUME CONTROLLER OPTIONS ──────────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "volume"
                            Layout.fillWidth: true
                            spacing: 14

                            CompactBarSlider {
                                label: "Mouse Wheel Scroll Step"; unit: "% / tick"
                                fromVal: 1; toVal: 10; stepVal: 1
                                currentVal: root.getWidgetOption("volume", "scroll_step", 5)
                                onEdited: v => root.setWidgetOption("volume", "scroll_step", Math.round(v))
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show Percentage Readout"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display numeric volume percentage"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: root.getWidgetOption("volume", "show_percent", true) !== false; onToggled: root.setWidgetOption("volume", "show_percent", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show Mini Level Fill Pill"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display horizontal gradient volume bar"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: root.getWidgetOption("volume", "show_bar", true) !== false; onToggled: root.setWidgetOption("volume", "show_bar", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show Speaker Icon"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display speaker / mute icon"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: root.getWidgetOption("volume", "show_icon", true) !== false; onToggled: root.setWidgetOption("volume", "show_icon", checked) }
                            }
                        }

                        // ── LIVE WEATHER OPTIONS ───────────────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "weather"
                            Layout.fillWidth: true
                            spacing: 14

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 6
                                Text { text: "Temperature Unit"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                RowLayout {
                                    spacing: 8
                                    Repeater {
                                        model: [ { id: false, label: "Celsius (°C)" }, { id: true, label: "Fahrenheit (°F)" } ]
                                        Rectangle {
                                            required property var modelData
                                            height: 30; implicitWidth: unitText.implicitWidth + 22; radius: 8
                                            color: Boolean(root.getWidgetOption("weather", "unit_f", false)) === modelData.id ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                                            border.width: 1
                                            border.color: Boolean(root.getWidgetOption("weather", "unit_f", false)) === modelData.id ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                            Text { id: unitText; anchors.centerIn: parent; text: modelData.label; font.family: "Outfit"; font.pixelSize: 11; color: Boolean(root.getWidgetOption("weather", "unit_f", false)) === modelData.id ? Theme.accent : Theme.alpha(Theme.foreground, 0.80) }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setWidgetOption("weather", "unit_f", modelData.id) }
                                        }
                                    }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Always Show Condition Label"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Keep sky condition expanded without hovering"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: !!root.getWidgetOption("weather", "show_condition_always", false); onToggled: root.setWidgetOption("weather", "show_condition_always", checked) }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show Weather Icon"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display sun / moon / cloud icon"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: root.getWidgetOption("weather", "show_icon", true) !== false; onToggled: root.setWidgetOption("weather", "show_icon", checked) }
                            }
                        }

                        // ── DO NOT DISTURB (DND) OPTIONS ───────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "dnd"
                            Layout.fillWidth: true
                            spacing: 14

                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 6
                                Text { text: "Pill Label Mode"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground }
                                Flow {
                                    Layout.fillWidth: true; spacing: 8
                                    Repeater {
                                        model: [ { id: "full", label: "Full (DND ON / DND)" }, { id: "compact", label: "Compact (ON / OFF)" }, { id: "icon_only", label: "Icon Only" } ]
                                        Rectangle {
                                            required property var modelData
                                            height: 30; implicitWidth: dndText.implicitWidth + 20; radius: 8
                                            color: root.getWidgetOption("dnd", "label_mode", "full") === modelData.id ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                                            border.width: 1
                                            border.color: root.getWidgetOption("dnd", "label_mode", "full") === modelData.id ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                            Text { id: dndText; anchors.centerIn: parent; text: modelData.label; font.family: "Outfit"; font.pixelSize: 11; color: root.getWidgetOption("dnd", "label_mode", "full") === modelData.id ? Theme.accent : Theme.alpha(Theme.foreground, 0.80) }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setWidgetOption("dnd", "label_mode", modelData.id) }
                                        }
                                    }
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Show Bell Icon"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Display active/silenced bell icon"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: root.getWidgetOption("dnd", "show_icon", true) !== false; onToggled: root.setWidgetOption("dnd", "show_icon", checked) }
                            }
                        }

                        // ── PACKAGE UPDATES OPTIONS ────────────────────
                        ColumnLayout {
                            visible: root.selectedCustomizerWidget === "pkg_update"
                            Layout.fillWidth: true
                            spacing: 14

                            RowLayout {
                                Layout.fillWidth: true
                                Column { Layout.fillWidth: true; spacing: 2; Text { text: "Auto-Hide When 0 Updates"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.foreground } Text { text: "Hide indicator when zero pending packages exist"; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55) } }
                                CapsuleSwitch { checked: !!root.getWidgetOption("pkg_update", "hide_when_zero", false); onToggled: root.setWidgetOption("pkg_update", "hide_when_zero", checked) }
                            }
                        }

                        // ── NATIVE SYSTEM MODULE INFO ──────────────────
                        Rectangle {
                            visible: ["visualizer", "workspaces", "clock", "active_window", "battery", "network", "system_info", "media", "volume", "weather", "dnd", "pkg_update"].indexOf(root.selectedCustomizerWidget) === -1
                            Layout.fillWidth: true
                            height: 68
                            radius: 10
                            color: Theme.alpha(Theme.background, 0.50)
                            border.width: 1
                            border.color: Theme.alpha(Theme.accent, 0.22)
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 14
                                spacing: 12
                                Image { width: 20; height: 20; source: root.getWidgetSvg(root.selectedCustomizerWidget) }
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { text: "Native System Module"; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.DemiBold; color: Theme.foreground }
                                    Text { width: parent.width; text: "Uses Hyprland IPC, system tray, or background daemons automatically with zero manual setup needed."; font.family: "Outfit"; font.pixelSize: 11; color: Theme.alpha(Theme.foreground, 0.55); wrapMode: Text.WordWrap }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── ADD MODULE MODAL DIALOG ─────────────────────────────────────────────
    Rectangle {
        id: addDialog
        visible: root.showAddDialog
        anchors.fill: parent
        color: "#90000000"
        z: 99

        MouseArea { anchors.fill: parent; onClicked: root.showAddDialog = false }

        Rectangle {
            width: 530
            height: 600
            radius: 16
            color: Theme.alpha(Theme.surface, 0.98)
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.45)
            anchors.centerIn: parent

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Rectangle {
                        width: 36; height: 36; radius: 10
                        color: Theme.alpha(Theme.accent, 0.20)
                        border.width: 1; border.color: Theme.accent
                        Image { anchors.centerIn: parent; width: 18; height: 18; source: root.plusSvg }
                    }
                    Column {
                        Layout.fillWidth: true; spacing: 2
                        Text {
                            text: "Add Module to " + (root.addTargetZone === "start" ? "Start (Left)" : (root.addTargetZone === "center" ? "Center" : "End (Right)"))
                            color: Theme.foreground; font.family: "Outfit"; font.bold: true; font.pixelSize: 16
                        }
                        Text {
                            text: "Select from the 22-module catalog"
                            color: Theme.alpha(Theme.foreground, 0.60); font.family: "Outfit"; font.pixelSize: 11
                        }
                    }
                    Rectangle {
                        width: 28; height: 28; radius: 14
                        color: closeMouse.containsMouse ? Theme.alpha(Theme.error, 0.30) : Theme.alpha(Theme.background, 0.6)
                        border.width: 1; border.color: Theme.alpha(Theme.foreground, 0.12)
                        Text { anchors.centerIn: parent; text: "✕"; color: closeMouse.containsMouse ? Theme.error : Theme.muted; font.pixelSize: 12 }
                        MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.showAddDialog = false }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 38
                    radius: 10
                    color: Theme.alpha(Theme.background, 0.85)
                    border.width: 1
                    border.color: searchInput.activeFocus ? Theme.accent : Theme.alpha(Theme.accent, 0.25)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                        Image { width: 14; height: 14; source: root.searchSvg }
                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            text: root.addSearchQuery
                            color: Theme.foreground
                            font.family: "Outfit"; font.pixelSize: 12
                            clip: true; selectByMouse: true
                            onTextChanged: root.addSearchQuery = text
                            Text {
                                anchors.fill: parent
                                text: "Search modules by name or category..."
                                color: Theme.alpha(Theme.foreground, 0.35)
                                font.family: "Outfit"; font.pixelSize: 12
                                visible: !searchInput.text && !searchInput.activeFocus
                            }
                        }
                        Rectangle {
                            width: 20; height: 20; radius: 10; color: "transparent"
                            visible: root.addSearchQuery.length > 0
                            Text { anchors.centerIn: parent; text: "✕"; color: Theme.muted; font.pixelSize: 10 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.addSearchQuery = ""; searchInput.text = "" } }
                        }
                    }
                }

                Flickable {
                    Layout.fillWidth: true
                    height: 30
                    contentWidth: catRow.implicitWidth
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Row {
                        id: catRow
                        spacing: 6
                        Repeater {
                            model: root.categoryList
                            delegate: Rectangle {
                                required property string modelData
                                readonly property bool isSelected: root.addSelectedCategory === modelData
                                height: 28; implicitWidth: addCatText.implicitWidth + 18; radius: 14
                                color: isSelected ? Theme.alpha(Theme.accent, 0.16) : (catMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.08) : Theme.alpha(Theme.background, 0.45))
                                border.width: 1; border.color: isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                Text { id: addCatText; anchors.centerIn: parent; text: modelData; color: isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.78); font.family: "Outfit"; font.pixelSize: 11; font.weight: isSelected ? Font.DemiBold : Font.Normal }
                                MouseArea { id: catMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.addSelectedCategory = modelData }
                            }
                        }
                    }
                }

                ListView {
                    id: widgetListView
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: root.filteredWidgets

                    delegate: Rectangle {
                        id: widgetDelegate
                        required property var modelData
                        readonly property bool inThisZone: root.isWidgetInZone(modelData.id, root.addTargetZone)
                        readonly property string inOtherZone: root.getWidgetZone(modelData.id)

                        width: ListView.view.width
                        height: 54
                        radius: 12
                        color: itemMouse.containsMouse ? Theme.alpha(Theme.accent, 0.14) : Theme.alpha(Theme.background, 0.55)
                        border.width: 1
                        border.color: itemMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.08)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 12

                            Rectangle {
                                width: 34; height: 34; radius: 9
                                color: Theme.alpha(Theme.accent, 0.18)
                                border.width: 1; border.color: Theme.alpha(Theme.accent, 0.35)
                                Image { anchors.centerIn: parent; width: 17; height: 17; source: root.getWidgetSvg(modelData.id) }
                            }
                            Column {
                                Layout.fillWidth: true; spacing: 2
                                Text { text: modelData.name; color: Theme.foreground; font.family: "Outfit"; font.bold: true; font.pixelSize: 12 }
                                Text { width: parent.width; text: modelData.desc; color: Theme.alpha(Theme.foreground, 0.58); font.family: "Outfit"; font.pixelSize: 10; elide: Text.ElideRight }
                            }
                            Rectangle {
                                visible: widgetDelegate.inThisZone || widgetDelegate.inOtherZone.length > 0
                                Layout.preferredHeight: 22; implicitWidth: statusTxt.implicitWidth + 12; radius: 6
                                color: widgetDelegate.inThisZone ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.surface, 0.50)
                                border.width: 1; border.color: widgetDelegate.inThisZone ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                Text { id: statusTxt; anchors.centerIn: parent; text: widgetDelegate.inThisZone ? "In Zone" : widgetDelegate.inOtherZone; color: widgetDelegate.inThisZone ? Theme.accent : Theme.alpha(Theme.foreground, 0.60); font.family: "Outfit"; font.pixelSize: 9; font.bold: true }
                            }
                            Rectangle {
                                Layout.preferredWidth: 58; Layout.preferredHeight: 28; radius: 8
                                color: btnMouse.containsMouse ? Theme.alpha(Theme.accent, 0.28) : Theme.alpha(Theme.accent, 0.16)
                                border.width: 1; border.color: Theme.accent
                                Text { anchors.centerIn: parent; text: "+ Add"; color: Theme.accent; font.family: "Outfit"; font.bold: true; font.pixelSize: 11 }
                                MouseArea { id: btnMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.addWidget(root.addTargetZone, modelData.id) }
                            }
                        }

                        MouseArea { id: itemMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; z: -1; onClicked: root.addWidget(root.addTargetZone, modelData.id) }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text { Layout.fillWidth: true; text: widgetListView.count + " modules available"; color: Theme.alpha(Theme.foreground, 0.42); font.family: "Outfit"; font.pixelSize: 10 }
                    Text { text: "Hyprconf v1.0.3"; color: Theme.alpha(Theme.accent, 0.55); font.family: "Outfit"; font.pixelSize: 10 }
                }
            }
        }
    }
}
