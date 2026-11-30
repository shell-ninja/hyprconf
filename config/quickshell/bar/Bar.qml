import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "."
import "./island_mod" as IslandMod

PanelWindow {
    id: bar

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    // ── Theme tokens (Hyprconf dynamic Obsidian Glassmorphism) ─────
    property color surface: Theme.alpha(Theme.background, bar.barOpacity)
    property color pillColor: Theme.alpha(Theme.background, bar.barOpacity)
    property color pillDark: Theme.accent
    property color pillBorder: Theme.alpha(Theme.accent, 0.40)
    property color fg: Theme.foreground
    property color fgDark: Theme.accent
    property color fgMuted: Theme.alpha(Theme.foreground, 0.60)
    property color accent: Theme.accent
    property color onPrimary: Theme.on_primary

    // ── Bar Geometry & Customization Properties (read from bar.json) ──
    property int barH: 36
    property int marginTop: 6
    property int marginLeft: 10
    property int marginRight: 10
    property int padding: 6
    property int widgetSpacing: 8
    property int capsuleRadius: 12
    property int capsulePadding: 8
    property string capsuleStyle: "islands"        // "islands" | "glass"
    property string trailStyle: "matrix"          // "matrix" | "thunder" | "none"
    readonly property real barOpacity: Theme.hyprOpacity
    property bool _screenFrameConfigured: false
    property bool enableScreenFrame: false
    readonly property bool hasScreenFrame: bar._screenFrameConfigured ? bar.enableScreenFrame : (bar.capsuleStyle === "glass")
    property bool hidePkgWhenEmpty: false
    property int frameThickness: 8
    property int frameCornerRadius: 14
    property string workspaceStyle: "kanji"
    property bool dndActive: false
    property var wsTooltipItem: null

    readonly property int totalBarHeight: barH + marginTop + 4

    // ── Zone Layout Arrays (Dynamic elements) ───────────────────────
    property var startWidgets: ["workspaces", "tray", "weather"]
    property var centerWidgets: ["power_profile", "media", "clock", "notification"]
    property var endWidgets: ["pkg_update", "quick_toggles", "system_info", "volume"]
    property var widgetSettings: ({})

    // Laptop battery auto-detection (one-shot at startup + reactive mock watcher)
    property bool hasLaptopBattery: false
    property bool hasMockBattery: false

    FileView {
        id: barMockBatView1
        path: bar.homeDir + "/.local/share/hyprconf/.cache/mock_battery.json"
        watchChanges: true
        onLoaded: {
            try {
                var txt = text().trim()
                if (txt) {
                    var d = JSON.parse(txt)
                    if (d && d.has_battery !== undefined) bar.hasMockBattery = Boolean(d.has_battery)
                } else {
                    bar.hasMockBattery = false
                }
            } catch(e) {}
        }
        onLoadFailed: bar.hasMockBattery = false
        onFileChanged: reload()
    }

    FileView {
        id: barMockBatView2
        path: bar.homeDir + "/.hyprconf/hypr/.cache/mock_battery.json"
        watchChanges: true
        onLoaded: {
            if (barMockBatView1.loaded) return
            try {
                var txt = text().trim()
                if (txt) {
                    var d = JSON.parse(txt)
                    if (d && d.has_battery !== undefined) bar.hasMockBattery = Boolean(d.has_battery)
                } else {
                    bar.hasMockBattery = false
                }
            } catch(e) {}
        }
        onLoadFailed: { if (!barMockBatView1.loaded) bar.hasMockBattery = false }
        onFileChanged: reload()
    }

    Process {
        id: barLaptopDetectProc
        command: ["python3", bar.homeDir + "/.hyprconf/hypr/scripts/py/island-battery.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    if (text && text.trim().length > 0) {
                        var d = JSON.parse(text.trim())
                        bar.hasLaptopBattery = Boolean(d.has_battery || d.is_laptop)
                    }
                } catch(e) {}
            }
        }
    }

    readonly property var effectiveEndWidgets: {
        var list = (bar.endWidgets && Array.isArray(bar.endWidgets)) ? bar.endWidgets.slice(0) : []
        var hasExplicit = (bar.startWidgets && bar.startWidgets.indexOf("battery") !== -1) ||
                          (bar.centerWidgets && bar.centerWidgets.indexOf("battery") !== -1) ||
                          (list.indexOf("battery") !== -1)
        var disabledByUser = Boolean(bar.widgetSettings && bar.widgetSettings.battery && bar.widgetSettings.battery.enabled === false)
        if (!hasExplicit && !disabledByUser && (bar.hasLaptopBattery || bar.hasMockBattery)) {
            var pIdx = list.indexOf("power")
            if (pIdx !== -1) list.splice(pIdx, 0, "battery")
            else list.push("battery")
        }
        return list
    }

    // ── Triggers (registered dynamically by BarWidgetLoader instances) ──
    property var launcherTrigger: null
    property var trayTrigger: null
    property var weatherTrigger: null
    property var perfTrigger: null
    property var clockTrigger: null
    property var notifTrigger: null
    property var togglesTrigger: null
    property var monitorTrigger: null
    property var volumeTrigger: null
    property var powerTrigger: null
    property var pkgTrigger: null
    property var mediaTrigger: null
    property var bluetoothTrigger: null
    property var recorderTrigger: null
    property bool recorderActive: false
    property string recorderBackend: "none"
    property string recorderFile: ""
    property bool recorderAudio: true

    // ── State ───────────────────────────────────────────────────────
    property bool caffeine: false
    property bool nightLight: false
    property bool gameModeActive: false
    property int systemMode: 0                    // 0 normal, 1 game, 2 presentation/class
    property int profile: 1                       // 0 performance, 1 balanced, 2 saver
    property real cpuUsage: 0
    property var cpuCores: [0, 0, 0, 0, 0, 0, 0, 0]
    property var cpuHistory: [10, 14, 12, 18, 15, 20, 16, 22, 18, 15, 12, 14, 16, 18, 22, 25, 20, 18, 15, 14, 12, 16, 18, 20]
    property real cpuTemp: 40.0
    property var gpuStats: null
    property real memUsedGiB: 0
    property real memTotalGiB: 0
    property real memPercent: 35.0
    property real diskUsedGiB: 0
    property real diskTotalGiB: 0
    property real diskPercent: 40.0
    property var topProcs: []
    property int pkgCount: 0
    readonly property int activeWs: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1

    // ── Notifications State ─────────────────────────────────────────
    property var notificationList: []
    property int notifCount: 0
    property bool autoDndFullscreen: true
    readonly property string notifHistoryPath: bar.homeDir + "/.local/share/hyprconf/.cache/notif_history.json"
    property bool _notifHistoryLoaded: false

    FileView {
        id: notifHistoryReader
        path: bar.notifHistoryPath
        onLoaded: {
            if (bar._notifHistoryLoaded) return
            bar._notifHistoryLoaded = true
            try {
                var arr = JSON.parse(text().trim())
                if (Array.isArray(arr) && bar.notificationList.length === 0) {
                    bar.notificationList = arr.slice(0, 40)
                    bar.notifCount = bar.notificationList.length
                }
            } catch (e) {}
        }
        onLoadFailed: bar._notifHistoryLoaded = true
    }

    function saveNotifHistory() {
        var compact = []
        for (var i = 0; i < Math.min(40, bar.notificationList.length); i++) {
            var it = bar.notificationList[i]
            if (!it) continue
            compact.push({
                id: it.id,
                appName: it.appName || "Notification",
                summary: it.summary || "",
                body: it.body || "",
                appIcon: it.appIcon || "",
                time: it.time || ""
            })
        }
        var py = "import os, sys\np = sys.argv[1]\nos.makedirs(os.path.dirname(p), exist_ok=True)\nwith open(p, 'w', encoding='utf-8') as f: f.write(sys.argv[2])"
        Quickshell.execDetached(["python3", "-c", py, bar.notifHistoryPath, JSON.stringify(compact)])
    }

    // ── Dynamic Weather State (hyprconf cache) ─────────────────────
    property string weatherTemp: "24"
    property string weatherCond: "Clear sky"
    property string weatherCategory: "sunny"
    property string weatherCode: "0"
    property string weatherFeels: "24"
    property string weatherHumidity: "48"
    property string weatherWind: "6 km/h SW"
    property string weatherPressure: "1027 hPa"
    property string weatherUv: "4"
    property string weatherIconName: "moon"
    property string weatherCity: "Local"
    property string weatherCountry: ""
    property bool weatherIsDay: true
    property var weatherForecast: []

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    readonly property var source: Pipewire.defaultAudioSource
    readonly property real micVolume: source && source.audio ? source.audio.volume : 0
    readonly property bool micMuted: source && source.audio ? source.audio.muted : false

    property var netTrigger: null
    readonly property bool isNetOpen: netPop.shown
    property var netProcesses: []
    property string netDownStr: "0 KB/s"
    property string netUpStr: "0 KB/s"

    property bool _readyAudioOsd: false
    Timer {
        interval: 1600
        running: true
        repeat: false
        onTriggered: bar._readyAudioOsd = true
    }

    onVolumeChanged: {
        if (!_readyAudioOsd) return
        var pct = Math.round(bar.volume * 100)
        osd.show("volume", pct.toString(), bar.muted ? "Muted" : (pct + "%"), bar.muted ? "volume-mute" : "volume", "")
    }

    onMutedChanged: {
        if (!_readyAudioOsd) return
        var pct = Math.round(bar.volume * 100)
        osd.show("volume", pct.toString(), bar.muted ? "Muted" : (pct + "%"), bar.muted ? "volume-mute" : "volume", "")
    }

    readonly property var player: {
        const l = Mpris.players.values
        return l && l.length > 0 ? l[0] : null
    }

    readonly property bool trayPopShown: trayPop.shown
    readonly property bool bluetoothPopShown: bluetoothPop.shown
    readonly property bool wifiPopShown: wifiPop.shown

    // ── CONFIGURATION LOADER ─────────────────────────────────────────
    function parseBarConfig(rawText) {
        if (!rawText || rawText.trim().length === 0) return
        try {
            var cfg = JSON.parse(rawText.trim())
            if (cfg.top_panel !== undefined && cfg.top_panel === "island") {
                Qt.quit()
                return
            }
            if (cfg.height !== undefined && !isNaN(parseInt(cfg.height, 10))) bar.barH = parseInt(cfg.height, 10)
            if (cfg.margin_top !== undefined && !isNaN(parseInt(cfg.margin_top, 10))) bar.marginTop = parseInt(cfg.margin_top, 10)
            if (cfg.margin_left !== undefined && !isNaN(parseInt(cfg.margin_left, 10))) bar.marginLeft = parseInt(cfg.margin_left, 10)
            if (cfg.margin_right !== undefined && !isNaN(parseInt(cfg.margin_right, 10))) bar.marginRight = parseInt(cfg.margin_right, 10)
            if (cfg.padding !== undefined && !isNaN(parseInt(cfg.padding, 10))) bar.padding = parseInt(cfg.padding, 10)
            if (cfg.widget_spacing !== undefined && !isNaN(parseInt(cfg.widget_spacing, 10))) bar.widgetSpacing = parseInt(cfg.widget_spacing, 10)
            if (cfg.capsule_radius !== undefined && !isNaN(parseInt(cfg.capsule_radius, 10))) bar.capsuleRadius = parseInt(cfg.capsule_radius, 10)
            if (cfg.capsule_padding !== undefined && !isNaN(parseInt(cfg.capsule_padding, 10))) bar.capsulePadding = parseInt(cfg.capsule_padding, 10)
            if (cfg.capsule_style !== undefined) bar.capsuleStyle = cfg.capsule_style
            if (cfg.trail_style !== undefined) bar.trailStyle = cfg.trail_style
            if (cfg.workspace_style !== undefined) bar.workspaceStyle = cfg.workspace_style
            if (cfg.screen_frame !== undefined) {
                bar._screenFrameConfigured = true
                bar.enableScreenFrame = !!cfg.screen_frame
            }
            if (cfg.hide_pkg_empty !== undefined) bar.hidePkgWhenEmpty = !!cfg.hide_pkg_empty
            if (cfg.auto_dnd_fullscreen !== undefined) bar.autoDndFullscreen = !!cfg.auto_dnd_fullscreen
            if (cfg.frame_thickness !== undefined && !isNaN(parseInt(cfg.frame_thickness, 10))) bar.frameThickness = parseInt(cfg.frame_thickness, 10)
            if (cfg.frame_corner_radius !== undefined && !isNaN(parseInt(cfg.frame_corner_radius, 10))) bar.frameCornerRadius = parseInt(cfg.frame_corner_radius, 10)

            if (cfg.start && Array.isArray(cfg.start)) bar.startWidgets = cfg.start
            if (cfg.center && Array.isArray(cfg.center)) bar.centerWidgets = cfg.center
            if (cfg.end && Array.isArray(cfg.end)) bar.endWidgets = cfg.end
            if (cfg.widget_settings && typeof cfg.widget_settings === "object") {
                bar.widgetSettings = cfg.widget_settings
            }
        } catch(e) {
            console.log("[Bar] Error parsing bar.json:", e)
        }
    }

    Process {
        id: configReader
        command: ["sh", "-c", "cat \"$1/.local/share/hyprconf/bar.json\" 2>/dev/null || cat \"$1/.hyprconf/quickshell/bar/config.json\" 2>/dev/null || echo '{}'", "_", bar.homeDir]
        running: true
        stdout: StdioCollector {
            onStreamFinished: bar.parseBarConfig(text)
        }
    }

    IpcHandler {
        target: "bar"
        function quit() {
            Qt.quit()
        }
        function reloadConfig() {
            configReader.running = true
        }
        function toggleLauncher() {
            bar.toggleLauncher()
        }
        function openLauncher() {
            bar.closeAllPopups(launcherPop)
            launcherPop.shown = true
        }
        function closeLauncher() {
            launcherPop.shown = false
        }
        function toggleClipboard() {
            bar.toggleClipboard()
        }
        function clearClipboard() {
            bar.clearClipboardHistory()
        }
        function openClipboard() {
            clipProc.running = true
            togglesPop.shown = true
        }
        function closeClipboard() {
            togglesPop.shown = false
        }
        function clearNotifications() {
            bar.clearNotifications()
        }
        function togglePower() {
            bar.togglePower()
        }
        function openPower() {
            bar.openPower()
        }
        function closePower() {
            bar.closePower()
        }
        function toggleWeather() {
            bar.toggleWeather()
        }
        function toggleClock() {
            bar.toggleClock()
        }
        function toggleVolume() {
            bar.toggleVolume()
        }
        function toggleAudioDevices() {
            bar.showDeviceSwitcher = !bar.showDeviceSwitcher
            if (bar.showDeviceSwitcher) audioDevicesProc.running = true
        }
        function toggleNetwork() {
            bar.toggleNetwork()
        }
        function toggleWifi() {
            bar.toggleWifi()
        }
        function openWifi() {
            bar.toggleWifi()
        }
        function toggleBluetooth() {
            bar.toggleBluetooth()
        }
        function openBluetooth() {
            bar.toggleBluetooth()
        }
        function toggleMonitor() {
            bar.toggleMonitor()
        }
        function toggleNotif() {
            bar.toggleNotif()
        }
        function toggleTray() {
            bar.toggleTray()
        }
        function togglePkg() {
            bar.togglePkg()
        }
        function toggleMediaDownloader() {
            bar.toggleMediaDownloader()
        }
        function toggleRecorder() {
            bar.toggleRecorder()
        }
        function stopRecording() {
            Quickshell.execDetached(["bash", bar.homeDir + "/.hyprconf/hypr/scripts/sh/screenrecord.sh", "--stop"])
        }
        function cycleSystemMode() {
            bar.cycleSystemMode()
        }
        function toggleGameMode() {
            bar.cycleSystemMode()
        }
        function showOsd(type: string, value: string, label: string, icon: string, subLabel: string) {
            if (type === "system_mode" || type === "mode") {
                var m = parseInt(value)
                if (!isNaN(m)) {
                    bar.systemMode = m
                    bar.gameModeActive = (m === 1)
                }
            } else if (type === "nightlight") {
                bar.nightLight = (value === "1")
            } else if (type === "caffeine") {
                bar.caffeine = (value === "1")
            } else if (type === "dnd") {
                bar.dndActive = (value === "1")
            }
            osd.show(type, value, label, icon, subLabel)
        }
        function hideOsd() {
            osd.close(true)
        }
        function closeOsd() {
            osd.close(true)
        }
    }

    // ── Window setup ────────────────────────────────────────────────
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore           // Space reserved by Reserve window in shell.qml
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "hyprconf-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    // Input only on the top bar capsules, active OSD/toast, and open popups; the rest is transparent click-through.
    mask: Region {
        regions: [
            Region { item: (bar.capsuleStyle === "islands") ? null : topStrip },
            Region { item: (bar.capsuleStyle === "islands") ? startIsland : null },
            Region { item: (bar.capsuleStyle === "islands") ? centerIsland : null },
            Region { item: (bar.capsuleStyle === "islands") ? endIsland : null },
            Region { item: osd.shown ? osd : null },
            Region { item: notifToast.shown ? notifToast : null },
            Region { item: (bar.rightPowerMenuShown || togglesPop.shown || launcherPop.shown || pkgPop.shown || mediaPop.shown || bluetoothPop.shown || wifiPop.shown || recorderPop.shown) ? popupDismissArea : null },
            Region { item: (bar.wsTooltipItem && bar.wsTooltipItem.visible) ? bar.wsTooltipItem : null },
            Region { item: launcherPop.shown ? launcherPop : null },
            Region { item: trayPop.shown ? trayPop : null },
            Region { item: weatherPop.shown ? weatherPop : null },
            Region { item: perfPop.shown ? perfPop : null },
            Region { item: clockPop.shown ? clockPop : null },
            Region { item: notifPop.shown ? notifPop : null },
            Region { item: togglesPop.shown ? togglesPop : null },
            Region { item: monitorPop.shown ? monitorPop : null },
            Region { item: volumePop.shown ? volumePop : null },
            Region { item: netPop.shown ? netPop : null },
            Region { item: bluetoothPop.shown ? bluetoothPop : null },
            Region { item: wifiPop.shown ? wifiPop : null },
            Region { item: recorderPop.shown ? recorderPop : null },
            Region { item: mediaPop.shown ? mediaPop : null },
            Region { item: bar.rightPowerMenuShown ? rightPowerMenu : null },
            Region { item: pkgPop.shown ? pkgPop : null }
        ]
    }

    // ── Services & Background Monitors ──────────────────────────────
    SystemClock { id: clock; precision: SystemClock.Minutes }
    IdleInhibitor { window: bar; enabled: bar.caffeine }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

    // Ensure clipboard history daemon is active
    Process {
        id: clipDaemonStarter
        command: ["sh", "-c", "pgrep -f 'cliphist store' >/dev/null || (nohup wl-paste --watch cliphist store </dev/null &>/dev/null & nohup wl-paste --type image --watch cliphist store </dev/null &>/dev/null &)"]
        running: true
    }

    ListModel { id: clipModel }

    // Audio Devices (Output Sinks & Input Sources) via audio-devices.py
    property var audioSinks: []
    property var audioSources: []
    property bool showDeviceSwitcher: false

    // Per-App Audio Streams Matrix via audio-streams.py
    property var audioStreams: []

    Process {
        id: audioStreamsProc
        command: ["python3", bar.homeDir + "/.hyprconf/hypr/scripts/py/audio-streams.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        var d = JSON.parse(text.trim())
                        bar.audioStreams = d.streams || []
                    } catch(e) {}
                }
            }
        }
    }

    Process {
        id: audioDevicesProc
        command: ["python3", bar.homeDir + "/.hyprconf/hypr/scripts/py/audio-devices.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        var d = JSON.parse(text.trim())
                        bar.audioSinks = d.sinks || []
                        bar.audioSources = d.sources || []
                    } catch(e) {}
                }
            }
        }
    }

    NotificationServer {
        id: notifServer
        keepOnReload: false
        actionsSupported: true
        imageSupported: true

        onNotification: function(notif) {
            if (notif.lastGeneration) return
            notif.tracked = true
            bar.handleIncomingNotification(notif)
        }
    }

    // Power Profile Reader (0: performance, 1: balanced, 2: power-saver)
    Process {
        id: powerProfileReader
        command: ["powerprofilesctl", "get"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim().length === 0) return
                var mode = text.trim().toLowerCase()
                if (mode === "performance") bar.profile = 0
                else if (mode === "power-saver") bar.profile = 2
                else bar.profile = 1
            }
        }
    }
    Timer {
        id: profileRefreshTimer
        interval: 350
        repeat: false
        onTriggered: if (!powerProfileReader.running) powerProfileReader.running = true
    }
    Timer {
        interval: 8000
        running: true
        repeat: true
        onTriggered: if (!powerProfileReader.running) powerProfileReader.running = true
    }

    // Clipboard item count reader
    property int clipCount: 0
    Process {
        id: clipCountProc
        command: ["sh", "-c", "cliphist list | wc -l"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    var c = parseInt(text.trim(), 10)
                    if (!isNaN(c)) bar.clipCount = c
                }
            }
        }
    }
    FileView {
        id: clipDbWatcher
        path: bar.homeDir + "/.cache/cliphist/db"
        watchChanges: true
        onFileChanged: if (!clipCountProc.running) clipCountProc.running = true
    }
    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: if (!clipCountProc.running) clipCountProc.running = true
    }

    // Game & System Mode State Watcher (FileView + initial fallback)
    function applyModeState(raw) {
        if (!raw) return
        var m = parseInt(raw.trim(), 10)
        if (!isNaN(m)) {
            bar.systemMode = m
            bar.gameModeActive = (m === 1)
        }
    }

    FileView {
        id: systemModeFile
        path: bar.homeDir + "/.local/share/hyprconf/.cache/system_mode.state"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: bar.applyModeState(text())
    }

    Process {
        id: gameModeChecker
        command: ["sh", "-c", "cat \"$1/.local/share/hyprconf/.cache/system_mode.state\" 2>/dev/null || cat \"$1/.local/share/hyprconf/.cache/gamemode.state\" 2>/dev/null || echo '0'", "_", bar.homeDir]
        running: true
        stdout: StdioCollector {
            onStreamFinished: bar.applyModeState(text)
        }
    }

    // DND State Watcher
    FileView {
        id: dndStateFile
        path: bar.homeDir + "/.hyprconf/hypr/.cache/dnd_state.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            var txt = text()
            if (!txt || txt.trim().length === 0) return
            try { bar.dndActive = !!JSON.parse(txt.trim()).dnd } catch(e) {}
        }
    }

    // Night Light & Caffeine State Watchers
    Process {
        id: barNightLightWatcher
        command: [bar.homeDir + "/.hyprconf/hypr/scripts/sh/hyprsunset-manager.sh", "get"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    var m = text.trim()
                    bar.nightLight = (m === "on" || m === "scheduled" || m === "auto" || m === "manual")
                }
            }
        }
    }
    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: if (!barNightLightWatcher.running) barNightLightWatcher.running = true
    }

    Process {
        id: barCaffeineWatcher
        command: [bar.homeDir + "/.hyprconf/hypr/scripts/sh/caffeine-manager.sh", "get"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    bar.caffeine = (text.trim() === "on")
                }
            }
        }
    }
    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: if (!barCaffeineWatcher.running) barCaffeineWatcher.running = true
    }

    // System stats (CPU / RAM / Disk) via sys-monitor.py
    Process {
        id: statProc
        command: ["python3", bar.homeDir + "/.hyprconf/hypr/scripts/py/sys-monitor.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim().length === 0) return
                try {
                    var data = JSON.parse(text.trim())
                    bar.cpuUsage = data.total_cpu || 0
                    if (data.cores && Array.isArray(data.cores)) bar.cpuCores = data.cores
                    if (data.cpu_temp !== undefined) bar.cpuTemp = data.cpu_temp
                    if (data.gpu !== undefined) bar.gpuStats = data.gpu
                    if (data.mem_used_gib !== undefined) bar.memUsedGiB = data.mem_used_gib
                    if (data.mem_total_gib !== undefined) bar.memTotalGiB = data.mem_total_gib
                    if (data.mem_percent !== undefined) bar.memPercent = data.mem_percent
                    if (data.disk_used_gib !== undefined) bar.diskUsedGiB = data.disk_used_gib
                    if (data.disk_total_gib !== undefined) bar.diskTotalGiB = data.disk_total_gib
                    if (data.disk_percent !== undefined) bar.diskPercent = data.disk_percent
                    if (data.top_procs !== undefined) bar.topProcs = data.top_procs

                    // Append to CPU history sparkline array (max 28 entries)
                    var h = bar.cpuHistory.slice()
                    h.push(data.total_cpu)
                    if (h.length > 28) h.shift()
                    bar.cpuHistory = h
                } catch(e) {}
            }
        }
    }
    Timer {
        interval: (monitorPop && monitorPop.shown) ? 1200 : 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!statProc.running) statProc.running = true
    }

    // Package updates checker
    Process {
        id: pkgProc
        command: ["python3", bar.homeDir + "/.hyprconf/hypr/scripts/py/pkg-check.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(text)
                    if (d && d.total !== undefined) bar.pkgCount = d.total
                    else if (d && d.count !== undefined) bar.pkgCount = d.count
                } catch(e) {}
            }
        }
    }
    Timer {
        interval: 180000 // 3 minutes
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: pkgProc.running = true
    }

    // Clipboard fetcher
    Process {
        id: clipProc
        command: ["sh", "-c", "cliphist list | head -n 12"]
        stdout: StdioCollector {
            onStreamFinished: {
                clipModel.clear()
                const lines = text.split("\n")
                for (const line of lines) {
                    const tab = line.indexOf("\t")
                    if (tab < 1) continue
                    const cid = parseInt(line.slice(0, tab), 10)
                    if (isNaN(cid)) continue
                    clipModel.append({ cid: cid, preview: line.slice(tab + 1) })
                }
            }
        }
    }

    // Weather reader
    Process {
        id: weatherProc
        command: [
            "python3", "-c",
            "import json, os; " +
            "p1 = os.path.expanduser('~/.local/share/hyprconf/.cache/weather.json'); " +
            "p2 = os.path.expanduser('~/.hyprconf/hypr/.cache/weather_cache.json'); " +
            "p = p1 if os.path.exists(p1) else (p2 if os.path.exists(p2) else None); " +
            "print(open(p).read() if p else '{}')"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text)
                    if (data.temp_C !== undefined && data.temp_C !== null) {
                        bar.weatherTemp = data.temp_C.toString()
                        if (data.condition) bar.weatherCond = data.condition.trim()
                        if (data.feels_like_C !== undefined && data.feels_like_C !== null) bar.weatherFeels = data.feels_like_C.toString()
                    } else if (data.current) {
                        if (data.current.temp !== undefined) bar.weatherTemp = Math.round(data.current.temp).toString()
                        if (data.current.condition) bar.weatherCond = data.current.condition.trim()
                        if (data.current.feels_like !== undefined) bar.weatherFeels = Math.round(data.current.feels_like).toString()
                    }
                    if (data.city) bar.weatherCity = data.city
                    if (data.country) bar.weatherCountry = data.country
                    if (data.humidity !== undefined && data.humidity !== null) bar.weatherHumidity = data.humidity.toString()
                    if (data.wind_speed !== undefined && data.wind_speed !== null) bar.weatherWind = data.wind_speed + " km/h " + (data.wind_dir || "")
                    if (data.pressure !== undefined && data.pressure !== null) bar.weatherPressure = data.pressure + " hPa"
                    if (data.uv_index !== undefined && data.uv_index !== null) bar.weatherUv = data.uv_index.toString()
                    if (data.weather_category) bar.weatherCategory = data.weather_category
                    if (data.weather_code !== undefined && data.weather_code !== null) bar.weatherCode = data.weather_code.toString()
                    if (data.is_day !== undefined) bar.weatherIsDay = !!data.is_day
                    if (data.forecast_7days && Array.isArray(data.forecast_7days)) {
                        bar.weatherForecast = data.forecast_7days.slice(0, 4)
                    }

                    var c = bar.weatherCond.toLowerCase()
                    if (c.indexOf("thunder") !== -1 || c.indexOf("storm") !== -1) {
                        bar.weatherIconName = "thunder"
                    } else if (c.indexOf("rain") !== -1 || c.indexOf("drizzle") !== -1 || c.indexOf("shower") !== -1) {
                        bar.weatherIconName = "rain"
                    } else if (c.indexOf("snow") !== -1) {
                        bar.weatherIconName = "snow"
                    } else if (c.indexOf("partly") !== -1 || c.indexOf("mainly clear") !== -1) {
                        bar.weatherIconName = bar.weatherIsDay ? "cloudSun" : "cloud"
                    } else if (c.indexOf("cloud") !== -1 || c.indexOf("overcast") !== -1 || c.indexOf("fog") !== -1) {
                        bar.weatherIconName = "cloud"
                    } else if (c.indexOf("sun") !== -1 || c.indexOf("clear") !== -1) {
                        bar.weatherIconName = bar.weatherIsDay ? "sun" : "moon"
                    } else {
                        bar.weatherIconName = bar.weatherIsDay ? "sun" : "moon"
                    }
                } catch(e) {}
            }
        }
    }
    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: weatherProc.running = true
    }

    property int _weatherBootRetries: 0
    Process {
        id: barWeatherFetcher
        command: ["python3", bar.homeDir + "/.hyprconf/hypr/scripts/py/weather.py", "--json"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var txt = text ? text.trim() : ""
                    if (!txt) return
                    var d = JSON.parse(txt)
                    if (d.offline === true && d.configured && bar._weatherBootRetries < 12) {
                        bar._weatherBootRetries += 1
                        barWeatherRetryTimer.restart()
                    } else if (d.offline === false) {
                        bar._weatherBootRetries = 0
                    }
                    if (!weatherProc.running) weatherProc.running = true
                } catch(e) {}
            }
        }
    }

    Timer {
        id: barWeatherRetryTimer
        interval: 5000
        repeat: false
        onTriggered: {
            if (!barWeatherFetcher.running) barWeatherFetcher.running = true
        }
    }

    Timer {
        interval: 900000
        running: true
        repeat: true
        onTriggered: {
            if (!barWeatherFetcher.running) barWeatherFetcher.running = true
        }
    }

    // ── Caps Lock Hardware Watcher (discover sysfs path once, read via FileView without forking) ──
    property int _lastCapsState: -1
    property string _capsPath: ""
    Process {
        id: capsPathFinder
        command: ["sh", "-c", "ls /sys/class/leds/*caps*/brightness 2>/dev/null | head -n 1"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    bar._capsPath = text.trim()
                }
            }
        }
    }
    FileView {
        id: capsFile
        path: bar._capsPath
        onLoaded: {
            var raw = text()
            if (!raw || raw.trim().length === 0) return
            var val = parseInt(raw.trim(), 10)
            if (isNaN(val)) return
            if (bar._lastCapsState !== -1 && bar._lastCapsState !== val) {
                var on = val > 0
                osd.show("capslock", val.toString(), on ? "Caps Lock ON" : "Caps Lock OFF", "lock", on ? "Uppercase Typing Active" : "Standard Lowercase Active")
            }
            bar._lastCapsState = val
        }
    }
    Timer {
        interval: 350
        running: bar._capsPath.length > 0
        repeat: true
        onTriggered: capsFile.reload()
    }

    // ── Notifications Helper Handlers ────────────────────────────────
    function handleIncomingNotification(notif) {
        if (!notif) return
        var notifId = (notif.id !== undefined && notif.id !== null) ? notif.id : Date.now()
        var item = {
            id: notifId,
            appName: notif.appName || "Notification",
            summary: notif.summary || "New Notification",
            body: notif.body || "",
            appIcon: notif.appIcon || "",
            time: Qt.formatTime(new Date(), "hh:mm"),
            rawNotif: notif
        }
        var filtered = []
        for (var i = 0; i < bar.notificationList.length; i++) {
            if (bar.notificationList[i].id !== notifId) filtered.push(bar.notificationList[i])
        }
        bar.notificationList = [item].concat(filtered.slice(0, 49))
        bar.notifCount = bar.notificationList.length
        bar.saveNotifHistory()

        var inFullscreen = false
        try {
            inFullscreen = Boolean(Hyprland.activeToplevel && Hyprland.activeToplevel.fullscreen)
        } catch (e) {}
        var suppressToast = bar.dndActive || (bar.autoDndFullscreen && (inFullscreen || bar.gameModeActive || bar.recorderActive))
        if (!suppressToast) {
            notifToast.show(item)
        }
    }

    function clearNotifications() {
        for (var i = 0; i < bar.notificationList.length; i++) {
            var item = bar.notificationList[i]
            if (item && item.rawNotif && typeof item.rawNotif.dismiss === "function") {
                try { item.rawNotif.dismiss() } catch(e) {}
            }
        }
        bar.notificationList = []
        bar.notifCount = 0
        bar.saveNotifHistory()
    }

    function dismissNotification(id) {
        var copy = []
        for (var i = 0; i < bar.notificationList.length; i++) {
            var item = bar.notificationList[i]
            if (item.id === id) {
                if (item.rawNotif && typeof item.rawNotif.dismiss === "function") {
                    try { item.rawNotif.dismiss() } catch(e) {}
                }
            } else {
                copy.push(item)
            }
        }
        bar.notificationList = copy
        bar.notifCount = bar.notificationList.length
        bar.saveNotifHistory()
    }

    function clearClipboardHistory() {
        Quickshell.execDetached(["sh", "-c", "cliphist wipe"])
        clipModel.clear()
        bar.clipCount = 0
    }

    // ── Methods & Action Handlers ────────────────────────────────────
    function closeAllPopups(exceptPop) {
        var pops = [launcherPop, trayPop, weatherPop, perfPop, clockPop, notifPop, pkgPop, togglesPop, monitorPop, volumePop, netPop, mediaPop, bluetoothPop, wifiPop, recorderPop]
        for (var i = 0; i < pops.length; i++) {
            if (pops[i] && pops[i] !== exceptPop && pops[i].shown) {
                pops[i].close()
            }
        }
        if (exceptPop !== rightPowerMenu && typeof rightPowerMenu !== "undefined" && rightPowerMenu && rightPowerMenu.shown) {
            rightPowerMenu.closeMenu()
        }
    }

    function toggleTray() {
        var next = !trayPop.shown
        if (next) closeAllPopups(trayPop)
        trayPop.shown = next
    }
    function toggleLauncher() {
        var next = !launcherPop.shown
        if (next) closeAllPopups(launcherPop)
        launcherPop.shown = next
    }
    function toggleWeather() {
        var next = !weatherPop.shown
        if (next) closeAllPopups(weatherPop)
        weatherPop.shown = next
    }
    function toggleClock() {
        var next = !clockPop.shown
        if (next) closeAllPopups(clockPop)
        clockPop.shown = next
    }
    function toggleNotif() {
        var next = !notifPop.shown
        if (next) closeAllPopups(notifPop)
        notifPop.shown = next
    }
    function toggleToggles() {
        var next = !togglesPop.shown
        if (next) closeAllPopups(togglesPop)
        togglesPop.shown = next
    }
    function toggleClipboard(triggerItem) {
        if (triggerItem) bar.togglesTrigger = triggerItem
        clipProc.running = true
        clipCountProc.running = true
        var next = !togglesPop.shown
        if (next) closeAllPopups(togglesPop)
        togglesPop.shown = next
    }
    readonly property bool rightPowerMenuShown: (typeof rightPowerMenu !== "undefined" && rightPowerMenu) ? rightPowerMenu.shown : false

    function toggleMonitor() {
        var next = !monitorPop.shown
        if (next) closeAllPopups(monitorPop)
        monitorPop.shown = next
    }
    function toggleVolume() {
        var next = !volumePop.shown
        if (next) closeAllPopups(volumePop)
        volumePop.shown = next
    }
    function toggleNetwork() {
        var next = !netPop.shown
        if (next) closeAllPopups(netPop)
        netPop.shown = next
    }
    function toggleWifi() {
        var next = !wifiPop.shown
        if (next) closeAllPopups(wifiPop)
        wifiPop.shown = next
    }
    function toggleBluetooth() {
        var next = !bluetoothPop.shown
        if (next) closeAllPopups(bluetoothPop)
        bluetoothPop.shown = next
    }
    function toggleRecorder() {
        var next = !recorderPop.shown
        if (next) closeAllPopups(recorderPop)
        recorderPop.shown = next
    }
    function togglePower() {
        if (typeof rightPowerMenu !== "undefined" && rightPowerMenu) {
            if (!rightPowerMenu.shown) closeAllPopups(rightPowerMenu)
            rightPowerMenu.toggleMenu()
        }
    }
    function openPower() {
        closeAllPopups(rightPowerMenu)
        if (typeof rightPowerMenu !== "undefined" && rightPowerMenu) rightPowerMenu.openMenu()
    }
    function openPowerFromHover() {
        closeAllPopups(rightPowerMenu)
        if (typeof rightPowerMenu !== "undefined" && rightPowerMenu) rightPowerMenu.openFromHover()
    }
    function closePower() {
        if (typeof rightPowerMenu !== "undefined" && rightPowerMenu) rightPowerMenu.closeMenu()
    }
    function togglePkg() {
        var next = !pkgPop.shown
        if (next) closeAllPopups(pkgPop)
        pkgPop.shown = next
    }
    function toggleMediaDownloader() {
        var next = !mediaPop.shown
        if (next) closeAllPopups(mediaPop)
        mediaPop.shown = next
    }

    function toggleCaffeine() {
        bar.caffeine = !bar.caffeine
        Quickshell.execDetached([homeDir + "/.hyprconf/hypr/scripts/sh/caffeine-manager.sh", "toggle"])
        osd.show("caffeine", bar.caffeine ? "1" : "0", bar.caffeine ? "Awake" : "Normal", "coffee", bar.caffeine ? "Screen Inactivity Suspended" : "Idle Inhibitor Disabled")
    }

    function toggleNightLight() {
        bar.nightLight = !bar.nightLight
        Quickshell.execDetached([homeDir + "/.hyprconf/hypr/scripts/sh/hyprsunset-manager.sh", "toggle"])
        osd.show("nightlight", bar.nightLight ? "1" : "0", bar.nightLight ? "Warm (4500K)" : "Off", "moon", bar.nightLight ? "Eye Strain Reduction Active" : "Color Temperature Normal")
    }

    function cycleSystemMode() {
        var nextMode = (bar.systemMode + 1) % 3
        bar.systemMode = nextMode
        bar.gameModeActive = (nextMode === 1)
        Quickshell.execDetached([homeDir + "/.hyprconf/hypr/scripts/sh/system-mode.sh", "--set", nextMode.toString()])
    }

    function toggleGameMode() {
        cycleSystemMode()
    }

    function cycleProfile() {
        bar.setProfile((bar.profile + 1) % 3)
    }

    function setProfile(p) {
        bar.profile = p
        const names = ["performance", "balanced", "power-saver"]
        Quickshell.execDetached(["powerprofilesctl", "set", names[p]])
        profileRefreshTimer.restart()
        var modeName = (p === 0) ? "Performance" : ((p === 2) ? "Power Saver" : "Balanced")
        var sub = (p === 0) ? "Maximum Boost & Frequency" : ((p === 2) ? "Extended Battery Runtime" : "Optimized Efficiency")
        var icon = (p === 0) ? "bolt" : ((p === 2) ? "leaf" : "gauge")
        osd.show("power", p.toString(), modeName, icon, sub)
    }

    function setVolume(v) {
        const clamped = Math.max(0, Math.min(1.5, v))
        if (sink && sink.audio) {
            sink.audio.volume = clamped
            if (sink.audio.muted && clamped > 0) sink.audio.muted = false
        }
        var pct = Math.round(clamped * 100)
        Quickshell.execDetached(["pamixer", "--set-volume", pct.toString()])
    }

    function toggleMute() {
        if (!sink || !sink.audio) return
        sink.audio.muted = !sink.audio.muted
    }

    function setMicVolume(v) {
        const clamped = Math.max(0, Math.min(1.5, v))
        if (source && source.audio) {
            source.audio.volume = clamped
            if (source.audio.muted && clamped > 0) source.audio.muted = false
        }
        var pct = Math.round(clamped * 100)
        Quickshell.execDetached(["pamixer", "--default-source", "--set-volume", pct.toString()])
    }

    function toggleMicMute() {
        if (source && source.audio) {
            source.audio.muted = !source.audio.muted
        }
        Quickshell.execDetached(["pamixer", "--default-source", "-t"])
    }

    // ── MAIN BAR VISUAL SURFACE ─────────────────────────────────────
    Item {
        id: topStrip
        x: (bar.capsuleStyle === "glass") ? 0 : bar.marginLeft
        y: (bar.capsuleStyle === "glass") ? 0 : bar.marginTop
        width: (bar.capsuleStyle === "glass") ? bar.width : (bar.width - bar.marginLeft - bar.marginRight)
        height: bar.barH

        // Unified Mode / Framed Mode: Continuous terminal-bg surface matching screenFrame
        Rectangle {
            id: barBackground
            anchors.fill: parent
            radius: (bar.capsuleStyle === "glass") ? 0 : Math.min(bar.capsuleRadius + 2, height / 2)
            color: Theme.alpha(Theme.background, bar.barOpacity)
            border.width: (!bar.hasScreenFrame && bar.capsuleStyle !== "islands") ? 1 : 0
            border.color: Theme.alpha(Theme.accent, 0.28)
            visible: (bar.capsuleStyle !== "islands") && bar.barOpacity > 0.05

            // Inner subtle top glass rim (only in frameless floating shelf)
            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.85
                height: 1
                color: Theme.alpha(Theme.foreground, 0.14)
                visible: !bar.hasScreenFrame && bar.capsuleStyle !== "glass"
            }

            // Subtle bottom accent horizon line (frameless full-width bar only)
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                height: 1
                visible: !bar.hasScreenFrame && bar.capsuleStyle === "glass"
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.18; color: Theme.alpha(Theme.accent, 0.22) }
                    GradientStop { position: 0.50; color: Theme.alpha(Theme.accent, 0.36) }
                    GradientStop { position: 0.82; color: Theme.alpha(Theme.accent, 0.22) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }

        // Element zone pods: shown ONLY when screen frames are disabled
        Rectangle {
            id: startGlassPod
            visible: !bar.hasScreenFrame && bar.capsuleStyle === "glass" && startRow.implicitWidth > 0
            anchors.verticalCenter: startRow.verticalCenter
            anchors.left: startRow.left
            anchors.leftMargin: -8
            width: startRow.implicitWidth + 16
            height: Math.max(22, bar.barH - 6)
            radius: Math.min(bar.capsuleRadius, height / 2)
            color: Theme.glassElevated
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.24)

            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.65
                height: 1
                color: Theme.alpha("#ffffff", 0.12)
            }
        }

        Rectangle {
            id: centerGlassPod
            visible: !bar.hasScreenFrame && bar.capsuleStyle === "glass" && centerRow.implicitWidth > 0
            anchors.centerIn: centerRow
            width: centerRow.implicitWidth + 18
            height: Math.max(22, bar.barH - 6)
            radius: Math.min(bar.capsuleRadius, height / 2)
            color: Theme.glassElevated
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.28)

            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.68
                height: 1
                color: Theme.alpha("#ffffff", 0.16)
            }
        }

        Rectangle {
            id: endGlassPod
            visible: !bar.hasScreenFrame && bar.capsuleStyle === "glass" && endRow.implicitWidth > 0
            anchors.verticalCenter: endRow.verticalCenter
            anchors.right: endRow.right
            anchors.rightMargin: -8
            width: endRow.implicitWidth + 16
            height: Math.max(22, bar.barH - 6)
            radius: Math.min(bar.capsuleRadius, height / 2)
            color: Theme.glassElevated
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.24)

            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.65
                height: 1
                color: Theme.alpha("#ffffff", 0.12)
            }
        }

        // ── 1. LEFT CAPSULE (Start Island — bg + border when frames are disabled) ──
        Rectangle {
            id: startIsland
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: startRow.implicitWidth + bar.padding * 2
            height: bar.barH
            radius: Math.min(bar.capsuleRadius + 4, height / 2)
            color: bar.hasScreenFrame ? "transparent" : Theme.alpha(Theme.background, bar.barOpacity)
            border.width: bar.hasScreenFrame ? 0 : 1
            border.color: Theme.alpha(Theme.accent, 0.28)
            visible: bar.capsuleStyle === "islands" && startRow.implicitWidth > 0

            // Inner subtle glass rim
            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.72
                height: 1
                color: Theme.alpha("#ffffff", 0.18)
                visible: !bar.hasScreenFrame
            }
        }

        RowLayout {
            id: startRow
            anchors.left: (bar.capsuleStyle === "islands") ? startIsland.left : parent.left
            anchors.leftMargin: (bar.capsuleStyle === "islands") ? bar.padding : (bar.hasScreenFrame ? (bar.frameThickness + 8) : (bar.padding + 6))
            anchors.verticalCenter: parent.verticalCenter
            spacing: bar.widgetSpacing

            Repeater {
                model: bar.startWidgets
                delegate: BarWidgetLoader {
                    widgetId: modelData
                    zone: "start"
                }
            }
        }

        // ── 2. CENTER CAPSULE (Center Island — bg + border when frames are disabled) ──
        Rectangle {
            id: centerIsland
            anchors.centerIn: parent
            width: centerRow.implicitWidth + bar.padding * 2
            height: bar.barH
            radius: Math.min(bar.capsuleRadius + 4, height / 2)
            color: bar.hasScreenFrame ? "transparent" : Theme.alpha(Theme.background, bar.barOpacity)
            border.width: bar.hasScreenFrame ? 0 : 1
            border.color: Theme.alpha(Theme.accent, 0.32)
            visible: bar.capsuleStyle === "islands" && centerRow.implicitWidth > 0

            // Inner subtle glass rim
            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.72
                height: 1
                color: Theme.alpha("#ffffff", 0.20)
                visible: !bar.hasScreenFrame
            }
        }

        RowLayout {
            id: centerRow
            anchors.centerIn: (bar.capsuleStyle === "islands") ? centerIsland : parent
            spacing: bar.widgetSpacing

            Repeater {
                model: bar.centerWidgets
                delegate: BarWidgetLoader {
                    widgetId: modelData
                    zone: "center"
                }
            }
        }

        // ── 3. RIGHT CAPSULE (End Island — bg + border when frames are disabled) ──
        Rectangle {
            id: endIsland
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: endRow.implicitWidth + bar.padding * 2
            height: bar.barH
            radius: Math.min(bar.capsuleRadius + 4, height / 2)
            color: bar.hasScreenFrame ? "transparent" : Theme.alpha(Theme.background, bar.barOpacity)
            border.width: bar.hasScreenFrame ? 0 : 1
            border.color: Theme.alpha(Theme.accent, 0.28)
            visible: bar.capsuleStyle === "islands" && endRow.implicitWidth > 0

            // Inner subtle glass rim
            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.72
                height: 1
                color: Theme.alpha("#ffffff", 0.18)
                visible: !bar.hasScreenFrame
            }
        }

        RowLayout {
            id: endRow
            anchors.right: (bar.capsuleStyle === "islands") ? endIsland.right : parent.right
            anchors.rightMargin: (bar.capsuleStyle === "islands") ? bar.padding : (bar.hasScreenFrame ? (bar.frameThickness + 8) : (bar.padding + 6))
            anchors.verticalCenter: parent.verticalCenter
            spacing: bar.widgetSpacing

            Repeater {
                model: bar.effectiveEndWidgets
                delegate: BarWidgetLoader {
                    widgetId: modelData
                    zone: "end"
                }
            }
        }

        // ── ANIMATED TRAIL BRIDGES (Connecting Wings) ───────────────
        BarTrailBridge {
            id: leftBridge
            anchors.left: startIsland.right
            anchors.leftMargin: 8
            anchors.right: centerIsland.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            reverse: false
            theme: bar.trailStyle
            visible: (bar.capsuleStyle === "islands") && (bar.trailStyle !== "none")
        }

        BarTrailBridge {
            id: rightBridge
            anchors.left: centerIsland.right
            anchors.leftMargin: 8
            anchors.right: endIsland.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            reverse: true
            theme: bar.trailStyle
            visible: (bar.capsuleStyle === "islands") && (bar.trailStyle !== "none")
        }
    }

    // ── CAELESTIA SHELL / CONTINUOUS SCREEN FRAME (3-sided empty bars + 4 inverted corners) ──
    Item {
        id: screenFrame
        anchors.fill: parent
        visible: bar.hasScreenFrame && (bar.barOpacity > 0.05)
        z: -1

        readonly property int ft: bar.frameThickness
        readonly property int cr: bar.frameCornerRadius
        readonly property int topH: (bar.hasScreenFrame || bar.capsuleStyle === "glass") ? bar.barH : (bar.barH + bar.marginTop)
        readonly property color frameFill: Theme.alpha(Theme.background, bar.barOpacity)

        // 1. Left Glass Frame Bar
        Rectangle {
            x: 0
            y: screenFrame.topH
            width: screenFrame.ft
            height: parent.height - screenFrame.topH - screenFrame.ft
            color: screenFrame.frameFill
        }

        // 2. Right Glass Frame Bar
        Rectangle {
            x: parent.width - screenFrame.ft
            y: screenFrame.topH
            width: screenFrame.ft
            height: parent.height - screenFrame.topH - screenFrame.ft
            color: screenFrame.frameFill
        }

        // 3. Bottom Glass Frame Bar
        Rectangle {
            x: 0
            y: parent.height - screenFrame.ft
            width: parent.width
            height: screenFrame.ft
            color: screenFrame.frameFill
        }

        // 4. Inverted Corner Fillets (Native QtQuick.Shapes matching exact frameFill color)
        // Top-Left Inverted Corner
        Shape {
            x: screenFrame.ft
            y: screenFrame.topH
            width: screenFrame.cr
            height: screenFrame.cr
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: screenFrame.frameFill
                strokeWidth: -1
                strokeColor: "transparent"
                startX: 0
                startY: 0
                PathLine { x: screenFrame.cr; y: 0 }
                PathArc {
                    x: 0
                    y: screenFrame.cr
                    radiusX: screenFrame.cr
                    radiusY: screenFrame.cr
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: 0; y: 0 }
            }
        }

        // Top-Right Inverted Corner
        Shape {
            x: parent.width - screenFrame.ft - screenFrame.cr
            y: screenFrame.topH
            width: screenFrame.cr
            height: screenFrame.cr
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: screenFrame.frameFill
                strokeWidth: -1
                strokeColor: "transparent"
                startX: screenFrame.cr
                startY: 0
                PathLine { x: screenFrame.cr; y: screenFrame.cr }
                PathArc {
                    x: 0
                    y: 0
                    radiusX: screenFrame.cr
                    radiusY: screenFrame.cr
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: screenFrame.cr; y: 0 }
            }
        }

        // Bottom-Left Inverted Corner
        Shape {
            x: screenFrame.ft
            y: parent.height - screenFrame.ft - screenFrame.cr
            width: screenFrame.cr
            height: screenFrame.cr
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: screenFrame.frameFill
                strokeWidth: -1
                strokeColor: "transparent"
                startX: 0
                startY: screenFrame.cr
                PathLine { x: 0; y: 0 }
                PathArc {
                    x: screenFrame.cr
                    y: screenFrame.cr
                    radiusX: screenFrame.cr
                    radiusY: screenFrame.cr
                    direction: PathArc.Counterclockwise
                }
                PathLine { x: 0; y: screenFrame.cr }
            }
        }

        // Bottom-Right Inverted Corner
        Shape {
            x: parent.width - screenFrame.ft - screenFrame.cr
            y: parent.height - screenFrame.ft - screenFrame.cr
            width: screenFrame.cr
            height: screenFrame.cr
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: screenFrame.frameFill
                strokeWidth: -1
                strokeColor: "transparent"
                startX: screenFrame.cr
                startY: screenFrame.cr
                PathLine { x: screenFrame.cr; y: 0 }
                PathArc {
                    x: 0
                    y: screenFrame.cr
                    radiusX: screenFrame.cr
                    radiusY: screenFrame.cr
                    direction: PathArc.Clockwise
                }
                PathLine { x: screenFrame.cr; y: screenFrame.cr }
            }
        }
    }

    // ================================================================
    // POPUPS (Smooth drop-downs dynamically attached to triggers)
    // ================================================================

    // Dimming backdrop scrim for centered Power Menu
    Rectangle {
        anchors.fill: parent
        z: 14
        color: "#000000"
        opacity: bar.rightPowerMenuShown ? 0.45 : 0.0
        visible: opacity > 0.005
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    }

    // Fullscreen dismiss backdrop for click-activated popups (Power, Toggles/Clipboard, Launcher, Updates, Media)
    MouseArea {
        id: popupDismissArea
        anchors.fill: parent
        z: 15
        enabled: bar.rightPowerMenuShown || togglesPop.shown || launcherPop.shown || pkgPop.shown || mediaPop.shown
        visible: enabled
        onClicked: bar.closeAllPopups(null)
    }

    // 1. LAUNCHER POPUP
    BarPopup {
        id: launcherPop
        trigger: bar.launcherTrigger
        popupWidth: 320
        surface: bar.surface
        align: "left"
        hoverOpen: false

        property var allApps: []
        property var apps: []

        Timer {
            id: launcherFocusTimer
            interval: 60
            repeat: false
            onTriggered: {
                searchInput.forceActiveFocus()
                searchInput.selectAll()
            }
        }

        onShownChanged: {
            if (shown) {
                launcherAppsLoader.running = true
                launcherFocusTimer.restart()
            }
        }

        Process {
            id: launcherAppsLoader
            command: ["python3", "-c", "import json, os; p=os.path.expanduser('~/.hyprconf/hypr/.cache/apps.json'); print(open(p, encoding='utf-8').read() if os.path.exists(p) else '[]')"]
            running: true
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        launcherPop.allApps = JSON.parse(text.trim())
                        launcherPop.filterApps()
                    } catch(e) {}
                }
            }
        }

        function filterApps() {
            const q = searchInput.text.toLowerCase().trim()
            var list = q ? launcherPop.allApps.filter(a => (a.name || "").toLowerCase().includes(q)) : launcherPop.allApps
            apps = list.slice(0, 7).map(a => ({
                name: a.name || "App",
                iconPath: a.icon_path || "",
                execute: () => {
                    Quickshell.execDetached([bar.homeDir + "/.hyprconf/hypr/scripts/sh/launch-app.sh", a.id || "", a.exec || (a.name || "").toLowerCase()])
                }
            }))
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 38
            radius: 19
            color: bar.pillColor

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 8
                SvgIcon { name: "search"; size: 16 }
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 20
                    MonoText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: searchInput.text === ""
                        text: "Search apps..."
                        color: Theme.muted
                        font.pixelSize: 12
                    }
                    TextInput {
                        id: searchInput
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        color: bar.fg
                        font.family: "JetBrainsMono Nerd Font, monospace"
                        font.pixelSize: 12
                        clip: true
                        selectByMouse: true
                        onTextChanged: launcherPop.filterApps()
                        onAccepted: {
                            if (launcherPop.apps.length > 0) {
                                launcherPop.apps[0].execute()
                                searchInput.text = ""
                                launcherPop.close()
                            }
                        }
                    }
                }
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(launcherPop.apps.length * 36, 240)
            clip: true
            spacing: 3
            boundsBehavior: Flickable.StopAtBounds
            model: launcherPop.shown ? launcherPop.apps : []

            delegate: Rectangle {
                id: appRow
                required property var modelData
                width: ListView.view.width
                height: 34
                radius: 10
                color: appMouse.containsMouse ? Theme.alpha(Theme.accent, 0.22) : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 10
                    Item {
                        width: 18; height: 18
                        Image {
                            id: appRowImg
                            anchors.fill: parent
                            source: appRow.modelData.iconPath ? (String(appRow.modelData.iconPath).indexOf("://") !== -1 ? appRow.modelData.iconPath : ("file://" + appRow.modelData.iconPath)) : ""
                            sourceSize: Qt.size(36, 36)
                            fillMode: Image.PreserveAspectFit
                            visible: appRow.modelData.iconPath && status === Image.Ready
                        }
                        SvgIcon {
                            anchors.centerIn: parent
                            name: "app"
                            size: 16
                            color: appMouse.containsMouse ? Theme.accent : Theme.foreground
                            visible: appRowImg.status !== Image.Ready
                        }
                    }
                    MonoText {
                        Layout.fillWidth: true
                        text: appRow.modelData.name
                        color: appMouse.containsMouse ? Theme.foreground : Theme.alpha(Theme.foreground, 0.9)
                        elide: Text.ElideRight
                        font.pixelSize: 12
                    }
                }
                MouseArea {
                    id: appMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        appRow.modelData.execute()
                        launcherPop.close()
                    }
                }
            }
        }
    }

    // 2. SYSTEM TRAY POPUP
    BarPopup {
        id: trayPop
        trigger: bar.trayTrigger
        popupWidth: Math.max(296, trayFlow.implicitWidth + 32)
        surface: bar.surface
        align: "left"

        property var activeTrayMenuItem: null
        onShownChanged: if (!shown) activeTrayMenuItem = null

        QsMenuOpener {
            id: trayMenuOpener
            menu: trayPop.activeTrayMenuItem ? trayPop.activeTrayMenuItem.menu : null
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: trayPop.activeTrayMenuItem ? ((trayPop.activeTrayMenuItem.title || trayPop.activeTrayMenuItem.id || "TRAY") + " MENU").toUpperCase() : "SYSTEM TRAY"
                font.family: "Outfit"
                font.bold: true
                font.pixelSize: 11
                font.letterSpacing: 0.5
                color: Theme.muted
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            Rectangle {
                visible: trayPop.activeTrayMenuItem !== null
                Layout.preferredHeight: 20
                implicitWidth: backMenuLbl.implicitWidth + 12
                radius: 6
                color: backMenuMouse.containsMouse ? Theme.alpha(Theme.accent, 0.20) : Theme.alpha(Theme.surface, 0.65)
                Text {
                    id: backMenuLbl
                    anchors.centerIn: parent
                    text: "← Back"
                    font.family: "Outfit"; font.pixelSize: 10; font.bold: true; color: Theme.accent
                }
                MouseArea {
                    id: backMenuMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: trayPop.activeTrayMenuItem = null
                }
            }
        }

        Text {
            visible: SystemTray.items.values.length === 0
            text: "No active background tray icons"
            font.family: "Outfit"
            font.pixelSize: 11
            color: Theme.muted
        }

        Flow {
            id: trayFlow
            Layout.fillWidth: true
            spacing: 8
            visible: SystemTray.items.values.length > 0 && trayPop.activeTrayMenuItem === null

            Repeater {
                model: SystemTray.items.values
                delegate: Rectangle {
                    id: trayItemBox
                    required property var modelData
                    width: 32
                    height: 32
                    radius: 8
                    color: trayItemMouse.containsMouse ? Theme.alpha(Theme.surface, 0.95) : Theme.alpha(Theme.surface, 0.50)
                    border.width: 1
                    border.color: trayItemMouse.containsMouse ? Theme.alpha(Theme.accent, 0.40) : "transparent"

                    Image {
                        anchors.centerIn: parent
                        width: 20
                        height: 20
                        source: trayItemBox.modelData.icon || ""
                        sourceSize: Qt.size(40, 40)
                        fillMode: Image.PreserveAspectFit
                    }

                    MouseArea {
                        id: trayItemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                if (trayItemBox.modelData.hasMenu && trayItemBox.modelData.menu) {
                                    trayPop.activeTrayMenuItem = trayItemBox.modelData
                                } else {
                                    trayItemBox.modelData.secondaryActivate()
                                }
                            } else {
                                trayItemBox.modelData.activate()
                            }
                        }
                    }
                }
            }
        }

        // Native Obsidian DBus Context Menu Drawer (replaces unstyled GTK/Qt tray popups)
        ColumnLayout {
            Layout.fillWidth: true
            visible: trayPop.activeTrayMenuItem !== null
            spacing: 3

            Repeater {
                model: (trayMenuOpener.children && trayMenuOpener.children.values) ? trayMenuOpener.children.values : []
                delegate: Item {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: modelData.isSeparator ? 7 : 28

                    Rectangle {
                        visible: modelData.isSeparator
                        anchors.centerIn: parent
                        width: parent.width
                        height: 1
                        color: Theme.alpha(Theme.foreground, 0.10)
                    }

                    Rectangle {
                        visible: !modelData.isSeparator
                        anchors.fill: parent
                        radius: 7
                        color: entryMa.containsMouse && modelData.enabled ? Theme.alpha(Theme.accent, 0.18) : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8

                            Rectangle {
                                visible: modelData.buttonType !== undefined && modelData.buttonType !== 0
                                width: 6; height: 6; radius: 3
                                color: modelData.checkState === 2 ? Theme.accent : "transparent"
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.65)
                            }

                            Text {
                                Layout.fillWidth: true
                                text: modelData.text || ""
                                font.family: "Outfit"
                                font.pixelSize: 11
                                color: !modelData.enabled ? Theme.muted : (entryMa.containsMouse ? Theme.accent : Theme.foreground)
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: entryMa
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !!modelData.enabled
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (typeof modelData.triggered === "function") {
                                    modelData.triggered()
                                }
                                trayPop.activeTrayMenuItem = null
                                trayPop.close()
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.alpha(Theme.foreground, 0.12)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            ActionButton {
                Layout.fillWidth: true; Layout.preferredWidth: 1; vertical: false; icon: "wifi"; label: "Wi-Fi"
                onClicked: {
                    trayPop.close()
                    bar.toggleWifi()
                }
            }
            ActionButton {
                Layout.fillWidth: true; Layout.preferredWidth: 1; vertical: false; icon: "bluetooth"; label: "BT"
                onClicked: {
                    trayPop.close()
                    bar.toggleBluetooth()
                }
            }
            ActionButton {
                Layout.fillWidth: true; Layout.preferredWidth: 1; vertical: false; icon: "folder"; label: "Files"
                onClicked: {
                    trayPop.close()
                    Quickshell.execDetached(["thunar"])
                }
            }
        }
    }

    // 3. WEATHER POPUP (Shared Island WeatherPage Visuals & Telemetry Canvas — Lazy Loaded)
    BarPopup {
        id: weatherPop
        trigger: bar.weatherTrigger
        popupWidth: 468
        padding: 14
        surface: bar.surface
        align: "left"

        readonly property bool unitF: !!(bar.widgetSettings && bar.widgetSettings.weather && bar.widgetSettings.weather.unit_f)

        Loader {
            Layout.fillWidth: true
            Layout.preferredWidth: 440
            Layout.preferredHeight: 458
            active: weatherPop.shown
            sourceComponent: Component {
                IslandMod.WeatherPage {
                    anchors.fill: parent
                    popupMode: true
                    active: weatherPop.shown
                    Component.onCompleted: {
                        if (weatherPop.unitF) useFahrenheit = true
                    }
                    onWeatherUpdated: if (!weatherProc.running) weatherProc.running = true
                }
            }
        }
    }

    // 4. POWER PROFILE POPUP (Performance / Balanced / Saver Modes)
    BarPopup {
        id: perfPop
        trigger: bar.perfTrigger
        popupWidth: 290
        surface: bar.surface
        align: "center"

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "POWER & ENERGY PROFILE"
                font.family: "Outfit"; font.bold: true; font.pixelSize: 10; font.letterSpacing: 0.5; color: Theme.muted
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                ActionButton { Layout.fillWidth: true; Layout.preferredWidth: 1; icon: "bolt"; label: "Perf"; active: bar.profile === 0; onClicked: bar.setProfile(0) }
                ActionButton { Layout.fillWidth: true; Layout.preferredWidth: 1; icon: "gauge"; label: "Balanced"; active: bar.profile === 1; onClicked: bar.setProfile(1) }
                ActionButton { Layout.fillWidth: true; Layout.preferredWidth: 1; icon: "leaf"; label: "Saver"; active: bar.profile === 2; onClicked: bar.setProfile(2) }
            }
        }
    }

    // 5. CLOCK & CALENDAR POPUP (Digital Glowing Clock & Obsidian Calendar)
    BarPopup {
        id: clockPop
        trigger: bar.clockTrigger
        popupWidth: 320
        surface: bar.surface
        align: "center"

        property var cells: {
            const d = clock.date
            const y = d.getFullYear(), m = d.getMonth()
            const first = (new Date(y, m, 1).getDay() + 6) % 7
            const n = new Date(y, m + 1, 0).getDate()
            const out = []
            for (let i = 0; i < first; i++) out.push(0)
            for (let i = 1; i <= n; i++) out.push(i)
            return out
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            // Digital Clock Header
            Rectangle {
                Layout.fillWidth: true
                height: 58
                radius: 10
                color: Theme.alpha(Theme.surface, 0.60)
                border.width: 0

                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Text {
                        text: Qt.formatTime(clock.date, "hh:mm AP")
                        font.family: "Outfit"
                        font.pixelSize: 22
                        font.weight: Font.Bold
                        color: Theme.foreground
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                    Text {
                        text: Qt.formatDate(clock.date, "dddd, MMMM d, yyyy")
                        font.family: "Outfit"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.accent
                        anchors.horizontalCenter: parent.horizontalCenter
                    }
                }
            }

            // Month Title
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clock.date, "MMMM yyyy").toUpperCase()
                color: Theme.foreground
                font.family: "Outfit"
                font.bold: true
                font.pixelSize: 12
                font.letterSpacing: 0.5
            }

            // Calendar Grid
            GridLayout {
                Layout.fillWidth: true
                columns: 7
                rowSpacing: 3
                columnSpacing: 3

                Repeater {
                    model: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
                    delegate: MonoText {
                        required property string modelData
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: Theme.muted
                        font.pixelSize: 10
                    }
                }
                Repeater {
                    model: clockPop.cells
                    delegate: Item {
                        id: dayCell
                        required property var modelData
                        Layout.fillWidth: true; Layout.preferredWidth: 1
                        implicitHeight: 26

                        Rectangle {
                            anchors.centerIn: parent
                            width: 24; height: 24; radius: 12
                            color: dayCell.modelData === clock.date.getDate()
                                   ? Theme.accent
                                   : (cellMouse.containsMouse ? Theme.alpha(Theme.surface, 0.95) : "transparent")
                            visible: dayCell.modelData > 0
                        }

                        MonoText {
                            anchors.centerIn: parent
                            visible: dayCell.modelData > 0
                            text: dayCell.modelData ? dayCell.modelData.toString() : ""
                            font.bold: dayCell.modelData === clock.date.getDate()
                            font.pixelSize: 11
                            color: dayCell.modelData === clock.date.getDate() ? Theme.background : Theme.foreground
                        }

                        MouseArea {
                            id: cellMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: dayCell.modelData > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                        }
                    }
                }
            }
        }
    }

    // 6. NOTIFICATION POPUP (Modern Notification Center & Clear All Option)
    BarPopup {
        id: notifPop
        trigger: bar.notifTrigger
        popupWidth: 368
        surface: bar.surface
        align: "center"

        ColumnLayout {
            Layout.fillWidth: true
            Layout.maximumWidth: 332
            spacing: 10

            // Header with unread count, Auto-DND toggle, and Clear button
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                SvgIcon { name: "bell"; size: 14; color: Theme.accent }
                Text {
                    text: "NOTIFICATIONS"
                    font.family: "Outfit"; font.bold: true; font.pixelSize: 11; font.letterSpacing: 0.5; color: Theme.muted
                }
                Rectangle {
                    visible: bar.notifCount > 0
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 18
                    radius: 9
                    color: Theme.accent
                    Text { anchors.centerIn: parent; text: bar.notifCount.toString(); font.family: "Outfit"; font.pixelSize: 10; font.bold: true; color: Theme.background }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.preferredHeight: 22
                    implicitWidth: autoDndTxt.implicitWidth + 14
                    radius: 7
                    color: bar.autoDndFullscreen ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.surface, 0.70)
                    border.width: 1
                    border.color: bar.autoDndFullscreen ? Theme.alpha(Theme.accent, 0.35) : Theme.alpha(Theme.foreground, 0.12)
                    Text {
                        id: autoDndTxt
                        anchors.centerIn: parent
                        text: bar.autoDndFullscreen ? "AUTO-DND" : "MANUAL"
                        font.family: "JetBrainsMono Nerd Font, monospace"
                        font.pixelSize: 9
                        font.bold: true
                        color: bar.autoDndFullscreen ? Theme.accent : Theme.muted
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            bar.autoDndFullscreen = !bar.autoDndFullscreen
                            var py = "import json, os, sys\np = os.path.expanduser('~/.local/share/hyprconf/bar.json')\ntry: d = json.load(open(p))\nexcept Exception: d = {}\nd['auto_dnd_fullscreen'] = (sys.argv[1] == 'true')\njson.dump(d, open(p, 'w'), indent=2)\n"
                            Quickshell.execDetached(["python3", "-c", py, bar.autoDndFullscreen ? "true" : "false"])
                        }
                    }
                }

                Rectangle {
                    visible: bar.notifCount > 0
                    Layout.preferredHeight: 22
                    implicitWidth: clrRow.implicitWidth + 14
                    radius: 7
                    color: clrNotifMouse.containsMouse ? Theme.alpha(Theme.error, 0.22) : Theme.alpha(Theme.surface, 0.65)
                    border.width: 1
                    border.color: clrNotifMouse.containsMouse ? Theme.alpha(Theme.error, 0.45) : Theme.alpha(Theme.foreground, 0.12)

                    RowLayout {
                        id: clrRow
                        anchors.centerIn: parent
                        spacing: 4
                        SvgIcon { name: "trash"; size: 11; color: clrNotifMouse.containsMouse ? Theme.error : Theme.muted }
                        Text {
                            text: "Clear"
                            font.family: "Outfit"; font.pixelSize: 10; font.bold: true
                            color: clrNotifMouse.containsMouse ? Theme.error : Theme.foreground
                        }
                    }

                    MouseArea {
                        id: clrNotifMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.clearNotifications()
                    }
                }
            }

            // Notification Cards List / Empty State
            Item {
                Layout.fillWidth: true
                implicitHeight: (bar.notifCount === 0) ? 80 : Math.min(bar.notifCount * 62, 240)

                // Empty State
                Column {
                    anchors.centerIn: parent
                    visible: bar.notifCount === 0
                    spacing: 4
                    SvgIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "check"; size: 22; color: Theme.accent }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "All caught up"; font.family: "Outfit"; font.bold: true; font.pixelSize: 12; color: Theme.foreground }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Desktop quiet • No unread notifications"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.muted }
                }

                ListView {
                    anchors.fill: parent
                    visible: bar.notifCount > 0
                    model: bar.notificationList
                    clip: true
                    spacing: 6

                    delegate: Rectangle {
                        id: notifCard
                        required property var modelData
                        width: ListView.view.width
                        height: 56
                        radius: 8
                        color: notifMouse.containsMouse ? Theme.alpha(Theme.surface, 0.90) : Theme.alpha(Theme.surface, 0.55)
                        border.width: notifMouse.containsMouse ? 1 : 0
                        border.color: Theme.alpha(Theme.accent, 0.35)

                        MouseArea {
                            id: notifMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: bar.dismissNotification(modelData.id)
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: (modelData.appName || "App").toUpperCase()
                                    font.family: "Outfit"; font.bold: true; font.pixelSize: 9; color: Theme.accent
                                }
                                Text {
                                    text: "• " + (modelData.time || "")
                                    font.family: "Outfit"; font.pixelSize: 9; color: Theme.muted
                                }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    width: 16; height: 16; radius: 8
                                    color: dismissMouse.containsMouse ? Theme.alpha(Theme.error, 0.25) : "transparent"
                                    SvgIcon { anchors.centerIn: parent; name: "x"; size: 10; color: Theme.muted }
                                    MouseArea {
                                        id: dismissMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: bar.dismissNotification(modelData.id)
                                    }
                                }
                            }

                            Text {
                                text: modelData.summary || ""
                                font.family: "Outfit"; font.bold: true; font.pixelSize: 11; color: Theme.foreground
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: modelData.body || ""
                                font.family: "Outfit"; font.pixelSize: 10; color: Theme.alpha(Theme.foreground, 0.70)
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }
    }

    // 7. PACKAGE UPDATES POPUP
    BarPopup {
        id: pkgPop
        trigger: bar.pkgTrigger
        popupWidth: 280
        surface: bar.surface
        align: "right"

        RowLayout {
            Layout.fillWidth: true
            SvgIcon { name: "package"; size: 28; color: Theme.accent }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                MonoText { text: bar.pkgCount > 0 ? (bar.pkgCount + " Updates Available") : "System Up to Date"; font.bold: true; font.pixelSize: 13 }
                MonoText { text: "Arch Linux official & AUR"; font.pixelSize: 10; color: Theme.muted }
            }
        }

        ActionButton {
            Layout.fillWidth: true
            icon: "bolt"
            label: "Open Package Updater"
            active: true
            onClicked: {
                pkgPop.close()
                Quickshell.execDetached([bar.homeDir + "/.hyprconf/hypr/scripts/sh/qs-updater.sh"])
            }
        }
    }

    // 8. QUICK TOGGLES & CLIPBOARD POPUP (with Clear History Option)
    BarPopup {
        id: togglesPop
        trigger: bar.togglesTrigger
        popupWidth: 320
        surface: bar.surface
        align: "right"
        hoverOpen: false

        onShownChanged: {
            if (shown) {
                clipProc.running = true
                clipCountProc.running = true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                ActionButton {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    icon: "coffee"; label: "Caffeine"
                    active: bar.caffeine
                    onClicked: bar.toggleCaffeine()
                }
                ActionButton {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    icon: "moonStar"; label: "Night Light"
                    active: bar.nightLight
                    onClicked: bar.toggleNightLight()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.alpha(Theme.foreground, 0.12)
            }

            // Clipboard Header with Clear History Button
            RowLayout {
                Layout.fillWidth: true
                SvgIcon { name: "clipboard"; size: 13; color: Theme.accent }
                Text {
                    text: "RECENT CLIPBOARD"
                    font.family: "Outfit"; font.bold: true; font.pixelSize: 11; font.letterSpacing: 0.5; color: Theme.muted
                }
                Rectangle {
                    visible: bar.clipCount > 0
                    width: 18; height: 18; radius: 9
                    color: Theme.alpha(Theme.accent, 0.20)
                    Text { anchors.centerIn: parent; text: bar.clipCount.toString(); font.family: "Outfit"; font.pixelSize: 10; font.bold: true; color: Theme.accent }
                }
                Item { Layout.fillWidth: true }
                ActionButton {
                    icon: "trash"
                    label: "Clear All"
                    vertical: false
                    visible: bar.clipCount > 0
                    onClicked: bar.clearClipboardHistory()
                }
            }

            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(Math.max(clipModel.count * 30, 30), 160)
                model: clipModel
                clip: true

                // Empty state if 0 items
                Item {
                    anchors.fill: parent
                    visible: clipModel.count === 0
                    Text {
                        anchors.centerIn: parent
                        text: "Clipboard history is empty"
                        font.family: "Outfit"; font.pixelSize: 11; color: Theme.muted
                    }
                }

                delegate: Rectangle {
                    id: clipRowItem
                    width: ListView.view.width
                    height: 28
                    radius: 6
                    color: clipItemMouse.containsMouse ? Theme.alpha(Theme.accent, 0.20) : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6; anchors.rightMargin: 6
                        spacing: 6

                        Text {
                            text: "#" + (index + 1)
                            font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 10; font.bold: true
                            color: Theme.alpha(Theme.accent, 0.70)
                        }

                        MonoText {
                            Layout.fillWidth: true
                            text: model.preview
                            elide: Text.ElideRight
                            font.pixelSize: 11
                            color: clipItemMouse.containsMouse ? Theme.foreground : Theme.alpha(Theme.foreground, 0.85)
                        }
                    }

                    MouseArea {
                        id: clipItemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached(["sh", "-c", "cliphist decode " + model.cid + " | wl-copy"])
                            togglesPop.close()
                        }
                    }
                }
            }
        }
    }

    // 9. SYSTEM MONITOR POPUP (Real-Time CPU Sparkline Graph & Per-Core Grid)
    BarPopup {
        id: monitorPop
        trigger: bar.monitorTrigger
        popupWidth: 340
        surface: bar.surface
        align: "right"

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            // Header Row: Title & Temperature Badge
            RowLayout {
                Layout.fillWidth: true
                SvgIcon { name: "gauge"; size: 15; color: Theme.accent }
                Text {
                    text: "SYSTEM DIAGNOSTICS"
                    font.family: "Outfit"; font.bold: true; font.pixelSize: 11; font.letterSpacing: 0.5; color: Theme.muted
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: tempRow.implicitWidth + 12
                    height: 22
                    radius: 11
                    color: Theme.alpha(Theme.accent, 0.18)
                    border.width: 1; border.color: Theme.alpha(Theme.accent, 0.35)
                    Row {
                        id: tempRow
                        anchors.centerIn: parent
                        spacing: 4
                        SvgIcon { name: "thermometer"; size: 11; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            text: bar.cpuTemp + "°C"
                            font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 10; font.bold: true; color: Theme.accent
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }

            // Overview 2-Card Summary Row
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                // Card 1: CPU Total
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 52; radius: 8
                    color: Theme.alpha(Theme.surface, 0.60)
                    border.width: 0
                    Column {
                        anchors.centerIn: parent; spacing: 2
                        Text {
                            text: "CPU LOAD"
                            font.family: "Outfit"; font.pixelSize: 9; font.bold: true; color: Theme.muted
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                        Text {
                            text: Math.round(bar.cpuUsage) + "%"
                            font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 16; font.bold: true
                            color: bar.cpuUsage > 80 ? Theme.error : Theme.accent
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }
                }

                // Card 2: Memory Total
                Rectangle {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    height: 52; radius: 8
                    color: Theme.alpha(Theme.surface, 0.60)
                    border.width: 0
                    Column {
                        anchors.centerIn: parent; spacing: 2
                        Text {
                            text: "SYSTEM MEMORY"
                            font.family: "Outfit"; font.pixelSize: 9; font.bold: true; color: Theme.muted
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                        Text {
                            text: bar.memUsedGiB.toFixed(1) + " / " + bar.memTotalGiB.toFixed(0) + " GB"
                            font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 13; font.bold: true; color: Theme.foreground
                            anchors.horizontalCenter: parent.horizontalCenter
                        }
                    }
                }
            }

            // Real-Time CPU Sparkline Graph
            Rectangle {
                Layout.fillWidth: true
                height: 64
                radius: 8
                color: Theme.alpha(Theme.surface, 0.50)
                border.width: 0
                clip: true

                // 50% guideline
                Rectangle {
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 1
                    color: Theme.alpha(Theme.foreground, 0.10)
                }

                Canvas {
                    id: cpuCanvas
                    anchors.fill: parent
                    antialiasing: true

                    Connections {
                        target: bar
                        function onCpuHistoryChanged() {
                            cpuCanvas.requestPaint()
                        }
                    }

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        var w = width
                        var h = height
                        var hist = bar.cpuHistory
                        if (!hist || hist.length < 2) return

                        var step = w / (hist.length - 1)
                        ctx.beginPath()
                        ctx.moveTo(0, h - (hist[0] / 100) * (h - 8) - 4)
                        for (var i = 1; i < hist.length; i++) {
                            var x = i * step
                            var y = h - (hist[i] / 100) * (h - 8) - 4
                            ctx.lineTo(x, y)
                        }

                        // Gradient stroke line
                        ctx.strokeStyle = Theme.accent
                        ctx.lineWidth = 2
                        ctx.stroke()

                        // Fill area under curve
                        ctx.lineTo(w, h)
                        ctx.lineTo(0, h)
                        ctx.closePath()
                        var grad = ctx.createLinearGradient(0, 0, 0, h)
                        grad.addColorStop(0, Theme.alpha(Theme.accent, 0.35))
                        grad.addColorStop(1, Theme.alpha(Theme.accent, 0.02))
                        ctx.fillStyle = grad
                        ctx.fill()

                        // Pulse head dot at current point
                        var lastX = (hist.length - 1) * step
                        var lastY = h - (hist[hist.length - 1] / 100) * (h - 8) - 4
                        ctx.beginPath()
                        ctx.arc(lastX - 2, lastY, 3, 0, Math.PI * 2)
                        ctx.fillStyle = Theme.accent
                        ctx.fill()
                    }
                }
            }

            // 8-Thread CPU Per-Core Updates Grid
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: "PER-CORE THREAD METRICS"
                    font.family: "Outfit"; font.bold: true; font.pixelSize: 9; color: Theme.muted
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 4
                    rowSpacing: 4
                    columnSpacing: 4

                    Repeater {
                        model: bar.cpuCores
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true; Layout.preferredWidth: 1
                            height: 30
                            radius: 6
                            color: Theme.alpha(Theme.surface, 0.65)
                            border.width: 0

                            Column {
                                anchors.fill: parent
                                anchors.margins: 4
                                spacing: 2

                                RowLayout {
                                    width: parent.width
                                    Text {
                                        text: "C" + index
                                        font.family: "Outfit"; font.pixelSize: 8; font.bold: true; color: Theme.muted
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: Math.round(modelData) + "%"
                                        font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 9; font.bold: true
                                        color: modelData > 80 ? Theme.error : Theme.foreground
                                    }
                                }

                                // Level progress bar
                                Rectangle {
                                    width: parent.width
                                    height: 3; radius: 1.5
                                    color: Theme.alpha(Theme.surface, 0.90)

                                    Rectangle {
                                        width: parent.width * Math.min(1.0, Math.max(0.04, modelData / 100))
                                        height: parent.height; radius: 1.5
                                        color: modelData > 80 ? Theme.error : (modelData > 50 ? "#f59e0b" : Theme.accent)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // GPU Hardware Telemetry Card
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: gpuLayout.implicitHeight + 12
                radius: 8
                color: Theme.alpha(Theme.surface, 0.60)
                border.width: 0
                visible: bar.gpuStats !== null

                ColumnLayout {
                    id: gpuLayout
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        SvgIcon { name: "zap"; size: 12; color: Theme.accent }
                        Text {
                            text: (bar.gpuStats ? bar.gpuStats.type : "GPU") + " Hardware Graphics"
                            font.family: "Outfit"; font.pixelSize: 10; font.bold: true; color: Theme.foreground
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: {
                                if (!bar.gpuStats) return ""
                                if (bar.gpuStats.vram_used !== undefined && bar.gpuStats.vram_total > 0) {
                                    return bar.gpuStats.vram_used + " / " + bar.gpuStats.vram_total + " GB (" + Math.round(bar.gpuStats.vram_percent) + "%)"
                                }
                                if (bar.gpuStats.freq_mhz !== undefined) {
                                    return bar.gpuStats.freq_mhz + " MHz • " + Math.round(bar.gpuStats.load) + "%"
                                }
                                return Math.round(bar.gpuStats.load) + "% • " + Math.round(bar.gpuStats.temp) + "°C"
                            }
                            font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 9; color: Theme.accent
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 5; radius: 2.5
                        color: Theme.alpha(Theme.surface, 0.90)

                        Rectangle {
                            readonly property real gpuPct: bar.gpuStats ? ((bar.gpuStats.vram_percent !== undefined && bar.gpuStats.vram_percent !== null) ? bar.gpuStats.vram_percent : (bar.gpuStats.load || 0)) : 0
                            width: gpuPct <= 0 ? 0 : parent.width * Math.min(1.0, Math.max(0.04, gpuPct / 100))
                            height: parent.height; radius: 2.5
                            color: Theme.accent
                        }
                    }
                }
            }

            // Storage / NVMe Bar
            Rectangle {
                Layout.fillWidth: true
                height: 42
                radius: 8
                color: Theme.alpha(Theme.surface, 0.60)
                border.width: 0

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        SvgIcon { name: "disk"; size: 12; color: Theme.accent }
                        Text {
                            text: "Root NVMe SSD (/)"
                            font.family: "Outfit"; font.pixelSize: 10; font.bold: true; color: Theme.foreground
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: bar.diskUsedGiB.toFixed(1) + " / " + bar.diskTotalGiB.toFixed(0) + " GB (" + Math.round(bar.diskPercent) + "%)"
                            font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 9; color: Theme.muted
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 5; radius: 2.5
                        color: Theme.alpha(Theme.surface, 0.90)
                        Rectangle {
                            width: parent.width * (bar.diskTotalGiB > 0 ? (bar.diskUsedGiB / bar.diskTotalGiB) : 0)
                            height: parent.height; radius: 2.5
                            color: Theme.accent
                        }
                    }
                }
            }
        }
    }

    // 10. VOLUME & MICROPHONE POPUP
    BarPopup {
        id: volumePop
        trigger: bar.volumeTrigger
        popupWidth: 320
        surface: bar.surface
        align: "right"

        onShownChanged: {
            if (shown) {
                audioDevicesProc.running = true
                audioStreamsProc.running = true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            // ── AUDIO OUTPUT SECTION ─────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    width: 24; height: 24; radius: 6
                    color: bar.muted ? Theme.alpha(Theme.error, 0.20) : Theme.alpha(Theme.accent, 0.18)
                    SvgIcon {
                        anchors.centerIn: parent
                        name: bar.muted ? "volumeMute" : "volume"
                        size: 14
                        color: bar.muted ? Theme.error : Theme.accent
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.toggleMute()
                    }
                }
                Text {
                    text: "OUTPUT VOLUME"
                    font.family: "Outfit"; font.bold: true; font.pixelSize: 11; font.letterSpacing: 0.5; color: Theme.muted
                }
                Item { Layout.fillWidth: true }
                MonoText {
                    text: bar.muted ? "MUTED" : Math.round(bar.volume * 100) + "%"
                    font.bold: true; font.pixelSize: 12
                    color: bar.muted ? Theme.error : Theme.foreground
                }
            }

            // Interactive Volume Slider Bar (Click, Drag, and Mouse Scroll Wheel)
            Rectangle {
                Layout.fillWidth: true
                height: 10
                radius: 5
                color: Theme.alpha(Theme.surface, 0.90)

                Rectangle {
                    width: parent.width * Math.min(1.0, bar.volume)
                    height: parent.height
                    radius: 5
                    color: bar.muted ? Theme.error : Theme.accent
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: mouse => bar.setVolume(mouse.x / width)
                    onPositionChanged: mouse => {
                        if (pressed) bar.setVolume(mouse.x / width)
                    }
                    onWheel: wheel => {
                        var delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                        bar.setVolume(Math.max(0, Math.min(1.5, bar.volume + delta)))
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.alpha(Theme.foreground, 0.10)
            }

            // ── MICROPHONE INPUT SECTION ─────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    width: 24; height: 24; radius: 6
                    color: bar.micMuted ? Theme.alpha(Theme.error, 0.20) : Theme.alpha(Theme.accent, 0.18)
                    SvgIcon {
                        anchors.centerIn: parent
                        name: bar.micMuted ? "micMute" : "mic"
                        size: 14
                        color: bar.micMuted ? Theme.error : Theme.accent
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.toggleMicMute()
                    }
                }
                Text {
                    text: "MICROPHONE"
                    font.family: "Outfit"; font.bold: true; font.pixelSize: 11; font.letterSpacing: 0.5; color: Theme.muted
                }
                Item { Layout.fillWidth: true }
                MonoText {
                    text: bar.micMuted ? "MUTED" : Math.round(bar.micVolume * 100) + "%"
                    font.bold: true; font.pixelSize: 12
                    color: bar.micMuted ? Theme.error : Theme.foreground
                }
            }

            // Interactive Mic Slider Bar (Click, Drag, and Mouse Scroll Wheel)
            Rectangle {
                Layout.fillWidth: true
                height: 10
                radius: 5
                color: Theme.alpha(Theme.surface, 0.90)

                Rectangle {
                    width: parent.width * Math.min(1.0, bar.micVolume)
                    height: parent.height
                    radius: 5
                    color: bar.micMuted ? Theme.error : Theme.accent
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: mouse => bar.setMicVolume(mouse.x / width)
                    onPositionChanged: mouse => {
                        if (pressed) bar.setMicVolume(mouse.x / width)
                    }
                    onWheel: wheel => {
                        var delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                        bar.setMicVolume(Math.max(0, Math.min(1.5, bar.micVolume + delta)))
                    }
                }
            }

            // ── APPLICATION AUDIO STREAMS (PER-APP VOLUME) ────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                visible: bar.audioStreams.length > 0
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.alpha(Theme.foreground, 0.10)
                }

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "APPLICATION AUDIO"
                        font.family: "Outfit"; font.bold: true; font.pixelSize: 10; font.letterSpacing: 0.5; color: Theme.muted
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: bar.audioStreams.length + " ACTIVE"
                        font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 9; color: Theme.accent
                    }
                }

                Timer {
                    id: streamRefreshTimer
                    interval: 150
                    repeat: false
                    onTriggered: audioStreamsProc.running = true
                }

                Repeater {
                    model: bar.audioStreams
                    delegate: ColumnLayout {
                        id: streamCol
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                width: 22; height: 22; radius: 5
                                color: streamCol.modelData.muted ? Theme.alpha(Theme.error, 0.20) : Theme.alpha(Theme.accent, 0.15)

                                SvgIcon {
                                    anchors.centerIn: parent
                                    name: streamCol.modelData.muted ? "volumeMute" : "volume"
                                    size: 12
                                    color: streamCol.modelData.muted ? Theme.error : Theme.accent
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Quickshell.execDetached(["python3", bar.homeDir + "/.hyprconf/hypr/scripts/py/audio-streams.py", "--toggle-mute", streamCol.modelData.id.toString()])
                                        streamRefreshTimer.restart()
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: streamCol.modelData.name
                                font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Medium
                                color: streamCol.modelData.muted ? Theme.muted : Theme.foreground
                                elide: Text.ElideRight
                            }

                            MonoText {
                                text: streamCol.modelData.muted ? "MUTED" : Math.round(streamCol.modelData.volume * 100) + "%"
                                font.pixelSize: 10; font.bold: true
                                color: streamCol.modelData.muted ? Theme.error : Theme.foreground
                            }
                        }

                        // App volume slider
                        Rectangle {
                            Layout.fillWidth: true
                            height: 6
                            radius: 3
                            color: Theme.alpha(Theme.surface, 0.90)

                            Rectangle {
                                width: parent.width * Math.max(0.0, Math.min(1.0, streamCol.modelData.volume))
                                height: parent.height
                                radius: 3
                                color: streamCol.modelData.muted ? Theme.error : Theme.accent
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                hoverEnabled: true
                                function applyPos(mx) {
                                    var pct = Math.max(0, Math.min(100, Math.round((mx / Math.max(1, width)) * 100)))
                                    Quickshell.execDetached(["python3", bar.homeDir + "/.hyprconf/hypr/scripts/py/audio-streams.py", "--set-vol", streamCol.modelData.id.toString(), pct.toString()])
                                    streamRefreshTimer.restart()
                                }
                                onClicked: mouse => applyPos(mouse.x)
                                onPositionChanged: mouse => { if (pressed) applyPos(mouse.x) }
                                onWheel: wheel => {
                                    var delta = wheel.angleDelta.y > 0 ? 5 : -5
                                    var newPct = Math.max(0, Math.min(150, Math.round(streamCol.modelData.volume * 100) + delta))
                                    Quickshell.execDetached(["python3", bar.homeDir + "/.hyprconf/hypr/scripts/py/audio-streams.py", "--set-vol", streamCol.modelData.id.toString(), newPct.toString()])
                                    streamRefreshTimer.restart()
                                }
                            }
                        }
                    }
                }
            }

            // ── AUDIO DEVICE SWITCHER ACCORDION ──────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                height: 28
                radius: 6
                color: devSwitchMouse.containsMouse ? Theme.alpha(Theme.surface, 0.95) : Theme.alpha(Theme.surface, 0.45)
                border.width: bar.showDeviceSwitcher ? 1 : 0
                border.color: Theme.accent
                Behavior on color { ColorAnimation { duration: 140 } }
                Behavior on border.color { ColorAnimation { duration: 140 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8; anchors.rightMargin: 8
                    spacing: 6

                    SvgIcon { name: "refresh"; size: 12; color: bar.showDeviceSwitcher ? Theme.accent : Theme.muted }
                    Text {
                        text: "AUDIO DEVICES"
                        font.family: "Outfit"; font.bold: true; font.pixelSize: 10; font.letterSpacing: 0.5
                        color: bar.showDeviceSwitcher ? Theme.accent : Theme.muted
                    }
                    Item { Layout.fillWidth: true }
                    SvgIcon {
                        name: "chevronDown"
                        size: 12
                        color: bar.showDeviceSwitcher ? Theme.accent : Theme.muted
                        rotation: bar.showDeviceSwitcher ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }
                }

                MouseArea {
                    id: devSwitchMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: {
                        bar.showDeviceSwitcher = !bar.showDeviceSwitcher
                        if (bar.showDeviceSwitcher) audioDevicesProc.running = true
                    }
                }
            }

            Timer {
                id: audioDeviceRefreshTimer
                interval: 150
                repeat: false
                onTriggered: audioDevicesProc.running = true
            }

            // Expanded Audio Device List (Output Sinks & Input Sources)
            ColumnLayout {
                Layout.fillWidth: true
                visible: bar.showDeviceSwitcher
                spacing: 8

                // Sinks (Output)
                Text {
                    text: "OUTPUT DESTINATION"
                    font.family: "Outfit"; font.pixelSize: 9; font.bold: true; color: Theme.muted; font.letterSpacing: 0.5
                }
                Repeater {
                    model: bar.audioSinks
                    delegate: Rectangle {
                        id: sinkItem
                        required property var modelData
                        Layout.fillWidth: true
                        height: 26
                        radius: 5
                        color: sinkItem.modelData.is_default
                            ? Theme.alpha(Theme.accent, 0.22)
                            : (sinkMouse.containsMouse ? Theme.alpha(Theme.surface, 0.8) : Theme.alpha(Theme.surface, 0.35))
                        border.width: sinkItem.modelData.is_default ? 1 : 0
                        border.color: Theme.accent

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8; anchors.rightMargin: 8
                            spacing: 6

                            Rectangle {
                                width: 6; height: 6; radius: 3
                                color: sinkItem.modelData.is_default ? Theme.accent : Theme.alpha(Theme.foreground, 0.25)
                            }
                            Text {
                                Layout.fillWidth: true
                                text: sinkItem.modelData.name
                                font.family: "Outfit"; font.pixelSize: 10
                                font.weight: sinkItem.modelData.is_default ? Font.Bold : Font.Normal
                                color: sinkItem.modelData.is_default ? Theme.accent : Theme.foreground
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: sinkMouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onClicked: {
                                Quickshell.execDetached(["wpctl", "set-default", sinkItem.modelData.id.toString()])
                                audioDeviceRefreshTimer.restart()
                            }
                        }
                    }
                }

                // Sources (Input)
                Text {
                    text: "INPUT SOURCE"
                    font.family: "Outfit"; font.pixelSize: 9; font.bold: true; color: Theme.muted; font.letterSpacing: 0.5
                    Layout.topMargin: 4
                }
                Repeater {
                    model: bar.audioSources
                    delegate: Rectangle {
                        id: srcItem
                        required property var modelData
                        Layout.fillWidth: true
                        height: 26
                        radius: 5
                        color: srcItem.modelData.is_default
                            ? Theme.alpha(Theme.accent, 0.22)
                            : (srcMouse.containsMouse ? Theme.alpha(Theme.surface, 0.8) : Theme.alpha(Theme.surface, 0.35))
                        border.width: srcItem.modelData.is_default ? 1 : 0
                        border.color: Theme.accent

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8; anchors.rightMargin: 8
                            spacing: 6

                            Rectangle {
                                width: 6; height: 6; radius: 3
                                color: srcItem.modelData.is_default ? Theme.accent : Theme.alpha(Theme.foreground, 0.25)
                            }
                            Text {
                                Layout.fillWidth: true
                                text: srcItem.modelData.name
                                font.family: "Outfit"; font.pixelSize: 10
                                font.weight: srcItem.modelData.is_default ? Font.Bold : Font.Normal
                                color: srcItem.modelData.is_default ? Theme.accent : Theme.foreground
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: srcMouse
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onClicked: {
                                Quickshell.execDetached(["wpctl", "set-default", srcItem.modelData.id.toString()])
                                audioDeviceRefreshTimer.restart()
                            }
                        }
                    }
                }
            }

            // Media Controls (if player active)
            ColumnLayout {
                Layout.fillWidth: true
                visible: bar.player !== null
                spacing: 6

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.alpha(Theme.foreground, 0.12) }

                MonoText {
                    Layout.fillWidth: true
                    text: (bar.player && bar.player.trackTitle) ? bar.player.trackTitle : "No media playing"
                    font.bold: true
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 12
                    ActionButton { icon: "prev"; label: ""; onClicked: if (bar.player) bar.player.previous() }
                    ActionButton {
                        icon: (bar.player && bar.player.playbackState === MprisPlaybackState.Playing) ? "pause" : "play"
                        label: ""
                        active: true
                        onClicked: if (bar.player) bar.player.togglePlaying()
                    }
                    ActionButton { icon: "next"; label: ""; onClicked: if (bar.player) bar.player.next() }
                }
            }
        }
    }

    // 11. NETWORK ACTIVITY & INDIVIDUAL APPS POPUP (Hover Dropdown on Internet Speed Meter)
    BarPopup {
        id: netPop
        trigger: bar.netTrigger
        popupWidth: 376
        surface: bar.surface
        align: "center"
        hoverOpen: true

        ColumnLayout {
            Layout.fillWidth: true
            Layout.maximumWidth: 340
            spacing: 10

            // Header Row: Network Icon, Title, Overall Throughput Badge, and Wi-Fi Button
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                SvgIcon { name: "wifi"; size: 14; color: Theme.accent }
                Text {
                    text: "NET ACTIVITY"
                    font.family: "Outfit"; font.bold: true; font.pixelSize: 11; font.letterSpacing: 0.5; color: Theme.muted
                }
                Item { Layout.fillWidth: true }

                Rectangle {
                    Layout.preferredHeight: 22
                    implicitWidth: netSumRow.implicitWidth + 12
                    radius: 6
                    color: Theme.alpha(Theme.surface, 0.75)
                    border.width: 0

                    RowLayout {
                        id: netSumRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text { text: "↓ " + bar.netDownStr; font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 9; font.bold: true; color: "#06b6d4" }
                        Text { text: "↑ " + bar.netUpStr; font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 9; font.bold: true; color: "#f59e0b" }
                    }
                }

                Rectangle {
                    Layout.preferredHeight: 22
                    implicitWidth: wifiMgrRow.implicitWidth + 12
                    radius: 6
                    color: wifiMgrMouse.containsMouse ? Theme.alpha(Theme.accent, 0.24) : Theme.alpha(Theme.accent, 0.14)
                    border.width: 1
                    border.color: Theme.alpha(Theme.accent, 0.35)
                    RowLayout {
                        id: wifiMgrRow
                        anchors.centerIn: parent
                        spacing: 4
                        SvgIcon { name: "wifi"; size: 11; color: Theme.accent }
                        Text { text: "Wi-Fi"; font.family: "Outfit"; font.pixelSize: 10; font.bold: true; color: Theme.accent }
                    }
                    MouseArea {
                        id: wifiMgrMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.toggleWifi()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.alpha(Theme.foreground, 0.10)
            }

            // Per-Process Bandwidth List
            ListView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(Math.max((bar.netProcesses ? bar.netProcesses.length : 0) * 36, 36), 220)
                model: bar.netProcesses || []
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds

                Item {
                    anchors.fill: parent
                    visible: !bar.netProcesses || bar.netProcesses.length === 0
                    Text {
                        anchors.centerIn: parent
                        text: "No active network connections"
                        font.family: "Outfit"; font.pixelSize: 11; color: Theme.muted
                    }
                }

                delegate: Rectangle {
                    id: procRowItem
                    required property var modelData
                    width: ListView.view.width
                    height: 32
                    radius: 6
                    color: procMouse.containsMouse ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.surface, 0.40)
                    border.width: 1
                    border.color: procMouse.containsMouse ? Theme.alpha(Theme.accent, 0.35) : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8; anchors.rightMargin: 8
                        spacing: 8

                        Rectangle {
                            width: 6; height: 6; radius: 3
                            color: procRowItem.modelData.active ? "#10b981" : Theme.alpha(Theme.foreground, 0.25)
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: procRowItem.modelData.name || procRowItem.modelData.raw_name || "Process"
                                font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold
                                color: Theme.foreground
                                elide: Text.ElideRight
                                width: parent.width
                            }
                            Text {
                                text: "PID " + procRowItem.modelData.pid + (procRowItem.modelData.ext_conns ? (" • " + procRowItem.modelData.ext_conns + " sockets") : "")
                                font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 9
                                color: Theme.muted
                            }
                        }

                        RowLayout {
                            spacing: 6
                            Text {
                                text: "↓ " + (procRowItem.modelData.down_str || "0 B/s")
                                font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 9; font.bold: true
                                color: (procRowItem.modelData.down_bps > 0) ? "#06b6d4" : Theme.alpha(Theme.foreground, 0.40)
                            }
                            Text {
                                text: "↑ " + (procRowItem.modelData.up_str || "0 B/s")
                                font.family: "JetBrainsMono Nerd Font, monospace"; font.pixelSize: 9; font.bold: true
                                color: (procRowItem.modelData.up_bps > 0) ? "#f59e0b" : Theme.alpha(Theme.foreground, 0.40)
                            }
                        }
                    }

                    MouseArea {
                        id: procMouse
                        anchors.fill: parent
                        hoverEnabled: true
                    }
                }
            }
        }
    }

    // 12. MEDIA DOWNLOADER POPUP
    BarPopup {
        id: mediaPop
        trigger: bar.mediaTrigger
        popupWidth: 340
        surface: bar.surface
        align: "right"
        hoverOpen: false

        property bool _mediaScriptExists: false
        property bool _mediaEntryOk: false
        readonly property bool mediaPluginInstalled: _mediaScriptExists && _mediaEntryOk

        FileView {
            id: barMediaScriptWatcher
            path: bar.homeDir + "/.local/share/hyprconf/plugins/media-downloader/bin/downloader.py"
            watchChanges: true
            onLoaded: mediaPop._mediaScriptExists = true
            onLoadFailed: mediaPop._mediaScriptExists = false
            onFileChanged: reload()
        }

        FileView {
            id: barMediaInstalledWatcher
            path: bar.homeDir + "/.local/share/hyprconf/plugins/installed.json"
            watchChanges: true
            onLoaded: {
                try {
                    var parsed = JSON.parse(text().trim() || "{}")
                    var entry = parsed["media-downloader"]
                    mediaPop._mediaEntryOk = Boolean(entry && entry.enabled !== false)
                } catch (e) {
                    mediaPop._mediaEntryOk = false
                }
            }
            onLoadFailed: mediaPop._mediaEntryOk = false
            onFileChanged: reload()
        }

        onShownChanged: {
            if (shown) {
                barMediaScriptWatcher.reload()
                barMediaInstalledWatcher.reload()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                SvgIcon { name: "download"; size: 24; color: Theme.accent }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    MonoText { text: "Media Downloader"; font.bold: true; font.pixelSize: 13 }
                    MonoText {
                        text: mediaPop.mediaPluginInstalled ? "1,800+ sites supported" : "Plugin not installed"
                        font.pixelSize: 10
                        color: mediaPop.mediaPluginInstalled ? Theme.muted : Theme.error
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                visible: !mediaPop.mediaPluginInstalled
                implicitHeight: missingMsgText.implicitHeight + 16
                radius: 10
                color: Theme.alpha(Theme.error, 0.12)
                border.width: 1
                border.color: Theme.alpha(Theme.error, 0.35)

                Text {
                    id: missingMsgText
                    anchors.fill: parent
                    anchors.margins: 8
                    text: "Media Downloader plugin is not installed. Install it from the Settings app."
                    color: Theme.foreground
                    font.family: "Outfit"
                    font.pixelSize: 11
                    wrapMode: Text.WordWrap
                }
            }

            ActionButton {
                Layout.fillWidth: true
                visible: !mediaPop.mediaPluginInstalled
                vertical: false
                icon: "settings"
                label: "Open Settings (Plugins)"
                active: true
                onClicked: {
                    mediaPop.close()
                    Quickshell.execDetached([bar.homeDir + "/.hyprconf/hypr/scripts/sh/qs-settings.sh", "--plugins"])
                }
            }

            ActionButton {
                Layout.fillWidth: true
                visible: mediaPop.mediaPluginInstalled
                vertical: false
                icon: "download"
                label: "Open Media Downloader Studio"
                active: true
                onClicked: {
                    mediaPop.close()
                    Quickshell.execDetached([bar.homeDir + "/.hyprconf/hypr/scripts/sh/qs-island.sh", "--media"])
                }
            }

            ActionButton {
                Layout.fillWidth: true
                visible: mediaPop.mediaPluginInstalled
                vertical: false
                icon: "folder"
                label: "Open Downloads Folder"
                active: false
                onClicked: {
                    mediaPop.close()
                    Quickshell.execDetached(["xdg-open", bar.homeDir + "/Downloads"])
                }
            }
        }
    }

    // 13. BLUETOOTH MANAGER POPUP (Shared Native BluetoothDialog — Lazy Loaded)
    BarPopup {
        id: bluetoothPop
        trigger: bar.bluetoothTrigger || bar.trayTrigger || bar.togglesTrigger
        popupWidth: 420
        padding: 0
        surface: bar.surface
        align: "right"
        hoverOpen: false

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 450

            Loader {
                anchors.fill: parent
                active: bluetoothPop.shown
                sourceComponent: Component {
                    IslandMod.BluetoothDialog {
                        anchors.fill: parent
                        isOpen: bluetoothPop.shown
                        onClosed: bluetoothPop.close()
                    }
                }
                onLoaded: {
                    if (item && bluetoothPop.shown) item.open()
                }
            }
        }
    }

    // 14. WI-FI NETWORK MANAGER POPUP (Shared Native WifiNetworkDialog — Lazy Loaded)
    BarPopup {
        id: wifiPop
        trigger: bar.netTrigger || bar.trayTrigger || bar.togglesTrigger
        popupWidth: 430
        padding: 0
        surface: bar.surface
        align: "right"
        hoverOpen: false

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 455

            Loader {
                anchors.fill: parent
                active: wifiPop.shown
                sourceComponent: Component {
                    IslandMod.WifiNetworkDialog {
                        anchors.fill: parent
                        isOpen: wifiPop.shown
                        onClosed: wifiPop.close()
                    }
                }
                onLoaded: {
                    if (item && wifiPop.shown) item.open()
                }
            }
        }
    }

    // 15. SCREEN RECORDER & CAPTURE STUDIO POPUP
    BarPopup {
        id: recorderPop
        trigger: bar.recorderTrigger || bar.trayTrigger || bar.togglesTrigger
        popupWidth: 320
        surface: bar.surface
        align: "right"
        hoverOpen: false

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                SvgIcon { name: "video"; size: 15; color: bar.recorderActive ? "#ef4444" : Theme.accent }
                MonoText {
                    text: bar.recorderActive ? "RECORDING ACTIVE" : "SCREEN RECORDER"
                    font.bold: true
                    font.pixelSize: 11
                    color: bar.recorderActive ? "#ef4444" : Theme.muted
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    height: 18
                    implicitWidth: recBkLbl.implicitWidth + 10
                    radius: 5
                    color: Theme.alpha(Theme.surface, 0.75)
                    Text {
                        id: recBkLbl
                        anchors.centerIn: parent
                        text: bar.recorderBackend === "none" ? "NO BACKEND" : bar.recorderBackend
                        font.family: "JetBrainsMono Nerd Font, monospace"
                        font.pixelSize: 9
                        color: bar.recorderBackend === "none" ? "#f59e0b" : Theme.accent
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                visible: bar.recorderBackend === "none"
                radius: 8
                implicitHeight: recWarnTxt.implicitHeight + 12
                color: Theme.alpha("#f59e0b", 0.12)
                border.width: 1
                border.color: Theme.alpha("#f59e0b", 0.35)
                Text {
                    id: recWarnTxt
                    anchors.fill: parent
                    anchors.margins: 6
                    wrapMode: Text.WordWrap
                    text: "Install wf-recorder or gpu-screen-recorder to capture video."
                    font.family: "Outfit"; font.pixelSize: 10; color: "#f59e0b"
                }
            }

            ActionButton {
                Layout.fillWidth: true
                vertical: false
                icon: bar.recorderAudio ? "volume" : "volumeMute"
                label: bar.recorderAudio ? "System Audio: Enabled" : "System Audio: Muted"
                active: bar.recorderAudio
                onClicked: bar.recorderAudio = !bar.recorderAudio
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ActionButton {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    vertical: false
                    icon: "desktop"
                    label: "Full Screen"
                    active: true
                    onClicked: {
                        recorderPop.close()
                        var flag = bar.recorderAudio ? "--audio" : "--no-audio"
                        Quickshell.execDetached(["bash", bar.homeDir + "/.hyprconf/hypr/scripts/sh/screenrecord.sh", "--start", "--screen", flag])
                    }
                }
                ActionButton {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    vertical: false
                    icon: "camera"
                    label: "Region"
                    active: false
                    onClicked: {
                        recorderPop.close()
                        var flag = bar.recorderAudio ? "--audio" : "--no-audio"
                        Quickshell.execDetached(["bash", bar.homeDir + "/.hyprconf/hypr/scripts/sh/screenrecord.sh", "--start", "--area", flag])
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ActionButton {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    vertical: false
                    icon: "camera"
                    label: "Screenshot"
                    active: false
                    onClicked: {
                        recorderPop.close()
                        Quickshell.execDetached([bar.homeDir + "/.hyprconf/hypr/scripts/sh/qs-screenshot.sh"])
                    }
                }
                ActionButton {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    vertical: false
                    icon: "folder"
                    label: "Recordings"
                    active: false
                    onClicked: {
                        recorderPop.close()
                        Quickshell.execDetached(["xdg-open", bar.homeDir + "/Videos/Recordings"])
                    }
                }
            }
        }
    }

    // 11. POWER & SESSION MENU (Centered Obsidian Modal)
    BarPowerMenu {
        id: rightPowerMenu
        bar: bar
    }

    // ================================================================
    // 12. ON-SCREEN DISPLAY (OSD) & NOTIFICATION TOAST
    // ================================================================
    BarOSD {
        id: osd
        bar: bar
    }

    BarNotificationToast {
        id: notifToast
        bar: bar
    }
}
