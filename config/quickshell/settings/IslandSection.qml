import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import "."

Item {
    id: root
    anchors.fill: parent

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string soundSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + (root.activeTab === 0 ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)) + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M11 5L6 9H2v6h4l5 4V5z"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14M15.54 8.46a5 5 0 0 1 0 7.07"/></svg>')
    readonly property string islandSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="6" width="16" height="6" rx="3"/><line x1="8" y1="16" x2="8" y2="18"/><line x1="12" y1="15" x2="12" y2="19"/><line x1="16" y1="16" x2="16" y2="18"/></svg>')
    readonly property string eyeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M2 12s3-7 10-7 10 7 10 7-3 7-10 7-10-7-10-7Z"/><circle cx="12" cy="12" r="3"/></svg>')
    readonly property string saveSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.on_primary + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z"/><polyline points="17 21 17 13 7 13 7 21"/><polyline points="7 3 7 8 15 8"/></svg>')
    readonly property string playSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="' + Theme.accent + '" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="5 3 19 12 5 21 5 3"/></svg>')
    readonly property string pauseSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="' + Theme.accent + '" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="6" y="4" width="4" height="16"/><rect x="14" y="4" width="4" height="16"/></svg>')
    readonly property string layoutTabSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + (root.activeTab === 1 ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)) + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="3" y1="9" x2="21" y2="9"/><line x1="9" y1="21" x2="9" y2="9"/></svg>')

    // ── Local Configuration State ───────────────────────────────────────────
    property int activeTab: (Quickshell.env("QS_ISLAND_TAB") === "control_center" || Quickshell.env("QS_SETTINGS_ISLAND_TAB") === "control_center") ? 1 : 0 // 0: Visualizer & Dynamics, 1: Control Center Studio
    property string islandPosition: "top"
    property bool islandAutoHide: false
    property string islandStyle: "prism_blade" // "prism_blade", "orbital", "minimal_rail"
    property real islandOpacity: 0.84
    property bool islandBlurEnabled: true
    property real islandBlurIgnoreAlpha: 0.20
    property bool matrixStreamEnabled: false
    property bool visualizerEnabled: true
    property int visualizerBarCount: 8
    property string visualizerStyle: "wave"
    property bool visualizerMoveOnHover: true
    property bool showWeatherPage: true
    property bool showStatusPage: true
    property bool swapSidePages: false
    property bool pillWorkspaces: true
    property bool pillClock: true
    property bool pillBattery: true
    property bool pillVolume: true
    property bool pillNotifications: true

    property bool localIslandDirty: false
    readonly property bool isDirty: localIslandDirty || (Boolean(ccSection) && ccSection.isDirty)

    onIsDirtyChanged: {
        if (typeof window !== "undefined" && window && window.activeRootNav === 1) {
            window.isDirty = root.isDirty
        }
    }
    property bool isSimulating: true
    property var simulatedFrequencies: [0.35, 0.65, 0.90, 0.72, 0.45, 0.85, 0.60, 0.30, 0.40, 0.75, 0.88, 0.62, 0.50, 0.78, 0.64, 0.28]

    // ── Simulation Timer for Live Preview ───────────────────────────────────
    property real simPhase: 0.0
    Timer {
        id: simTimer
        interval: 40
        repeat: true
        running: root.isSimulating && root.visible && (typeof window === "undefined" || !window || window.activeRootNav === 1)
        onTriggered: {
            root.simPhase += 0.12
            var arr = []
            for (var i = 0; i < 16; i++) {
                var wave1 = Math.sin(root.simPhase + i * 0.45) * 0.4 + 0.5
                var wave2 = Math.cos(root.simPhase * 1.5 - i * 0.3) * 0.25 + 0.25
                var combined = Math.max(0.05, Math.min(1.0, (wave1 + wave2) * 0.85))
                arr.push(combined)
            }
            root.simulatedFrequencies = arr
        }
    }

    // ── Config Loader ───────────────────────────────────────────────────────
    readonly property string configFilePath: window.homeDir + "/.hyprconf/quickshell/island/config.json"
    property bool isInitialized: false

    Process {
        id: configReader
        command: ["python3", "-c", "import json, os; p1=os.path.expanduser('~/.local/share/hyprconf/island.json'); p2=os.path.expanduser('~/.hyprconf/quickshell/island/config.json'); p=p1 if os.path.exists(p1) else p2; print(open(p, encoding='utf-8').read() if os.path.exists(p) else '{}')"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim().length === 0) return
                try {
                    var data = JSON.parse(text.trim())
                    if (data.position) root.islandPosition = data.position
                    if (data.auto_hide !== undefined) root.islandAutoHide = data.auto_hide
                    if (data.style) {
                        var s = data.style
                        if (s !== "orbital" && s !== "minimal_rail" && s !== "prism_blade") s = "prism_blade"
                        root.islandStyle = s
                    }
                    if (data.opacity !== undefined && !isNaN(parseFloat(data.opacity))) {
                        root.islandOpacity = Math.max(0.05, Math.min(1.0, parseFloat(data.opacity)))
                    }
                    if (data.blur_enabled !== undefined) {
                        root.islandBlurEnabled = Boolean(data.blur_enabled)
                    }
                    if (data.blur_ignore_alpha !== undefined && !isNaN(parseFloat(data.blur_ignore_alpha))) {
                        root.islandBlurIgnoreAlpha = Math.max(0.0, Math.min(0.95, parseFloat(data.blur_ignore_alpha)))
                    }
                    if (data.matrix_stream !== undefined) root.matrixStreamEnabled = data.matrix_stream
                    if (data.visualizer) {
                        if (data.visualizer.enabled !== undefined) root.visualizerEnabled = data.visualizer.enabled
                        if (data.visualizer.bar_count !== undefined) root.visualizerBarCount = data.visualizer.bar_count
                        if (data.visualizer.style) root.visualizerStyle = data.visualizer.style
                        if (data.visualizer.move_to_bottom_on_hover !== undefined) root.visualizerMoveOnHover = data.visualizer.move_to_bottom_on_hover
                    }
                    if (data.pages) {
                        if (data.pages.weather_enabled !== undefined) root.showWeatherPage = Boolean(data.pages.weather_enabled)
                        if (data.pages.status_enabled !== undefined) root.showStatusPage = Boolean(data.pages.status_enabled)
                        if (data.pages.swap_sides !== undefined) root.swapSidePages = Boolean(data.pages.swap_sides)
                    }
                    if (data.collapsed_pills) {
                        if (data.collapsed_pills.workspaces !== undefined) root.pillWorkspaces = Boolean(data.collapsed_pills.workspaces)
                        if (data.collapsed_pills.clock !== undefined) root.pillClock = Boolean(data.collapsed_pills.clock)
                        if (data.collapsed_pills.battery !== undefined) root.pillBattery = Boolean(data.collapsed_pills.battery)
                        if (data.collapsed_pills.volume !== undefined) root.pillVolume = Boolean(data.collapsed_pills.volume)
                        if (data.collapsed_pills.notifications !== undefined) root.pillNotifications = Boolean(data.collapsed_pills.notifications)
                    }
                    root.isInitialized = true
                } catch(e) {
                    console.log("[IslandSection] Error loading config.json:", e)
                }
            }
        }
    }

    // ── Debounced Auto-Saver & IPC Reload ────────────────────────────────────
    Timer {
        id: autoSaveTimer
        interval: 100
        repeat: false
        onTriggered: root.saveSettings()
    }

    function triggerAutoSave() {
        if (!root.isInitialized) return
        autoSaveTimer.restart()
    }

    Process {
        id: configWriter
        onExited: {
            // Hot-reload island daemon immediately via IPC
            islandReloader.running = true
        }
    }

    Process {
        id: islandReloader
        command: ["qs", "ipc", "-c", "island", "call", "island", "reloadConfig"]
    }

    Process {
        id: islandPosProc
    }

    function saveSettings() {
        var dynPayload = {
            "position": root.islandPosition,
            "auto_hide": root.islandAutoHide,
            "style": root.islandStyle,
            "opacity": root.islandOpacity,
            "blur_enabled": root.islandBlurEnabled,
            "blur_ignore_alpha": root.islandBlurIgnoreAlpha,
            "matrix_stream": root.matrixStreamEnabled,
            "visualizer": {
                "enabled": root.visualizerEnabled,
                "bar_count": root.visualizerBarCount,
                "style": root.visualizerStyle,
                "move_to_bottom_on_hover": root.visualizerMoveOnHover
            },
            "pages": {
                "weather_enabled": root.showWeatherPage,
                "status_enabled": root.showStatusPage,
                "swap_sides": root.swapSidePages
            },
            "collapsed_pills": {
                "workspaces": root.pillWorkspaces,
                "clock": root.pillClock,
                "battery": root.pillBattery,
                "volume": root.pillVolume,
                "notifications": root.pillNotifications
            }
        }
        var ccPayload = (ccSection && typeof ccSection.getDraftPayload === "function")
            ? ccSection.getDraftPayload()
            : null

        var pyScript = "import json, os, sys\n" +
                       "dyn = json.loads(sys.argv[1])\n" +
                       "cc = json.loads(sys.argv[2])\n" +
                       "p = os.path.expanduser('~/.local/share/hyprconf/island.json')\n" +
                       "try:\n" +
                       "    os.makedirs(os.path.dirname(p), exist_ok=True)\n" +
                       "    data = {}\n" +
                       "    if os.path.exists(p):\n" +
                       "        try:\n" +
                       "            with open(p, 'r', encoding='utf-8') as f: data = json.load(f)\n" +
                       "        except: data = {}\n" +
                       "    for k, v in dyn.items(): data[k] = v\n" +
                       "    if cc is not None: data['control_center'] = cc\n" +
                       "    with open(p, 'w', encoding='utf-8') as f: json.dump(data, f, indent=2)\n" +
                       "except Exception as e: print(e)\n"

        configWriter.command = ["python3", "-c", pyScript, JSON.stringify(dynPayload), ccPayload ? JSON.stringify(ccPayload) : "null"]
        configWriter.running = true
        root.localIslandDirty = false
    }

    function applyChanges() {
        root.saveSettings()
        if (ccSection && typeof ccSection.commitSavedState === "function") {
            ccSection.commitSavedState()
        }
        Quickshell.execDetached(["qs", "ipc", "-c", "island", "call", "island", "reloadConfig"])
        root.localIslandDirty = false
        if (typeof window !== "undefined" && window) {
            window.isDirty = false
        }
    }

    function discardChanges() {
        configReader.running = false
        configReader.running = true
        if (ccSection) ccSection.discardChanges()
        root.localIslandDirty = false
        if (typeof window !== "undefined" && window) {
            window.isDirty = false
        }
    }

    function resetDefaults() {
        if (root.activeTab === 1) {
            if (ccSection) ccSection.resetDefaults()
            return
        }
        root.islandPosition = "top"
        root.islandAutoHide = false
        root.islandStyle = "prism_blade"
        root.islandOpacity = 0.84
        root.islandBlurEnabled = true
        root.islandBlurIgnoreAlpha = 0.20
        root.matrixStreamEnabled = false
        root.visualizerEnabled = true
        root.visualizerBarCount = 8
        root.visualizerStyle = "wave"
        root.visualizerMoveOnHover = true
        root.localIslandDirty = true
        root.triggerAutoSave()
    }

    // ── Main Container with Sub-Tab Navigation ──────────────────────────────
    Column {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 14

        // ── Navigation Tab Pills (Obsidian HUD Segmented Bar) ─────────────────
        Rectangle {
            width: parent.width
            height: 38
            radius: 12
            color: Theme.alpha(Theme.background, 0.46)
            border.width: 1
            border.color: Theme.alpha(Theme.foreground, 0.07)

            RowLayout {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 4

                // Tab 0: Dynamics & Visualizer
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 8
                    color: root.activeTab === 0 ? Theme.alpha(Theme.accent, 0.14) : "transparent"
                    border.width: root.activeTab === 0 ? 1 : 0
                    border.color: Theme.alpha(Theme.accent, 0.40)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Image {
                            width: 13; height: 13
                            source: root.soundSvg
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "Visualizer & Dynamics"
                            color: root.activeTab === 0 ? Theme.foreground : Theme.alpha(Theme.foreground, 0.65)
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: root.activeTab === 0 ? Font.DemiBold : Font.Medium
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeTab = 0
                    }
                }

                // Tab 1: Control Center Studio
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 8
                    color: root.activeTab === 1 ? Theme.alpha(Theme.accent, 0.14) : "transparent"
                    border.width: root.activeTab === 1 ? 1 : 0
                    border.color: Theme.alpha(Theme.accent, 0.40)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Image {
                            width: 13; height: 13
                            source: root.layoutTabSvg
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "Control Center Studio"
                            color: root.activeTab === 1 ? Theme.foreground : Theme.alpha(Theme.foreground, 0.65)
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: root.activeTab === 1 ? Font.DemiBold : Font.Medium
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activeTab = 1
                    }
                }
            }
        }

        // ── Tab 0: Visualizer & Dynamics View ────────────────────────────────
        Item {
            width: parent.width
            height: parent.height - 54
            visible: root.activeTab === 0

            ScrollView {
                anchors.fill: parent
                contentWidth: availableWidth
                clip: true

        Column {
            width: parent.width
            spacing: 16

            // ── Top Header Banner & Quick Save Action ────────────────────────
            Rectangle {
                width: parent.width
                height: 72
                radius: 12
                color: Theme.alpha(Theme.surface, 0.70)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.08)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 14

                    Rectangle {
                        Layout.preferredWidth: 42
                        Layout.preferredHeight: 42
                        radius: 21
                        color: Theme.alpha(Theme.accent, 0.18)
                        border.color: Theme.alpha(Theme.accent, 0.40)
                        border.width: 1

                        Image {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            source: root.islandSvg
                        }
                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Dynamic Island Architecture & Visualizer"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 15
                            font.weight: Font.Bold
                        }

                        Text {
                            text: "Configure island positioning, idle auto-hide, spectrum visualizer wings, and fluid hover transitions."
                            color: Theme.alpha(Theme.foreground, 0.55)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }
                    }

                    // Reset Defaults Button
                    Rectangle {
                        Layout.preferredWidth: 110
                        Layout.preferredHeight: 32
                        radius: 8
                        color: Theme.alpha(Theme.surface, 0.85)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.15)

                        Text {
                            anchors.centerIn: parent
                            text: "Reset Defaults"
                            color: Theme.alpha(Theme.foreground, 0.85)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.resetDefaults()
                        }
                    }
                }
            }

            // ── Setting Card 1: Dynamic Island Architecture & Styles ────────
            SettingCard {
                title: "Dynamic Island Architecture & Designs"
                description: "Select from 3 unique, modern silhouettes with tailored workspace indicators, acoustics, and aesthetics."

                GridLayout {
                    width: parent.width
                    columns: 2
                    columnSpacing: 14
                    rowSpacing: 14

                    Repeater {
                        model: [
                            {
                                id: "prism_blade",
                                name: "Prism Blade",
                                tag: "Flagship Tactical HUD",
                                desc: "Architectural squircle obsidian blade with tabular workspace matrix, gliding laser rail, inline spectrum wings, interactive volume bay, and adaptive telemetry."
                            },
                            {
                                id: "orbital",
                                name: "Orbital Satellite",
                                tag: "Action Knob & Pearl",
                                desc: "Sleek floating capsule with circular action knob button, Western digits, luminous top-border satellite pearl tracking active workspace, and bell."
                            },
                            {
                                id: "minimal_rail",
                                name: "Minimalist Matrix Rail",
                                tag: "Ryoku Animated Stream",
                                desc: "Continuous kinetic matrix conveyor stream with cyber telemetry pulses converging towards center Swiss clock, celestial glyphs, and frameless dual-bandwidth monitor."
                            }
                        ]

                        Rectangle {
                            id: styleCard
                            Layout.fillWidth: true
                            Layout.columnSpan: (index === 0) ? 2 : 1
                            Layout.preferredHeight: 196
                            radius: 14
                            readonly property bool isSelected: root.islandStyle === modelData.id
                            color: isSelected ? Theme.alpha(Theme.surface, 0.90) : (cardHover.containsMouse ? Theme.alpha(Theme.surface, 0.65) : Theme.alpha(Theme.surface, 0.40))
                            border.width: isSelected ? 1.5 : 1
                            border.color: isSelected ? Theme.accent : (cardHover.containsMouse ? Theme.alpha(Theme.foreground, 0.20) : Theme.alpha(Theme.foreground, 0.08))

                            Behavior on color { ColorAnimation { duration: 150 } }
                            Behavior on border.color { ColorAnimation { duration: 150 } }

                            Column {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 10

                                // 1. Live Miniature Mockup Window
                                Rectangle {
                                    width: parent.width
                                    height: 72
                                    radius: 10
                                    color: Theme.alpha(Theme.background, 0.75)
                                    border.color: Theme.alpha(Theme.foreground, 0.08)
                                    border.width: 1
                                    clip: false

                                    // Rendered Miniature Island for modelData.id
                                    Item {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.min(parent.width - 24, (modelData.id === "prism_blade") ? 292 : ((modelData.id === "minimal_rail") ? 230 : 210))
                                        height: (modelData.id === "prism_blade") ? 28 : 24

                                        // 1. Prism Blade Squircle Miniature Preview
                                        Item {
                                            anchors.fill: parent
                                            visible: modelData.id === "prism_blade"

                                            Rectangle {
                                                anchors.centerIn: parent
                                                width: parent.width + 4
                                                height: parent.height + 4
                                                radius: 10
                                                color: Theme.alpha(Theme.accent, 0.10)
                                                z: -1
                                            }

                                            Rectangle {
                                                anchors.fill: parent
                                                radius: 8.5
                                                color: Theme.alpha(Theme.surface, 0.95)
                                                border.color: styleCard.isSelected ? Theme.accent : Theme.alpha(Theme.accent, 0.50)
                                                border.width: 1
                                            }

                                            Rectangle {
                                                anchors.top: parent.top
                                                anchors.topMargin: 1
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                width: parent.width - 28
                                                height: 1
                                                color: Theme.alpha(Theme.accent, 0.45)
                                            }

                                            Row {
                                                anchors.centerIn: parent
                                                spacing: 7

                                                // Mini Left WS Matrix Bay
                                                Rectangle {
                                                    width: 82
                                                    height: 20
                                                    radius: 5.5
                                                    color: Theme.alpha(Theme.background, 0.72)
                                                    border.color: Theme.alpha(Theme.foreground, 0.10)
                                                    border.width: 0.8
                                                    anchors.verticalCenter: parent.verticalCenter

                                                    Row {
                                                        anchors.centerIn: parent
                                                        spacing: 2
                                                        Repeater {
                                                            model: 4
                                                            Item {
                                                                width: 17; height: 15
                                                                readonly property bool isFocus: (index === 1)
                                                                Rectangle {
                                                                    anchors.fill: parent
                                                                    radius: 4
                                                                    color: Theme.accent
                                                                    visible: parent.isFocus
                                                                }
                                                                Rectangle {
                                                                    anchors.bottom: parent.bottom
                                                                    anchors.bottomMargin: -2.5
                                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                                    width: 12; height: 1.5; radius: 0.75
                                                                    color: Theme.accent
                                                                    visible: parent.isFocus
                                                                }
                                                                Text {
                                                                    anchors.centerIn: parent
                                                                    text: ["01", "02", "03", "04"][index]
                                                                    font.family: "JetBrainsMono Nerd Font, Outfit"
                                                                    font.pixelSize: 8
                                                                    font.weight: Font.Bold
                                                                    color: parent.isFocus ? Theme.background : Theme.alpha(Theme.foreground, 0.55)
                                                                }
                                                            }
                                                        }
                                                    }
                                                }

                                                Rectangle { width: 1; height: 12; color: Theme.alpha(Theme.accent, 0.25); anchors.verticalCenter: parent.verticalCenter }

                                                // Mini Center Telemetry Core
                                                Row {
                                                    spacing: 4
                                                    anchors.verticalCenter: parent.verticalCenter

                                                    Rectangle {
                                                        width: 4; height: 4; radius: 0.8; rotation: 45
                                                        color: Theme.accent
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }
                                                    Text {
                                                        text: "10:27"
                                                        font.family: "Outfit"; font.pixelSize: 9; font.weight: Font.Bold
                                                        color: Theme.foreground
                                                        anchors.verticalCenter: parent.verticalCenter
                                                    }
                                                    Rectangle {
                                                        width: 22; height: 12; radius: 3
                                                        color: Theme.alpha(Theme.accent, 0.16)
                                                        border.color: Theme.alpha(Theme.accent, 0.35); border.width: 0.7
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: "THU"
                                                            font.family: "Outfit"; font.pixelSize: 7; font.weight: Font.Black
                                                            color: Theme.accent
                                                        }
                                                    }
                                                    Row {
                                                        spacing: 1.5
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        Repeater {
                                                            model: 3
                                                            Rectangle {
                                                                width: 1.8; height: [4, 8, 5][index]; radius: 0.9
                                                                color: Theme.accent
                                                                anchors.verticalCenter: parent.verticalCenter
                                                            }
                                                        }
                                                    }
                                                }

                                                Rectangle { width: 1; height: 12; color: Theme.alpha(Theme.accent, 0.25); anchors.verticalCenter: parent.verticalCenter }

                                                // Mini Right Utility Bay
                                                Rectangle {
                                                    width: 66
                                                    height: 20
                                                    radius: 5.5
                                                    color: Theme.alpha(Theme.background, 0.72)
                                                    border.color: Theme.alpha(Theme.foreground, 0.10)
                                                    border.width: 0.8
                                                    anchors.verticalCenter: parent.verticalCenter

                                                    Row {
                                                        anchors.centerIn: parent
                                                        spacing: 5
                                                        Image {
                                                            width: 9; height: 9
                                                            source: root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M15.54 8.46a5 5 0 0 1 0 7.07"/></svg>')
                                                            anchors.verticalCenter: parent.verticalCenter
                                                        }
                                                        Rectangle {
                                                            width: 12; height: 2.5; radius: 1.25
                                                            color: Theme.alpha(Theme.foreground, 0.20)
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            Rectangle { width: 8; height: 2.5; radius: 1.25; color: Theme.accent }
                                                        }
                                                        Image {
                                                            width: 9; height: 9
                                                            source: root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>')
                                                            anchors.verticalCenter: parent.verticalCenter
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // 2. Orbital Satellite Glow Halo
                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: parent.width + 3
                                            height: parent.height + 3
                                            radius: 13.5
                                            color: Theme.alpha(Theme.accent, 0.15)
                                            visible: modelData.id === "orbital"
                                        }

                                        // Background for orbital style
                                        Rectangle {
                                            anchors.fill: parent
                                            visible: modelData.id === "orbital"
                                            radius: 12
                                            color: Theme.alpha(Theme.surface, 0.95)
                                            border.color: Theme.alpha(Theme.accent, 0.6)
                                            border.width: 1
                                        }

                                        // Orbital Top-Border Protruding Satellite Pearl
                                        Item {
                                            visible: modelData.id === "orbital"
                                            y: -3
                                            x: parent.width / 2 - 12
                                            z: 30
                                            width: 6
                                            height: 6

                                            Rectangle {
                                                anchors.centerIn: parent
                                                width: 10
                                                height: 10
                                                radius: 5
                                                color: Theme.alpha(Theme.accent, 0.25)
                                                border.color: Theme.alpha(Theme.accent, 0.55)
                                                border.width: 0.8
                                            }
                                            Rectangle {
                                                anchors.centerIn: parent
                                                width: 5
                                                height: 5
                                                radius: 2.5
                                                color: Theme.accent
                                            }
                                        }

                                        // Miniature Content Elements (for Orbital)
                                        Row {
                                            anchors.centerIn: parent
                                            visible: modelData.id === "orbital"
                                            spacing: 6

                                            // Left element: Orbital Action knob button (circle with minus)
                                            Rectangle {
                                                width: 15
                                                height: 15
                                                radius: 7.5
                                                color: Theme.accent
                                                anchors.verticalCenter: parent.verticalCenter

                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: 6; height: 1.5; radius: 0.75
                                                    color: Theme.background
                                                }
                                            }

                                            // Mini Workspace cluster
                                            Item {
                                                width: 48
                                                height: 18
                                                anchors.verticalCenter: parent.verticalCenter

                                                Row {
                                                    spacing: 3
                                                    anchors.centerIn: parent
                                                    Repeater {
                                                        model: 3
                                                        Item {
                                                            width: 13
                                                            height: 18
                                                            readonly property bool isFocus: (index === 1)

                                                            Rectangle {
                                                                anchors.centerIn: parent
                                                                width: 13
                                                                height: 12
                                                                radius: 3.5
                                                                color: Theme.accent
                                                                visible: parent.isFocus
                                                            }

                                                            Text {
                                                                anchors.centerIn: parent
                                                                text: ["1", "2", "3"][index]
                                                                font.family: "Outfit"
                                                                font.pixelSize: 8
                                                                font.weight: Font.Bold
                                                                color: parent.isFocus ? Theme.background : Theme.alpha(Theme.foreground, 0.6)
                                                            }
                                                        }
                                                    }
                                                }
                                            }

                                            // Divider
                                            Item {
                                                width: 4
                                                height: 12
                                                anchors.verticalCenter: parent.verticalCenter

                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: 1
                                                    height: 10
                                                    color: Theme.alpha(Theme.accent, 0.45)
                                                }
                                            }

                                            // Orbital: Bell Icon
                                            Image {
                                                width: 10
                                                height: 10
                                                anchors.verticalCenter: parent.verticalCenter
                                                source: root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>')
                                            }

                                            // Clock & status
                                            Row {
                                                spacing: 3
                                                anchors.verticalCenter: parent.verticalCenter

                                                Text {
                                                    text: "11:08 PM"
                                                    font.family: "Outfit"
                                                    font.pixelSize: 8
                                                    font.weight: Font.Bold
                                                    color: Theme.accent
                                                    anchors.verticalCenter: parent.verticalCenter
                                                }
                                            }
                                        }

                                        // 3. Minimal Rail — faithful 3-capsule layout matching actual island
                                        //    Real island: wsCluster(136px,28h,r14) + bridge(76px) + clock(dynamic,28h,r14) + bridge(76px) + netBadge(136px,28h,r14)
                                        //    Preview scales this to ~(58+24+56+24+58=220px) × 18h, all on Theme.background (0.92 alpha)
                                        Row {
                                            anchors.centerIn: parent
                                            visible: modelData.id === "minimal_rail"
                                            spacing: 0

                                            // ── Capsule 1: Workspace Cluster (matches wsClusterMinimal) ──
                                            Rectangle {
                                                id: previewWsCapsule
                                                width: 60
                                                height: 18
                                                radius: 9
                                                color: Theme.alpha(Theme.background, 0.92)
                                                border.color: Theme.alpha(Theme.foreground, 0.16)
                                                border.width: 1
                                                anchors.verticalCenter: parent.verticalCenter
                                                clip: true

                                                // Floating accent medallion pill (active ws index = 1, glyph ◈)
                                                Rectangle {
                                                    id: previewMedallion
                                                    width: 12; height: 11; radius: 5.5
                                                    color: Theme.accent
                                                    z: 10
                                                    y: (parent.height - height) / 2
                                                    x: {
                                                        // slot 1 (0-indexed) → x = 3 + 1*(10+2) + 5 - 6 = 11
                                                        var slotW = 10; var sp = 2; var n = 5
                                                        var totalW = n * slotW + (n-1) * sp
                                                        var rowStart = (parent.width - totalW) / 2
                                                        return Math.round(rowStart + 1 * (slotW + sp) + slotW/2 - width/2)
                                                    }
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: "◈"
                                                        font.family: "Outfit"; font.pixelSize: 5; font.weight: Font.Bold
                                                        color: Theme.background
                                                    }
                                                }

                                                Row {
                                                    spacing: 2
                                                    anchors.centerIn: parent
                                                    Repeater {
                                                        model: 5
                                                        Item {
                                                            width: 10; height: 18
                                                            readonly property bool isFocus: (index === 1)
                                                            Text {
                                                                anchors.centerIn: parent
                                                                text: ["✦","◈","◆","❖","⬡"][index]
                                                                font.family: "Outfit"; font.pixelSize: 6; font.weight: Font.Bold
                                                                color: parent.isFocus ? Theme.background : Theme.alpha(Theme.foreground, 0.40)
                                                                opacity: parent.isFocus ? 0.0 : 1.0
                                                            }
                                                        }
                                                    }
                                                }
                                            }

                                            // ── Bridge 1: Ryoku stream conduit (forward) ──
                                            Item {
                                                width: 22; height: 18
                                                anchors.verticalCenter: parent.verticalCenter
                                                // Center line
                                                Rectangle {
                                                    anchors.left: parent.left; anchors.right: parent.right
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    height: 1.2; color: Theme.alpha(Theme.foreground, 0.22)
                                                }
                                                // Ambient dot at 26%
                                                Rectangle {
                                                    x: Math.round(parent.width * 0.26 - 1.1)
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: 2.2; height: 2.2; radius: 1.1
                                                    color: Theme.alpha(Theme.foreground, 0.35)
                                                }
                                                // Ambient dot at 74%
                                                Rectangle {
                                                    x: Math.round(parent.width * 0.74 - 1.1)
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: 2.2; height: 2.2; radius: 1.1
                                                    color: Theme.alpha(Theme.foreground, 0.35)
                                                }
                                                // Center glow particle (halo + core)
                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: 8; height: 8; radius: 4
                                                    color: Theme.alpha(Theme.accent, 0.22)
                                                }
                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: 3.2; height: 3.2; radius: 1.6
                                                    color: Theme.accent
                                                }
                                            }

                                            // ── Capsule 2: Swiss Minimal Clock (matches minimalClockModule) ──
                                            Rectangle {
                                                width: 56
                                                height: 18
                                                radius: 9
                                                color: Theme.alpha(Theme.background, 0.92)
                                                border.color: Theme.alpha(Theme.foreground, 0.16)
                                                border.width: 1
                                                anchors.verticalCenter: parent.verticalCenter
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "10:27 • MON"
                                                    font.family: "Outfit"; font.pixelSize: 7; font.weight: Font.Bold
                                                    color: Theme.accent
                                                }
                                            }

                                            // ── Bridge 2: Ryoku stream conduit (reverse) ──
                                            Item {
                                                width: 22; height: 18
                                                anchors.verticalCenter: parent.verticalCenter
                                                Rectangle {
                                                    anchors.left: parent.left; anchors.right: parent.right
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    height: 1.2; color: Theme.alpha(Theme.foreground, 0.22)
                                                }
                                                Rectangle {
                                                    x: Math.round(parent.width * 0.26 - 1.1)
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: 2.2; height: 2.2; radius: 1.1
                                                    color: Theme.alpha(Theme.foreground, 0.35)
                                                }
                                                Rectangle {
                                                    x: Math.round(parent.width * 0.74 - 1.1)
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: 2.2; height: 2.2; radius: 1.1
                                                    color: Theme.alpha(Theme.foreground, 0.35)
                                                }
                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: 8; height: 8; radius: 4
                                                    color: Theme.alpha(Theme.accent, 0.22)
                                                }
                                                Rectangle {
                                                    anchors.centerIn: parent
                                                    width: 3.2; height: 3.2; radius: 1.6
                                                    color: Theme.accent
                                                }
                                            }

                                            // ── Capsule 3: Net Bandwidth Badge (matches minimalNetBadge) ──
                                            Rectangle {
                                                width: 60
                                                height: 18
                                                radius: 9
                                                color: Theme.alpha(Theme.background, 0.92)
                                                border.color: Theme.alpha(Theme.foreground, 0.16)
                                                border.width: 1
                                                anchors.verticalCenter: parent.verticalCenter

                                                Row {
                                                    anchors.centerIn: parent
                                                    spacing: 5
                                                    Row {
                                                        spacing: 2; anchors.verticalCenter: parent.verticalCenter
                                                        Text { text: "↓"; font.family: "Outfit"; font.pixelSize: 7; font.weight: Font.Bold; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                                                        Text { text: "2.8M"; font.family: "Outfit"; font.pixelSize: 7; font.weight: Font.Bold; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                                                    }
                                                    Rectangle { width: 1; height: 8; color: Theme.alpha(Theme.accent, 0.22); anchors.verticalCenter: parent.verticalCenter }
                                                    Row {
                                                        spacing: 2; anchors.verticalCenter: parent.verticalCenter
                                                        Text { text: "↑"; font.family: "Outfit"; font.pixelSize: 7; font.weight: Font.Bold; color: Theme.alpha(Theme.accent, 0.60); anchors.verticalCenter: parent.verticalCenter }
                                                        Text { text: "672K"; font.family: "Outfit"; font.pixelSize: 7; font.weight: Font.Bold; color: Theme.alpha(Theme.accent, 0.60); anchors.verticalCenter: parent.verticalCenter }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // 2. Text Meta
                                RowLayout {
                                    width: parent.width
                                    spacing: 6

                                    Text {
                                        text: modelData.name
                                        color: parent.parent.parent.isSelected ? Theme.accent : Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.Bold
                                    }

                                    Item { Layout.fillWidth: true }

                                    Rectangle {
                                        height: 18
                                        width: tagText.implicitWidth + 12
                                        radius: 9
                                        color: Theme.alpha(Theme.accent, 0.15)
                                        border.color: Theme.alpha(Theme.accent, 0.35)
                                        border.width: 1

                                        Text {
                                            id: tagText
                                            anchors.centerIn: parent
                                            text: modelData.tag
                                            font.family: "Outfit"
                                            font.pixelSize: 9
                                            font.weight: Font.DemiBold
                                            color: Theme.accent
                                        }
                                    }
                                }

                                Text {
                                    width: parent.width
                                    text: modelData.desc
                                    color: Theme.alpha(Theme.foreground, 0.55)
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }

                                Item { Layout.fillHeight: true }

                                // 3. Status Badge Button
                                Rectangle {
                                    width: parent.width
                                    height: 28
                                    radius: 9
                                    color: parent.parent.isSelected ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.background, 0.50)
                                    border.color: parent.parent.isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: parent.parent.parent.isSelected ? "Active Design" : "Select Design"
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        font.weight: parent.parent.parent.isSelected ? Font.DemiBold : Font.Normal
                                        color: parent.parent.parent.isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.80)
                                    }
                                }
                            }

                            MouseArea {
                                id: cardHover
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                hoverEnabled: true
                                onClicked: {
                                    root.islandStyle = modelData.id
                                    root.triggerAutoSave()
                                }
                            }
                        }
                    }
                }
            }

            // ── Setting Card 1C: Background Glass & Blurring ────────────────
            SettingCard {
                title: "Background Glass & Blurring"
                description: "Adjust Dynamic Island surface opacity and live Hyprland backdrop blur."

                // Background Opacity Slider
                Column {
                    width: parent.width
                    spacing: 6

                    RowLayout {
                        width: parent.width
                        Column {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: "Background Opacity"
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: "Control surface alpha across the collapsed pill, dashboard, and expanded views."
                                color: Theme.alpha(Theme.foreground, 0.50)
                                font.family: "Outfit"
                                font.pixelSize: 11
                            }
                        }
                        Rectangle {
                            height: 24
                            implicitWidth: opBadgeTxt.implicitWidth + 14
                            radius: 8
                            color: Theme.alpha(Theme.accent, 0.14)
                            border.width: 1
                            border.color: Theme.alpha(Theme.accent, 0.30)
                            Text {
                                id: opBadgeTxt
                                anchors.centerIn: parent
                                text: Math.round(root.islandOpacity * 100) + "%"
                                font.family: "JetBrainsMono Nerd Font, monospace"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.accent
                            }
                        }
                    }

                    ModernSlider {
                        width: parent.width
                        from: 0.10
                        to: 1.00
                        stepSize: 0.02
                        value: root.islandOpacity
                        onMoved: {
                            root.islandOpacity = Math.round(value * 100) / 100.0
                            root.localIslandDirty = true
                            root.triggerAutoSave()
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.foreground, 0.06) }

                // Enable Background Blurring Toggle
                RowLayout {
                    width: parent.width
                    spacing: 12

                    Column {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            text: "Background Blurring"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: "Apply Hyprland frosted backdrop blur behind the Dynamic Island layer and popups."
                            color: Theme.alpha(Theme.foreground, 0.50)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }
                    }

                    CapsuleSwitch {
                        checked: root.islandBlurEnabled
                        onToggled: {
                            root.islandBlurEnabled = checked
                            root.localIslandDirty = true
                            root.triggerAutoSave()
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.foreground, 0.06) }

                // Blur Alpha Cutoff Slider
                Column {
                    width: parent.width
                    spacing: 6
                    opacity: root.islandBlurEnabled ? 1.0 : 0.45
                    enabled: root.islandBlurEnabled
                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    RowLayout {
                        width: parent.width
                        Column {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: "Blur Alpha Threshold"
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: "Minimum surface alpha required before Hyprland blurs behind translucent edges."
                                color: Theme.alpha(Theme.foreground, 0.50)
                                font.family: "Outfit"
                                font.pixelSize: 11
                            }
                        }
                        Rectangle {
                            height: 24
                            implicitWidth: iaBadgeTxt.implicitWidth + 14
                            radius: 8
                            color: Theme.alpha(Theme.accent, 0.14)
                            border.width: 1
                            border.color: Theme.alpha(Theme.accent, 0.30)
                            Text {
                                id: iaBadgeTxt
                                anchors.centerIn: parent
                                text: root.islandBlurIgnoreAlpha.toFixed(2)
                                font.family: "JetBrainsMono Nerd Font, monospace"
                                font.pixelSize: 11
                                font.weight: Font.Bold
                                color: Theme.accent
                            }
                        }
                    }

                    ModernSlider {
                        width: parent.width
                        from: 0.00
                        to: 0.90
                        stepSize: 0.05
                        value: root.islandBlurIgnoreAlpha
                        onMoved: {
                            root.islandBlurIgnoreAlpha = Math.round(value * 100) / 100.0
                            root.localIslandDirty = true
                            root.triggerAutoSave()
                        }
                    }
                }
            }

            // ── Setting Card 2: Island Layout & Placement ────────────────────
            SettingCard {
                title: "Island Notch Placement & Dynamics"
                description: "Screen anchor location, auto-hide dynamics, and hover behavior."

                // 1. Screen Anchor Position
                RowLayout {
                    width: parent.width
                    spacing: 12

                    Column {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Screen Position"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: "Choose whether the dynamic island is anchored at the top or bottom of your screen."
                            color: Theme.alpha(Theme.foreground, 0.50)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }
                    }

                    Row {
                        spacing: 6
                        Layout.alignment: Qt.AlignRight

                        // Top Notch Pill
                        Rectangle {
                            width: 96
                            height: 32
                            radius: 16
                            readonly property bool isSelected: root.islandPosition === "top"
                            color: isSelected ? Theme.accent : Theme.alpha(Theme.surface, 0.6)
                            border.width: 1
                            border.color: isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                            Behavior on color { ColorAnimation { duration: 140 } }

                            Text {
                                anchors.centerIn: parent
                                text: "Top Notch"
                                font.family: "Outfit"
                                font.pixelSize: 11
                                font.weight: parent.isSelected ? Font.Bold : Font.Normal
                                color: parent.isSelected ? Theme.on_primary : Theme.foreground
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.islandPosition === "top") return
                                    root.islandPosition = "top"
                                    root.triggerAutoSave()
                                    islandPosProc.command = ["qs", "ipc", "-c", "island", "call", "island", "setPosition", "top"]
                                    islandPosProc.running = true
                                }
                            }
                        }

                        // Bottom Dock Pill
                        Rectangle {
                            width: 104
                            height: 32
                            radius: 16
                            readonly property bool isSelected: root.islandPosition === "bottom"
                            color: isSelected ? Theme.accent : Theme.alpha(Theme.surface, 0.6)
                            border.width: 1
                            border.color: isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                            Behavior on color { ColorAnimation { duration: 140 } }

                            Text {
                                anchors.centerIn: parent
                                text: "Bottom Dock"
                                font.family: "Outfit"
                                font.pixelSize: 11
                                font.weight: parent.isSelected ? Font.Bold : Font.Normal
                                color: parent.isSelected ? Theme.on_primary : Theme.foreground
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.islandPosition === "bottom") return
                                    root.islandPosition = "bottom"
                                    root.triggerAutoSave()
                                    islandPosProc.command = ["qs", "ipc", "-c", "island", "call", "island", "setPosition", "bottom"]
                                    islandPosProc.running = true
                                }
                            }
                        }
                    }
                }

                // Separator
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.alpha(Theme.foreground, 0.06)
                }

                // 2. Auto-Hide Toggle
                RowLayout {
                    width: parent.width
                    spacing: 12

                    Column {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Auto-Hide on Inactive"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: "Smoothly retract the island into the screen edge when idle. Springs into view on edge hover or notifications."
                            color: Theme.alpha(Theme.foreground, 0.50)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }
                    }

                    CapsuleSwitch {
                        checked: root.islandAutoHide
                        onToggled: {
                            root.islandAutoHide = checked
                            root.triggerAutoSave()
                        }
                    }
                }

                // Separator
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.alpha(Theme.foreground, 0.06)
                }

                // 3. Move Visualizer to Bottom on Hover Toggle
                RowLayout {
                    width: parent.width
                    spacing: 12

                    Column {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Move Visualizer to Bottom of Home on Hover"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: "While music is playing, hovering or expanding the island smoothly translates the spectrum to the bottom of the dashboard."
                            color: Theme.alpha(Theme.foreground, 0.50)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }
                    }

                    CapsuleSwitch {
                        checked: root.visualizerMoveOnHover
                        onToggled: {
                            root.visualizerMoveOnHover = checked
                            root.triggerAutoSave()
                        }
                    }
                }

                // Separator
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.alpha(Theme.foreground, 0.06)
                }

                // 4. Matrix Rail Stream Kinetic Animation Toggle
                RowLayout {
                    width: parent.width
                    spacing: 12

                    Column {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Matrix Rail Stream Animation"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: "Enable forward-moving Ryoku kinetic stream animation and laser chevrons between Minimalist Matrix Rail modules."
                            color: Theme.alpha(Theme.foreground, 0.50)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }
                    }

                    CapsuleSwitch {
                        checked: root.matrixStreamEnabled
                        onToggled: {
                            root.matrixStreamEnabled = checked
                            root.triggerAutoSave()
                        }
                    }
                }
            }

            // ── Setting Card 1B: Carousel Pages & Compact Notch Pills ────────
            SettingCard {
                title: "Carousel Pages & Compact Notch Pills"
                description: "Reorder or hide Dynamic Island dashboard wings and choose which telemetry pills show on the idle notch."

                RowLayout {
                    width: parent.width
                    spacing: 12

                    Column {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Dashboard Wing Order"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.DemiBold }
                        Text { text: "Arrange Weather Forecast and System Metrics around your Control Center."; color: Theme.alpha(Theme.foreground, 0.50); font.family: "Outfit"; font.pixelSize: 11 }
                    }

                    Row {
                        spacing: 6
                        Repeater {
                            model: [
                                { swap: false, label: "Weather · Home · System" },
                                { swap: true, label: "System · Home · Weather" }
                            ]
                            Rectangle {
                                height: 30
                                implicitWidth: wingTxt.implicitWidth + 18
                                radius: 8
                                color: root.swapSidePages === modelData.swap ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.background, 0.45)
                                border.width: 1
                                border.color: root.swapSidePages === modelData.swap ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)
                                Text {
                                    id: wingTxt
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.family: "Outfit"; font.pixelSize: 10
                                    font.weight: root.swapSidePages === modelData.swap ? Font.DemiBold : Font.Medium
                                    color: root.swapSidePages === modelData.swap ? Theme.accent : Theme.alpha(Theme.foreground, 0.78)
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.swapSidePages = modelData.swap
                                        root.triggerAutoSave()
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.foreground, 0.06) }

                RowLayout {
                    width: parent.width
                    spacing: 12
                    Column {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "Weather Forecast Wing"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.DemiBold }
                        Text { text: "Enable 7-day forecast & hourly outlook page beside Control Center."; color: Theme.alpha(Theme.foreground, 0.50); font.family: "Outfit"; font.pixelSize: 11 }
                    }
                    CapsuleSwitch {
                        checked: root.showWeatherPage
                        onToggled: { root.showWeatherPage = checked; root.triggerAutoSave() }
                    }
                }

                RowLayout {
                    width: parent.width
                    spacing: 12
                    Column {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: "System Metrics Wing"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; font.weight: Font.DemiBold }
                        Text { text: "Enable CPU, RAM, GPU, and per-socket network monitor page."; color: Theme.alpha(Theme.foreground, 0.50); font.family: "Outfit"; font.pixelSize: 11 }
                    }
                    CapsuleSwitch {
                        checked: root.showStatusPage
                        onToggled: { root.showStatusPage = checked; root.triggerAutoSave() }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.foreground, 0.06) }

                Text { text: "Idle Notch Pills Visibility"; color: Theme.alpha(Theme.foreground, 0.78); font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }

                Flow {
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: [
                            { key: "workspaces", label: "Workspaces", val: root.pillWorkspaces },
                            { key: "clock", label: "Clock & Day", val: root.pillClock },
                            { key: "volume", label: "Volume Gauge", val: root.pillVolume },
                            { key: "battery", label: "Battery / Net", val: root.pillBattery },
                            { key: "notifications", label: "Notifications", val: root.pillNotifications }
                        ]
                        delegate: Rectangle {
                            height: 30
                            implicitWidth: pillLbl.implicitWidth + 24
                            radius: 8
                            color: modelData.val ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.background, 0.45)
                            border.width: 1
                            border.color: modelData.val ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)
                            Row {
                                anchors.centerIn: parent
                                spacing: 6
                                Rectangle {
                                    width: 6; height: 6; radius: 3
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: modelData.val ? Theme.accent : Theme.alpha(Theme.foreground, 0.25)
                                }
                                Text {
                                    id: pillLbl
                                    text: modelData.label
                                    font.family: "Outfit"; font.pixelSize: 11
                                    font.weight: modelData.val ? Font.DemiBold : Font.Medium
                                    color: modelData.val ? Theme.accent : Theme.alpha(Theme.foreground, 0.70)
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.key === "workspaces") root.pillWorkspaces = !root.pillWorkspaces
                                    else if (modelData.key === "clock") root.pillClock = !root.pillClock
                                    else if (modelData.key === "volume") root.pillVolume = !root.pillVolume
                                    else if (modelData.key === "battery") root.pillBattery = !root.pillBattery
                                    else if (modelData.key === "notifications") root.pillNotifications = !root.pillNotifications
                                    root.triggerAutoSave()
                                }
                            }
                        }
                    }
                }
            }

            // ── Setting Card 2: Audio Spectrum Visualizer ────────────────────
            SettingCard {
                title: "Audio Spectrum Visualizer"
                description: "Harmonic audio frequency visualization, visual styles, and bar density."

                // 1. Enable Visualizer
                RowLayout {
                    width: parent.width
                    spacing: 12

                    Column {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Enable Audio Visualizer"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: "Display real-time audio spectrum frequency wings on the collapsed bar and Home dashboard during playback."
                            color: Theme.alpha(Theme.foreground, 0.50)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }
                    }

                    CapsuleSwitch {
                        checked: root.visualizerEnabled
                        onToggled: {
                            root.visualizerEnabled = checked
                            root.triggerAutoSave()
                        }
                    }
                }

                // Separator
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.alpha(Theme.foreground, 0.06)
                }

                // 2. Bar Style Selector (Wave, Cava, Dots)
                Column {
                    width: parent.width
                    spacing: 10

                    Column {
                        spacing: 2
                        Text {
                            text: "Visualizer Bar Style"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: "Select the aesthetic rendering technique for spectrum bars."
                            color: Theme.alpha(Theme.foreground, 0.50)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }
                    }

                    RowLayout {
                        width: parent.width
                        spacing: 10

                        // Style 1: Harmonic Wave
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 74
                            radius: 10
                            readonly property bool isSelected: root.visualizerStyle === "wave"
                            color: isSelected ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.surface, 0.55)
                            border.width: 1
                            border.color: isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                            Behavior on color { ColorAnimation { duration: 140 } }
                            Behavior on border.color { ColorAnimation { duration: 140 } }

                            Column {
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Harmonic Wave"
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: parent.parent.isSelected ? Font.Bold : Font.DemiBold
                                    color: parent.parent.isSelected ? Theme.accent : Theme.foreground
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Organic rounded capsules"
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    color: Theme.alpha(Theme.foreground, 0.55)
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.visualizerStyle = "wave"
                                    root.triggerAutoSave()
                                }
                            }
                        }

                        // Style 2: Cava Spectrum Bars
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 74
                            radius: 10
                            readonly property bool isSelected: root.visualizerStyle === "cava"
                            color: isSelected ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.surface, 0.55)
                            border.width: 1
                            border.color: isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                            Behavior on color { ColorAnimation { duration: 140 } }
                            Behavior on border.color { ColorAnimation { duration: 140 } }

                            Column {
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Spectrum Equalizer"
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: parent.parent.isSelected ? Font.Bold : Font.DemiBold
                                    color: parent.parent.isSelected ? Theme.accent : Theme.foreground
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Cava columns with peak caps"
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    color: Theme.alpha(Theme.foreground, 0.55)
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.visualizerStyle = "cava"
                                    root.triggerAutoSave()
                                }
                            }
                        }

                        // Style 3: Floating Beads / Dots
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 74
                            radius: 10
                            readonly property bool isSelected: root.visualizerStyle === "dots"
                            color: isSelected ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.surface, 0.55)
                            border.width: 1
                            border.color: isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                            Behavior on color { ColorAnimation { duration: 140 } }
                            Behavior on border.color { ColorAnimation { duration: 140 } }

                            Column {
                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Floating Beads"
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: parent.parent.isSelected ? Font.Bold : Font.DemiBold
                                    color: parent.parent.isSelected ? Theme.accent : Theme.foreground
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Pulsing audio particle dots"
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    color: Theme.alpha(Theme.foreground, 0.55)
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.visualizerStyle = "dots"
                                    root.triggerAutoSave()
                                }
                            }
                        }
                    }
                }

                // Separator
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.alpha(Theme.foreground, 0.06)
                }

                // 3. Bar Count Selector (4, 8, 12, 16)
                RowLayout {
                    width: parent.width
                    spacing: 12

                    Column {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: "Spectrum Bar Count"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: "Number of audio frequency bins analyzed and rendered."
                            color: Theme.alpha(Theme.foreground, 0.50)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }
                    }

                    Row {
                        spacing: 6
                        Layout.alignment: Qt.AlignRight

                        Repeater {
                            model: [
                                { label: "4 Bars", count: 4 },
                                { label: "8 Bars", count: 8 },
                                { label: "12 Bars", count: 12 },
                                { label: "16 Bars", count: 16 }
                            ]

                            Rectangle {
                                width: 72
                                height: 32
                                radius: 16
                                readonly property bool isSelected: root.visualizerBarCount === modelData.count
                                color: isSelected ? Theme.accent : Theme.alpha(Theme.surface, 0.6)
                                border.width: 1
                                border.color: isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                                Behavior on color { ColorAnimation { duration: 140 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: parent.isSelected ? Font.Bold : Font.Normal
                                    color: parent.isSelected ? Theme.on_primary : Theme.foreground
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.visualizerBarCount = modelData.count
                                        root.triggerAutoSave()
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── Setting Card 3: Interactive Spectrum Preview & Simulation ────
            SettingCard {
                title: "Spectrum Simulation & Preview"
                description: "Test rendering physics, attack/decay rates, and responsive styling in real time."

                // Preview Box
                Rectangle {
                    width: parent.width
                    height: 140
                    radius: 14
                    color: Theme.alpha(Theme.background, 0.85)
                    border.color: Theme.alpha(Theme.accent, 0.35)
                    border.width: 1

                    Column {
                        anchors.centerIn: parent
                        spacing: 16

                        // Collapsed Pill Miniature Simulation (Reflects Active Island Style)
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: (root.islandStyle === "minimal_rail") ? 32 : ((root.islandStyle === "orbital") ? 34 : 36)
                            width: Math.max(260, root.visualizerBarCount * 12 + 180)
                            radius: {
                                if (root.islandStyle === "minimal_rail") return 16
                                if (root.islandStyle === "orbital") return 17
                                return 11
                            }
                            color: Theme.alpha(Theme.surface, 0.95)
                            border.color: Theme.alpha(Theme.accent, 0.44)
                            border.width: 1

                            // Prism Blade Top Catchlight
                            Rectangle {
                                anchors.top: parent.top
                                anchors.topMargin: 1
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.max(40, parent.width - 36)
                                height: 1
                                color: Theme.alpha(Theme.accent, 0.45)
                                visible: root.islandStyle !== "orbital" && root.islandStyle !== "minimal_rail"
                            }

                            // Orbital Ambient Halo
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width + 4
                                height: parent.height + 4
                                radius: 19
                                color: Theme.alpha(Theme.accent, 0.15)
                                z: -1
                                visible: root.islandStyle === "orbital"
                            }

                            // Minimal Rail Guide Line
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width - 24
                                height: 1
                                color: Theme.alpha(Theme.foreground, 0.08)
                                visible: root.islandStyle === "minimal_rail"
                            }

                            Row {
                                anchors.centerIn: parent
                                spacing: 14

                                // Left wing
                                AudioVisualizer {
                                    anchors.verticalCenter: parent.verticalCenter
                                    active: root.isSimulating && root.visualizerEnabled
                                    wingMode: "left"
                                    barCount: Math.max(2, Math.floor(root.visualizerBarCount / 2))
                                    style: root.visualizerStyle
                                    cavaValues: root.simulatedFrequencies
                                    height: 18
                                    barW: (root.visualizerStyle === "cava" ? 4.0 : 3.2)
                                    gap: 2.4
                                    visible: root.visualizerEnabled
                                }

                                // Center Status Badge
                                Row {
                                    spacing: 6
                                    anchors.verticalCenter: parent.verticalCenter

                                    Rectangle {
                                        width: 6
                                        height: 6
                                        radius: 3
                                        color: Theme.accent
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Text {
                                        text: "12:00 PM"
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                        color: Theme.accent
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                // Right wing
                                AudioVisualizer {
                                    anchors.verticalCenter: parent.verticalCenter
                                    active: root.isSimulating && root.visualizerEnabled
                                    wingMode: "right"
                                    barCount: Math.max(2, Math.floor(root.visualizerBarCount / 2))
                                    style: root.visualizerStyle
                                    cavaValues: root.simulatedFrequencies
                                    height: 18
                                    barW: (root.visualizerStyle === "cava" ? 4.0 : 3.2)
                                    gap: 2.4
                                    visible: root.visualizerEnabled
                                }
                            }
                        }

                        // Expanded Bottom Pill Miniature Simulation
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: 28
                            width: Math.max(220, root.visualizerBarCount * 14 + 50)
                            radius: 14
                            color: Theme.alpha(Theme.surface, 0.60)
                            border.color: Theme.alpha(Theme.foreground, 0.12)
                            border.width: 1

                            Row {
                                anchors.centerIn: parent
                                spacing: 10

                                Text {
                                    text: "HOME EXPANDED:"
                                    font.family: "Outfit"
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    font.letterSpacing: 0.8
                                    color: Theme.alpha(Theme.accent, 0.85)
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                AudioVisualizer {
                                    anchors.verticalCenter: parent.verticalCenter
                                    active: root.isSimulating && root.visualizerEnabled
                                    wingMode: "full"
                                    barCount: root.visualizerBarCount
                                    style: root.visualizerStyle
                                    cavaValues: root.simulatedFrequencies
                                    height: 18
                                    barW: (root.visualizerStyle === "cava" ? 4.5 : 3.5)
                                    gap: 2.6
                                    visible: root.visualizerEnabled
                                }
                            }
                        }
                    }
                }

                // Simulation Controls Row
                RowLayout {
                    width: parent.width
                    spacing: 12

                    Text {
                        Layout.fillWidth: true
                        text: "Simulating live harmonic frequencies at 30 fps"
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: Theme.alpha(Theme.foreground, 0.50)
                    }

                    Rectangle {
                        Layout.preferredWidth: 136
                        Layout.preferredHeight: 32
                        radius: 16
                        color: root.isSimulating ? Theme.alpha(Theme.accent, 0.20) : Theme.alpha(Theme.surface, 0.70)
                        border.color: root.isSimulating ? Theme.accent : Theme.alpha(Theme.foreground, 0.15)
                        border.width: 1

                        Row {
                            anchors.centerIn: parent
                            spacing: 6

                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 10
                                height: 10
                                source: root.isSimulating ? root.pauseSvg : root.playSvg
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.isSimulating ? "Pause Simulation" : "Start Simulation"
                                font.family: "Outfit"
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: root.isSimulating ? Theme.accent : Theme.foreground
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.isSimulating = !root.isSimulating
                        }
                    }
                }
            }
                }
            }
        }

        // ── Tab 1: Control Center Customizer View ────────────────────────────
        Item {
            width: parent.width
            height: parent.height - 54
            visible: root.activeTab === 1

            ControlCenterSection {
                id: ccSection
                anchors.fill: parent
                onChangesStaged: {
                    root.localIslandDirty = true
                    if (typeof window !== "undefined" && window) {
                        window.isDirty = true
                    }
                }
            }
        }
    }
}
