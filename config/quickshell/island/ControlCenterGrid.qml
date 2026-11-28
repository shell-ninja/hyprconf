import QtQuick
import Quickshell
import Quickshell.Io
import "."
import "./effects_mod" as Effects

Item {
    id: root

    implicitWidth: 444
    implicitHeight: Math.max(48, computedHeight)
    height: implicitHeight

    property var gridItems: []
    property int configRevision: 0
    property int columns: 4
    property real spacing: 8
    property real rowHeight: 50
    property bool active: false

    readonly property var activeGridModel: {
        var _rev = root.configRevision
        var list = root.gridItems || []
        var res = []
        for (var i = 0; i < list.length; i++) {
            res.push(list[i])
        }
        return res
    }

    // External controls & bindings
    property int currentBrightness: 50
    property int currentVolume: 50
    property bool isMuted: false

    signal brightnessChanged(int val)
    signal volumeChanged(int val)
    signal muteToggled()
    signal openWifiDialogRequested()
    signal openEthernetDialogRequested()
    signal openBluetoothDialogRequested()
    signal openAudioMixerRequested()
    signal openNightLightDialogRequested()
    signal openCaffeineDialogRequested()
    signal cycleSystemModeRequested()

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    function tintSvg(rawTemplate, strokeCol) {
        return svgUrl(rawTemplate.replace(/currentColor/g, strokeCol))
    }

    readonly property string ethernetRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 4h16c1.1 0 2 .9 2 2v10c0 1.1-.9 2-2 2h-4v2h2v2H6v-2h2v-2H4c-1.1 0-2-.9-2-2V6c0-1.1.9-2 2-2z"/><path d="M7 9h2v4H7zM11 9h2v4h-2zM15 9h2v4h-2z"/></svg>'
    readonly property string chevronRightRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 18 15 12 9 6"/></svg>'
    readonly property string wifiDisabledRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="1" y1="1" x2="23" y2="23"/><path d="M16.72 11.06A10.94 10.94 0 0 1 19 12.55"/><path d="M5 12.55a10.94 10.94 0 0 1 5.17-2.39"/><path d="M10.71 5.05A16 16 0 0 1 22.58 9"/><path d="M1.42 9a15.91 15.91 0 0 1 4.7-2.88"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1.2" fill="currentColor"/></svg>'
    readonly property string wifiHighRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1.2" fill="currentColor"/></svg>'
    readonly property string wifiMidRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1.2" fill="currentColor"/></svg>'
    readonly property string wifiLowRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1.2" fill="currentColor"/></svg>'
    readonly property string wifiMinRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="20" r="1.8" fill="currentColor"/></svg>'

    function getWifiSvg(signal, isEnabled, strokeCol) {
        var raw = root.wifiMinRaw
        if (!isEnabled) raw = root.wifiDisabledRaw
        else if (signal >= 75) raw = root.wifiHighRaw
        else if (signal >= 50) raw = root.wifiMidRaw
        else if (signal >= 25) raw = root.wifiLowRaw
        return tintSvg(raw, strokeCol)
    }

    readonly property string btRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6.5 6.5 17.5 17.5 12 23 12 1 17.5 6.5 6.5 17.5"/></svg>'
    readonly property string coffeeRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8h1a4 4 0 0 1 0 8h-1"/><path d="M2 8h16v9a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4V8z"/><line x1="6" y1="1" x2="6" y2="4"/><line x1="10" y1="1" x2="10" y2="4"/><line x1="14" y1="1" x2="14" y2="4"/></svg>'
    readonly property string moonRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>'
    readonly property string dndRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M13.73 21a2 2 0 0 1-3.46 0"/><path d="M18.63 13A17.89 17.89 0 0 1 18 8"/><path d="M6.26 6.26A5.86 5.86 0 0 0 6 8c0 7-3 9-3 9h14"/><line x1="1" y1="1" x2="23" y2="23"/></svg>'
    readonly property string perfRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m12 14 4-4"/><path d="M3.34 19a10 10 0 1 1 17.32 0"/></svg>'
    readonly property string gameRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="6" x2="10" y1="12" y2="12"/><line x1="8" x2="8" y1="10" y2="14"/><line x1="15" x2="15.01" y1="13" y2="13"/><line x1="18" x2="18.01" y1="11" y2="11"/><path d="M17.32 5H6.68a4 4 0 0 0-3.98 3.59C2.6 9.42 2 14.46 2 16a3 3 0 0 0 3 3c1 0 1.5-.5 2-1l1.41-1.41A2 2 0 0 1 9.83 16h4.34a2 2 0 0 1 1.41.59L17 18c.5.5 1 1 2 1a3 3 0 0 0 3-3c0-1.55-.6-6.58-.69-7.26A4 4 0 0 0 17.32 5z"/></svg>'
    readonly property string muteRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line x1="23" y1="9" x2="17" y2="15"/><line x1="17" y1="9" x2="23" y2="15"/></svg>'
    readonly property string lockRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="11" width="18" height="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/></svg>'
    readonly property string wallpaperRaw: '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><circle cx="8.5" cy="8.5" r="1.5"/><polyline points="21 15 16 10 5 21"/></svg>'

    readonly property string volumeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14M15.54 8.46a5 5 0 0 1 0 7.07"/></svg>')
    readonly property string muteSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.error + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line x1="23" y1="9" x2="17" y2="15"/><line x1="17" y1="9" x2="23" y2="15"/></svg>')
    readonly property string brightnessSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg>')

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    // ── STATES & WORKERS ──────────────────────────────────────────────────────
    property bool networkConnected: false
    property string networkType: "none"
    property string networkName: "Wi-Fi"
    property int wifiSignal: 0
    property bool wifiActive: true
    readonly property bool isNetworkActive: networkConnected || (networkType === "wifi" && wifiActive)
    property bool btActive: true
    property string btConnectedName: ""
    property int btRefreshTick: 0
    onBtRefreshTickChanged: {
        if (btRefreshTick > 0) {
            btReader.running = false
            btReader.running = true
        }
    }
    property int quickStateRefreshTick: 0
    onQuickStateRefreshTickChanged: {
        if (quickStateRefreshTick > 0) {
            caffeineReader.running = false
            caffeineReader.running = true
            nightLightReader.running = false
            nightLightReader.running = true
        }
    }
    property bool caffeineActive: false
    property string nightLightMode: "off"
    property bool dndActive: false
    property string perfMode: "performance"
    property int systemMode: 0

    Process { id: toggleCmd }

    Process {
        id: caffeineReader
        command: [root.homeDir + "/.hyprconf/hypr/scripts/sh/caffeine-manager.sh", "get"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (text && text.trim().length > 0) root.caffeineActive = (text.trim() === "on")
            }
        }
    }

    Process {
        id: nightLightReader
        command: [root.homeDir + "/.hyprconf/hypr/scripts/sh/hyprsunset-manager.sh", "get"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (text && text.trim().length > 0) {
                    var m = text.trim()
                    if (m === "off" || m === "on" || m === "scheduled" || m === "auto" || m === "manual") {
                        root.nightLightMode = (m === "auto" || m === "manual") ? "scheduled" : m
                    }
                }
            }
        }
    }

    Process {
        id: dndReader
        command: ["bash", "-c", "grep -q '\"dnd\":\\s*true' ~/.hyprconf/hypr/.cache/dnd_state.json 2>/dev/null && echo on || echo off"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (text) root.dndActive = (text.trim() === "on")
            }
        }
    }

    Process {
        id: perfReader
        command: ["powerprofilesctl", "get"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (text && text.trim().length > 0) {
                    var m = text.trim()
                    if (m === "performance" || m === "balanced" || m === "power-saver") root.perfMode = m
                }
            }
        }
    }

    Process {
        id: statusReader
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "status"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (!text || text.trim().length === 0) return
                try {
                    var data = JSON.parse(text.trim())
                    root.networkConnected = data.connected
                    root.networkType = data.type || "none"
                    root.networkName = data.name || "Network"
                    root.wifiSignal = data.signal || 0
                    root.wifiActive = (data.wifi_enabled !== undefined) ? data.wifi_enabled : true
                } catch (e) {}
            }
        }
    }

    Process {
        id: btReader
        command: ["bash", "-c", "pwr=$(bluetoothctl show 2>/dev/null | grep -c 'Powered: yes'); dev=$(bluetoothctl devices Connected 2>/dev/null | head -n1 | cut -d' ' -f3-); echo \"${pwr}|${dev}\""]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (!text) return
                var parts = text.trim().split("|")
                var cnt = parseInt(parts[0], 10)
                root.btActive = (!isNaN(cnt) && cnt > 0)
                root.btConnectedName = (parts.length > 1 && root.btActive) ? parts.slice(1).join("|").trim() : ""
            }
        }
    }

    Timer {
        interval: 4000
        running: root.active
        repeat: true
        onTriggered: {
            if (!statusReader.running) statusReader.running = true
            if (!btReader.running) btReader.running = true
            if (!caffeineReader.running) caffeineReader.running = true
            if (!nightLightReader.running) nightLightReader.running = true
            if (!dndReader.running) dndReader.running = true
            if (!perfReader.running) perfReader.running = true
        }
    }

    function toggleBt() {
        var next = !root.btActive
        root.btActive = next
        Quickshell.execDetached(["bluetoothctl", "power", next ? "on" : "off"])
    }

    function toggleCaffeine() {
        var next = !root.caffeineActive
        root.caffeineActive = next
        Quickshell.execDetached([root.homeDir + "/.hyprconf/hypr/scripts/sh/caffeine-manager.sh", "set", next ? "on" : "off"])
    }

    function toggleNightLight() {
        var next = "off"
        if (root.nightLightMode === "off") next = "on"
        else if (root.nightLightMode === "on") next = "scheduled"
        else next = "off"
        root.nightLightMode = next
        Quickshell.execDetached([root.homeDir + "/.hyprconf/hypr/scripts/sh/hyprsunset-manager.sh", "set", next])
    }

    function toggleDnd() {
        var next = !root.dndActive
        root.dndActive = next
        var pyCode = "import json, os\n" +
                     "p = os.path.expanduser('~/.hyprconf/hypr/.cache/dnd_state.json')\n" +
                     "os.makedirs(os.path.dirname(p), exist_ok=True)\n" +
                     "with open(p, 'w') as f:\n" +
                     "    json.dump({'dnd': " + (next ? "True" : "False") + "}, f)\n"
        Quickshell.execDetached(["python3", "-c", pyCode])
    }

    function togglePerformance() {
        var next = "balanced"
        if (root.perfMode === "performance") next = "balanced"
        else if (root.perfMode === "balanced") next = "power-saver"
        else next = "performance"
        root.perfMode = next
        Quickshell.execDetached(["powerprofilesctl", "set", next])
    }

    function executeLock() {
        Quickshell.execDetached(["bash", root.homeDir + "/.hyprconf/hypr/scripts/sh/qs-lock.sh"])
    }

    function executeWallpaper() {
        Quickshell.execDetached(["bash", root.homeDir + "/.hyprconf/hypr/scripts/sh/Wallpaper.sh"])
    }

    // ── GEOMETRY COMPUTATION ─────────────────────────────────────────────────
    function isItemVerticalSlider(it) {
        if (!it || it.enabled === false) return false
        var isSlider = (it.type === "slider" || it.id === "brightness" || it.id === "volume")
        if (!isSlider) return false
        var orient = (it.orientation && it.orientation.length > 0)
            ? it.orientation
            : ((it.colSpan || 1) > (it.rowSpan || 1) ? "horizontal" : "vertical")
        return orient === "vertical"
    }

    readonly property var colGeometry: {
        var _rev = root.configRevision
        var totalW = root.width > 0 ? root.width : 444
        var list = root.gridItems || []

        var vertSliderCols = [false, false, false, false]
        var vertCount = 0
        for (var i = 0; i < list.length; i++) {
            var it = list[i]
            if (root.isItemVerticalSlider(it)) {
                var cx = it.x || 0
                if (cx >= 0 && cx < 4 && !vertSliderCols[cx]) {
                    vertSliderCols[cx] = true
                    vertCount++
                }
            }
        }

        var widths = [0, 0, 0, 0]
        var xPositions = [0, 0, 0, 0]

        if (vertCount === 0) {
            // Uniform 4-column distribution (e.g. all horizontal sliders or standard tiles)
            var sp = 8
            var cw = (totalW - 3 * sp) / 4
            for (var c = 0; c < 4; c++) {
                widths[c] = cw
                xPositions[c] = c * (cw + sp)
            }
        } else if (vertCount === 2 && vertSliderCols[2] && vertSliderCols[3]) {
            // Sleek Futuristic HUD Layout: Toggles in col 0 & 1 (151px), Sliders in col 2 & 3 (58px)
            // 151 + 8 + 151 + 10 + 58 + 8 + 58 = 444px
            var sliderW = 58
            var toggleGap = 8
            var middleGap = 10
            var sliderGap = 8
            var totalFixed = sliderW * 2 + toggleGap + middleGap + sliderGap
            var toggleW = Math.max(80, (totalW - totalFixed) / 2)

            widths[0] = toggleW
            xPositions[0] = 0

            widths[1] = toggleW
            xPositions[1] = toggleW + toggleGap

            widths[2] = sliderW
            xPositions[2] = xPositions[1] + toggleW + middleGap

            widths[3] = sliderW
            xPositions[3] = xPositions[2] + sliderW + sliderGap
        } else {
            // Adaptive layout for arbitrary vertical slider positions
            var sW = 58
            var genSp = 8
            var otherCount = 4 - vertCount
            var remainingW = totalW - (vertCount * sW) - (3 * genSp)
            var otherW = otherCount > 0 ? Math.max(80, remainingW / otherCount) : sW

            var curX = 0
            for (var col = 0; col < 4; col++) {
                var w = vertSliderCols[col] ? sW : otherW
                widths[col] = w
                xPositions[col] = curX
                curX += w + genSp
            }
        }

        return { "widths": widths, "x": xPositions }
    }

    function getCellX(xCol) {
        var geo = root.colGeometry
        var c = Math.max(0, Math.min(3, xCol || 0))
        return geo.x[c]
    }

    function getCellWidth(xCol, colSpan) {
        var geo = root.colGeometry
        var cStart = Math.max(0, Math.min(3, xCol || 0))
        var cSpan = Math.max(1, Math.min(4 - cStart, colSpan || 1))
        var cEnd = cStart + cSpan - 1
        return (geo.x[cEnd] + geo.widths[cEnd]) - geo.x[cStart]
    }

    readonly property real computedHeight: {
        var _rev = root.configRevision
        var maxBottom = 0
        var list = root.gridItems || []
        for (var i = 0; i < list.length; i++) {
            var item = list[i]
            if (item && item.enabled !== false) {
                var rSpan = item.rowSpan || 1
                var yPos = item.y || 0
                var bottom = (yPos + rSpan) * (root.rowHeight + root.spacing) - root.spacing
                if (bottom > maxBottom) maxBottom = bottom
            }
        }
        return maxBottom > 0 ? maxBottom : (3 * (root.rowHeight + root.spacing) - root.spacing)
    }

    // ── REPEATER FOR ACTIVE GRID ITEMS ───────────────────────────────────────
    Repeater {
        model: root.activeGridModel

        delegate: Item {
            id: gridCell
            property var itemData: modelData
            property bool isItemEnabled: itemData && (itemData.enabled !== false)

            visible: isItemEnabled
            x: root.getCellX(itemData ? (itemData.x || 0) : 0)
            y: (itemData ? (itemData.y || 0) : 0) * (root.rowHeight + root.spacing)

            readonly property int cSpan: (itemData && itemData.colSpan) ? itemData.colSpan : 1
            readonly property int rSpan: (itemData && itemData.rowSpan) ? itemData.rowSpan : 1

            width: root.getCellWidth(itemData ? (itemData.x || 0) : 0, gridCell.cSpan)
            height: rSpan * root.rowHeight + (rSpan - 1) * root.spacing

            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            // ── TYPE: SLIDERS (Brightness & Volume) ──────────────────────────
            Loader {
                anchors.fill: parent
                active: gridCell.isItemEnabled && (itemData.type === "slider" || itemData.id === "brightness" || itemData.id === "volume")
                sourceComponent: Component {
                    VerticalSlider {
                        anchors.fill: parent
                        colSpan: gridCell.cSpan
                        rowSpan: gridCell.rSpan
                        orientation: (itemData.orientation && itemData.orientation.length > 0)
                            ? itemData.orientation
                            : (gridCell.cSpan > gridCell.rSpan ? "horizontal" : "vertical")

                        title: itemData.id === "brightness" ? "Brightness" : (itemData.id === "volume" ? "Volume" : (itemData.name || "Level"))
                        value: itemData.id === "brightness" ? root.currentBrightness : root.currentVolume
                        isMuted: itemData.id === "volume" ? root.isMuted : false
                        showMixerBadge: itemData.id === "volume"
                        fillColor: itemData.id === "brightness" ? Theme.primary : Theme.accent
                        iconSvg: itemData.id === "brightness"
                            ? root.brightnessSvg
                            : (root.isMuted ? root.muteSvg : root.volumeSvg)

                        onSliderMoved: function(newVal) {
                            if (itemData.id === "brightness") root.brightnessChanged(newVal)
                            else if (itemData.id === "volume") root.volumeChanged(newVal)
                        }

                        onIconClicked: {
                            if (itemData.id === "volume") root.muteToggled()
                        }

                        onRightClicked: {
                            if (itemData.id === "volume") root.openAudioMixerRequested()
                        }

                        onMixerRequested: {
                            if (itemData.id === "volume") root.openAudioMixerRequested()
                        }
                    }
                }
            }

            // ── TYPE: TOGGLE TILES (FUTURISTIC OBSIDIAN HUD GLASS) ──────────
            Loader {
                anchors.fill: parent
                active: gridCell.isItemEnabled && (itemData.type !== "slider" && itemData.id !== "brightness" && itemData.id !== "volume")
                sourceComponent: Component {
                    Rectangle {
                        id: tileCard
                        anchors.fill: parent
                        radius: 13
                        clip: true

                        Effects.SpotlightBorder {
                            cornerRadius: 13
                            borderWidth: 1.4
                            spotRadius: 115
                            proximityMargin: 16
                            glowColor: Theme.foreground
                        }

                        readonly property string tileId: itemData.id || ""
                        readonly property bool isWide: gridCell.cSpan >= 2

                        readonly property bool isTileActive: {
                            if (tileId === "network") return root.isNetworkActive
                            if (tileId === "bluetooth") return root.btActive
                            if (tileId === "caffeine") return root.caffeineActive
                            if (tileId === "nightlight") return root.nightLightMode === "on"
                            if (tileId === "dnd") return root.dndActive
                            if (tileId === "performance") return root.perfMode === "performance"
                            if (tileId === "gamemode") return root.systemMode === 1
                            if (tileId === "mute") return root.isMuted
                            return false
                        }

                        readonly property bool isTileSemi: {
                            if (tileId === "nightlight") return root.nightLightMode === "scheduled"
                            if (tileId === "performance") return root.perfMode === "balanced"
                            return false
                        }

                        color: isTileActive
                            ? Theme.alpha(Theme.accent, tileMouse.containsMouse ? 0.22 : 0.15)
                            : (isTileSemi
                                ? Theme.alpha(Theme.secondary, tileMouse.containsMouse ? 0.20 : 0.14)
                                : (tileMouse.containsMouse ? Theme.alpha(Theme.surface, 0.68) : Theme.alpha(Theme.surface, 0.44)))

                        border.color: isTileActive
                            ? Theme.alpha(Theme.accent, tileMouse.containsMouse ? 0.65 : 0.44)
                            : (isTileSemi
                                ? Theme.alpha(Theme.secondary, tileMouse.containsMouse ? 0.60 : 0.42)
                                : (tileMouse.containsMouse ? Theme.alpha(Theme.accent, 0.28) : Theme.alpha(Theme.foreground, 0.07)))
                        border.width: 1
                        scale: tileMouse.pressed ? 0.96 : (tileMouse.containsMouse ? 1.015 : 1.0)

                        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Behavior on border.color { ColorAnimation { duration: 140 } }

                        GlassRim {
                            horizontalInset: 10
                            peakOpacity: tileCard.isTileActive ? 0.85 : 0.40
                        }

                        readonly property string strokeCol: tileCard.isTileActive
                            ? Theme.accent
                            : (tileCard.isTileSemi ? Theme.secondary : Theme.alpha(Theme.foreground, 0.78))

                        // Icon Resolver
                        readonly property string tileIconSvg: {
                            if (tileId === "network") {
                                return (root.networkType === "ethernet")
                                    ? root.tintSvg(root.ethernetRaw, tileCard.strokeCol)
                                    : root.getWifiSvg(root.wifiSignal, root.wifiActive, tileCard.strokeCol)
                            }
                            if (tileId === "bluetooth") return root.tintSvg(root.btRaw, tileCard.strokeCol)
                            if (tileId === "caffeine") return root.tintSvg(root.coffeeRaw, tileCard.strokeCol)
                            if (tileId === "nightlight") return root.tintSvg(root.moonRaw, tileCard.strokeCol)
                            if (tileId === "dnd") return root.tintSvg(root.dndRaw, tileCard.strokeCol)
                            if (tileId === "performance") return root.tintSvg(root.perfRaw, tileCard.strokeCol)
                            if (tileId === "gamemode") return root.tintSvg(root.gameRaw, tileCard.strokeCol)
                            if (tileId === "mute") return root.tintSvg(root.muteRaw, tileCard.strokeCol)
                            if (tileId === "wallpaper") return root.tintSvg(root.wallpaperRaw, tileCard.strokeCol)
                            if (tileId === "lock") return root.tintSvg(root.lockRaw, tileCard.strokeCol)
                            return root.tintSvg(root.perfRaw, tileCard.strokeCol)
                        }

                        readonly property string tileTitle: {
                            if (tileId === "network") return (root.networkType === "ethernet" ? "Ethernet" : (isWide ? root.networkName : "Wi-Fi"))
                            if (tileId === "bluetooth") return "Bluetooth"
                            if (tileId === "caffeine") return "Caffeine"
                            if (tileId === "nightlight") return "Night Light"
                            if (tileId === "dnd") return "DND"
                            if (tileId === "performance") return "Power"
                            if (tileId === "gamemode") return "Game Mode"
                            if (tileId === "mute") return "Mute"
                            if (tileId === "wallpaper") return "Wallpaper"
                            if (tileId === "lock") return "Lock"
                            return itemData.name || "Toggle"
                        }

                        readonly property string tileSubtitle: {
                            if (tileId === "caffeine") return root.caffeineActive ? "Awake" : "Standby"
                            if (tileId === "nightlight") return root.nightLightMode === "on" ? "Active" : (root.nightLightMode === "scheduled" ? "Auto" : "Off")
                            if (tileId === "bluetooth") return root.btActive ? (root.btConnectedName.length > 0 ? root.btConnectedName : "Active") : "Off"
                            if (tileId === "network") return root.networkConnected ? (root.networkType === "ethernet" ? "Wired" : (isWide ? "Connected" : root.networkName)) : "Off"
                            if (tileId === "dnd") return root.dndActive ? "Silenced" : "Normal"
                            if (tileId === "performance") {
                                return root.perfMode === "performance" ? "Performance" : (root.perfMode === "balanced" ? "Balanced" : "Eco")
                            }
                            if (tileId === "gamemode") return root.systemMode === 1 ? "Active" : "Standard"
                            if (tileId === "mute") return root.isMuted ? "Muted" : "Audio On"
                            return ""
                        }

                        // Top-right micro LED telemetry pip
                        Rectangle {
                            visible: !(isWide && tileId === "network") && tileId !== "bluetooth" && tileId !== "nightlight" && tileId !== "caffeine"
                            anchors.top: parent.top
                            anchors.topMargin: 8
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            width: 5
                            height: 5
                            radius: 2.5
                            color: tileCard.isTileActive
                                ? Theme.accent
                                : (tileCard.isTileSemi ? Theme.secondary : Theme.alpha(Theme.foreground, 0.14))
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }

                        // Left-aligned Icon Well + Dual-Line Telemetry Layout
                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 9
                            anchors.right: ((isWide && tileId === "network") || tileId === "bluetooth" || tileId === "nightlight" || tileId === "caffeine") ? chevronBox.left : parent.right
                            anchors.rightMargin: ((isWide && tileId === "network") || tileId === "bluetooth" || tileId === "nightlight" || tileId === "caffeine") ? 4 : 14
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 9

                            Rectangle {
                                id: iconWell
                                width: 28
                                height: 28
                                radius: 8
                                anchors.verticalCenter: parent.verticalCenter
                                color: tileCard.isTileActive
                                    ? Theme.alpha(Theme.accent, 0.20)
                                    : (tileCard.isTileSemi ? Theme.alpha(Theme.secondary, 0.20) : Theme.alpha(Theme.foreground, 0.06))
                                Behavior on color { ColorAnimation { duration: 140 } }

                                Image {
                                    anchors.centerIn: parent
                                    width: 14
                                    height: 14
                                    sourceSize: Qt.size(28, 28)
                                    source: tileCard.tileIconSvg
                                }
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(40, parent.width - iconWell.width - parent.spacing)
                                spacing: 1

                                Text {
                                    text: tileCard.tileTitle
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: (tileCard.isTileActive || tileCard.isTileSemi) ? Theme.foreground : Theme.alpha(Theme.foreground, 0.88)
                                    elide: Text.ElideRight
                                    width: parent.width
                                }

                                Text {
                                    visible: tileCard.tileSubtitle.length > 0
                                    text: tileCard.tileSubtitle
                                    font.family: "Outfit"
                                    font.pixelSize: 9
                                    font.weight: Font.Medium
                                    color: tileCard.isTileActive
                                        ? Theme.alpha(Theme.accent, 0.92)
                                        : (tileCard.isTileSemi ? Theme.alpha(Theme.secondary, 0.92) : Theme.alpha(Theme.foreground, 0.45))
                                    elide: Text.ElideRight
                                    width: parent.width
                                }
                            }
                        }

                        // Right chevron arrow for Network (when wide), Bluetooth, Night Light, and Caffeine
                        Rectangle {
                            id: chevronBox
                            visible: (isWide && tileId === "network") || tileId === "bluetooth" || tileId === "nightlight" || tileId === "caffeine"
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24
                            radius: 12
                            color: chevronMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : "transparent"

                            Image {
                                anchors.centerIn: parent
                                width: 12; height: 12
                                sourceSize: Qt.size(24, 24)
                                source: root.tintSvg(root.chevronRightRaw, tileCard.strokeCol)
                            }

                            MouseArea {
                                id: chevronMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (tileId === "bluetooth") {
                                        root.openBluetoothDialogRequested()
                                    } else if (tileId === "nightlight") {
                                        root.openNightLightDialogRequested()
                                    } else if (tileId === "caffeine") {
                                        root.openCaffeineDialogRequested()
                                    } else if (root.networkType === "ethernet") {
                                        root.openEthernetDialogRequested()
                                    } else {
                                        root.openWifiDialogRequested()
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.RightButton) {
                                    if (tileId === "bluetooth") {
                                        root.toggleBt()
                                    } else if (tileId === "caffeine") {
                                        root.toggleCaffeine()
                                    } else if (tileId === "nightlight") {
                                        root.toggleNightLight()
                                    } else if (tileId === "mute") {
                                        root.openAudioMixerRequested()
                                    } else if (tileId === "network") {
                                        if (root.networkType === "ethernet") root.openEthernetDialogRequested()
                                        else root.openWifiDialogRequested()
                                    }
                                    return
                                }
                                if (tileId === "network") {
                                    if (root.networkType === "ethernet") {
                                        root.openEthernetDialogRequested()
                                    } else {
                                        root.openWifiDialogRequested()
                                    }
                                } else if (tileId === "bluetooth") {
                                    root.openBluetoothDialogRequested()
                                } else if (tileId === "caffeine") {
                                    root.openCaffeineDialogRequested()
                                } else if (tileId === "nightlight") {
                                    root.openNightLightDialogRequested()
                                } else if (tileId === "dnd") {
                                    root.toggleDnd()
                                } else if (tileId === "performance") {
                                    root.togglePerformance()
                                } else if (tileId === "gamemode") {
                                    root.cycleSystemModeRequested()
                                } else if (tileId === "mute") {
                                    root.muteToggled()
                                } else if (tileId === "wallpaper") {
                                    root.executeWallpaper()
                                } else if (tileId === "lock") {
                                    root.executeLock()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
