import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "."

Item {
    id: root

    readonly property real requiredWidth: {
        if (root.islandStyle === "orbital") return (orbitalItem && orbitalItem.width > 0) ? Math.ceil(orbitalItem.width + 16) : 340
        if (root.islandStyle === "minimal_rail") return (minimalRailItem && minimalRailItem.width > 0) ? Math.ceil(minimalRailItem.width + 16) : 586
        return (prismBladeItem && prismBladeItem.width > 0) ? Math.ceil(prismBladeItem.width + 16) : 384
    }
    implicitWidth: requiredWidth
    implicitHeight: 36
    clip: false

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    property string timeString: "12:00 PM"
    property int activeWorkspace: (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id > 0) ? Hyprland.focusedWorkspace.id : 1
    property bool isBottom: false
    property string dateString: ""
    property string ramString: "RAM 5.6 GB"
    property string netDownString: "0B"
    property string netUpString: "0B"
    readonly property string dayOfWeek: {
        var d = new Date()
        var days = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
        return days[d.getDay()]
    }

    readonly property var wsLabels: {
        if (root.islandStyle === "orbital") return ["1", "2", "3", "4", "5"]
        if (root.islandStyle === "minimal_rail") return ["✦", "◈", "◆", "❖", "⬡"]
        return ["01", "02", "03", "04", "05"]
    }

    readonly property string effectiveVizStyle: {
        if (root.visualizerStyle && root.visualizerStyle !== "wave") return root.visualizerStyle
        if (root.islandStyle === "minimal_rail") return "hairline"
        return "wave"
    }

    property bool hasNotification: false
    property var currentNotification: null
    property int notificationCount: 0
    // Measured height of the notification content — shell.qml reads this to size the island
    readonly property real notifContentHeight: notifContentCol.implicitHeight + 20 // 10px top + 10px bottom margin

    property bool hasOsd: false
    property string osdType: "volume"
    property real osdValue: 0.5
    property string osdLabel: ""
    property string osdIcon: ""
    property string osdSubLabel: ""
    signal triggerOsd(string type, real value, string label, string icon, string subLabel)

    property bool audioMonitorInitialized: false
    property string lastSinkState: ""
    property string lastSourceState: ""
    property bool hyprlandLayoutInitialized: false
    property string lastHyprlandLayout: ""

    property bool isTimerActive: false
    property int timerRemaining: 0
    property int timerTotal: 5
    property bool isAudioPlaying: false
    property var cavaBars: [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
    property bool visualizerEnabled: true
    property string visualizerStyle: "wave"
    property string islandStyle: "prism_blade"
    property real surfaceOpacity: 0.84
    property int visualizerBarCount: 8
    property real animProgress: 0.0
    property bool matrixStreamEnabled: false

    // Compact Notch Pill Toggles (driven reactively from island.json)
    property bool pillWorkspaces: true
    property bool pillClock: true
    property bool pillBattery: true
    property bool pillVolume: true
    property bool pillNotifications: true

    function applyPillPrefs(raw) {
        if (!raw || !raw.trim()) return
        try {
            var d = JSON.parse(raw.trim())
            if (d.collapsed_pills) {
                if (d.collapsed_pills.workspaces !== undefined) root.pillWorkspaces = Boolean(d.collapsed_pills.workspaces)
                if (d.collapsed_pills.clock !== undefined) root.pillClock = Boolean(d.collapsed_pills.clock)
                if (d.collapsed_pills.battery !== undefined) root.pillBattery = Boolean(d.collapsed_pills.battery)
                if (d.collapsed_pills.volume !== undefined) root.pillVolume = Boolean(d.collapsed_pills.volume)
                if (d.collapsed_pills.notifications !== undefined) root.pillNotifications = Boolean(d.collapsed_pills.notifications)
            }
        } catch(e) {}
    }

    FileView {
        id: collapsedPillsWatcher
        path: root.homeDir + "/.local/share/hyprconf/island.json"
        watchChanges: true
        onLoaded: root.applyPillPrefs(text())
        onFileChanged: reload()
    }

    // Hardware & Media Status
    property real currentVolume: 0.50
    property bool isDraggingVolume: false
    property bool isMuted: false
    property bool hasBattery: false
    property bool isLaptop: false
    property bool batHasSysfs: false
    property real batteryPct: -1
    property string batteryStatus: "Discharging"
    property bool isCharging: false
    property bool isScreenRecording: false
    property bool isMicActive: false
    property int systemMode: 0 // 0: Normal, 1: Game, 2: Class/Presentation

    function applySystemModeText(raw) {
        if (!raw) return
        var m = parseInt(raw.trim(), 10)
        if (!isNaN(m)) root.systemMode = Math.max(0, Math.min(2, m))
    }

    function cycleSystemMode() {
        var nextMode = (root.systemMode + 1) % 3
        root.systemMode = nextMode
        Quickshell.execDetached(["bash", root.homeDir + "/.hyprconf/hypr/scripts/sh/system-mode.sh", "--cycle"])
    }

    Process {
        id: collapsedModeReader
        command: ["sh", "-c", "cat \"$1/.local/share/hyprconf/.cache/system_mode.state\" 2>/dev/null || cat \"$1/.local/share/hyprconf/.cache/gamemode.state\" 2>/dev/null || echo '0'", "_", root.homeDir]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.applySystemModeText(text)
        }
    }

    FileView {
        id: collapsedModeWatcher
        path: root.homeDir + "/.local/share/hyprconf/.cache/system_mode.state"
        watchChanges: true
        onLoaded: root.applySystemModeText(text())
        onFileChanged: reload()
    }

    signal clockClicked()
    signal notificationClicked()
    signal dismissNotificationClicked()
    signal notificationHovered(bool hovered)
    signal cancelTimerClicked()
    signal minimalClockHovered(bool hovered)
    property bool isWorkspaceAreaHovered: false

    function updateWsHoverState() {
        var h = false
        if (typeof wsPrismHover !== "undefined" && wsPrismHover && wsPrismHover.hovered) h = true
        if (typeof wsOrbitalHover !== "undefined" && wsOrbitalHover && wsOrbitalHover.hovered) h = true
        if (typeof wsMinimalHover !== "undefined" && wsMinimalHover && wsMinimalHover.hovered) h = true
        root.isWorkspaceAreaHovered = h
    }

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string bellSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>')
    readonly property string modeNormalSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="3" width="20" height="14" rx="2"/><line x1="8" y1="21" x2="16" y2="21"/><line x1="12" y1="17" x2="12" y2="21"/></svg>')
    readonly property string modeGameSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#22c55e" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><line x1="6" x2="10" y1="12" y2="12"/><line x1="8" x2="8" y1="10" y2="14"/><line x1="15" x2="15.01" y1="13" y2="13"/><line x1="18" x2="18.01" y1="11" y2="11"/><path d="M17.32 5H6.68a4 4 0 0 0-3.98 3.59C2.6 9.42 2 14.46 2 16a3 3 0 0 0 3 3c1 0 1.5-.5 2-1l1.41-1.41A2 2 0 0 1 9.83 16h4.34a2 2 0 0 1 1.41.59L17 18c.5.5 1 1 2 1a3 3 0 0 0 3-3c0-1.55-.6-6.58-.69-7.26A4 4 0 0 0 17.32 5z"/></svg>')
    readonly property string modeClassSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#f59e0b" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M2 3h20"/><path d="M21 3v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V3"/><path d="m7 21 5-5 5 5"/></svg>')

    component IslandModeIndicator : Item {
        id: modeInd
        property int iconSize: 13
        width: iconSize + 2
        height: 18
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined

        Image {
            anchors.centerIn: parent
            width: modeInd.iconSize
            height: modeInd.iconSize
            source: root.systemMode === 1 ? root.modeGameSvg : (root.systemMode === 2 ? root.modeClassSvg : root.modeNormalSvg)
            opacity: root.systemMode === 0 ? 0.72 : 1.0
            scale: modeMouse.containsMouse ? 1.15 : 1.0
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            visible: root.systemMode !== 0
            width: 4
            height: 4
            radius: 2
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 0
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.systemMode === 1 ? "#22c55e" : "#f59e0b"
        }

        MouseArea {
            id: modeMouse
            anchors.fill: parent
            anchors.margins: -3
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) {
                mouse.accepted = true
                root.cycleSystemMode()
            }
        }
    }

    component IslandNotifBell : Item {
        id: bellInd
        property int iconSize: 13
        property int badgeHeight: 12
        property int badgeFontSize: 8
        width: (root.notificationCount > 0) ? (iconSize + 7) : (iconSize + 2)
        height: 18
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        clip: false
        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        Image {
            id: bellIconImg
            width: bellInd.iconSize
            height: bellInd.iconSize
            source: root.bellSvg
            anchors.centerIn: parent
            opacity: (root.notificationCount > 0) ? 1.0 : 0.72
            Behavior on opacity { NumberAnimation { duration: 180 } }
        }

        Rectangle {
            id: notifDotBadge
            visible: root.notificationCount > 0
            opacity: visible ? 1.0 : 0.0
            scale: visible ? 1.0 : 0.0
            anchors.top: bellIconImg.top
            anchors.topMargin: -4
            anchors.right: bellIconImg.right
            anchors.rightMargin: -6
            width: Math.max(bellInd.badgeHeight, bellCountText.implicitWidth + 4)
            height: bellInd.badgeHeight
            radius: bellInd.badgeHeight / 2
            color: Theme.error
            border.color: Theme.background
            border.width: 1.1
            z: 10

            Behavior on opacity { NumberAnimation { duration: 200 } }
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

            SequentialAnimation {
                id: bellPulseAnim
                loops: 3
                NumberAnimation { target: notifDotBadge; property: "scale"; to: 1.15; duration: 450; easing.type: Easing.InOutQuad }
                NumberAnimation { target: notifDotBadge; property: "scale"; to: 1.0; duration: 450; easing.type: Easing.InOutQuad }
            }

            Connections {
                target: root
                function onNotificationCountChanged() {
                    if (root.notificationCount > 0) bellPulseAnim.restart()
                }
            }

            Text {
                id: bellCountText
                anchors.centerIn: parent
                text: root.notificationCount > 99 ? "99+" : root.notificationCount.toString()
                font.family: "Outfit"
                font.pixelSize: bellInd.badgeFontSize
                font.weight: Font.Black
                color: "#ffffff"
            }
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -3
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) {
                mouse.accepted = true
                root.notificationClicked()
            }
        }
    }
    readonly property string cameraSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M23 19a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h4l2-3h6l2 3h4a2 2 0 0 1 2 2z"/><circle cx="12" cy="13" r="4"/></svg>')
    readonly property string closeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>')
    readonly property string chipSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="4" width="16" height="16" rx="2"/><rect x="9" y="9" width="6" height="6"/><path d="M9 1v3M15 1v3M9 20v3M15 20v3M20 9h3M20 14h3M1 9h3M1 14h3"/></svg>')
    readonly property string speakerSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M15.54 8.46a5 5 0 0 1 0 7.07"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14"/></svg>')
    readonly property string speakerMuteSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line x1="23" y1="9" x2="17" y2="15"/><line x1="17" y1="9" x2="23" y2="15"/></svg>')
    readonly property string micSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2a3 3 0 0 0-3 3v7a3 3 0 0 0 6 0V5a3 3 0 0 0-3-3z"/><path d="M19 10v2a7 7 0 0 1-14 0v-2"/><line x1="12" y1="19" x2="12" y2="23"/><line x1="8" y1="23" x2="16" y2="23"/></svg>')
    readonly property string micMuteSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.error + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="1" y1="1" x2="23" y2="23"/><path d="M9 9v3a3 3 0 0 0 5.12 2.12M15 9.34V5a3 3 0 0 0-5.94-.6"/><path d="M17 16.95A7 7 0 0 1 5 12v-2m14 0v2a7 7 0 0 1-.11 1.23"/><line x1="12" y1="19" x2="12" y2="23"/><line x1="8" y1="23" x2="16" y2="23"/></svg>')
    readonly property string sunSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg>')
    readonly property string keyboardSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="4" width="20" height="16" rx="2" ry="2"/><line x1="6" y1="8" x2="6" y2="8"/><line x1="10" y1="8" x2="10" y2="8"/><line x1="14" y1="8" x2="14" y2="8"/><line x1="18" y1="8" x2="18" y2="8"/><line x1="6" y1="12" x2="6" y2="12"/><line x1="10" y1="12" x2="10" y2="12"/><line x1="14" y1="12" x2="14" y2="12"/><line x1="18" y1="12" x2="18" y2="12"/><line x1="8" y1="16" x2="16" y2="16"/></svg>')
    readonly property string ethernetSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 4h16c1.1 0 2 .9 2 2v10c0 1.1-.9 2-2 2h-4v2h2v2H6v-2h2v-2H4c-1.1 0-2-.9-2-2V6c0-1.1.9-2 2-2z"/><path d="M7 9h2v4H7zM11 9h2v4h-2zM15 9h2v4h-2z"/></svg>')
    readonly property string wifiSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1.2" fill="' + Theme.accent + '"/></svg>')

    readonly property string wifiSvgDisabled: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="1" y1="1" x2="23" y2="23"/><path d="M16.72 11.06A10.94 10.94 0 0 1 19 12.55"/><path d="M5 12.55a10.94 10.94 0 0 1 5.17-2.39"/><path d="M10.71 5.05A16 16 0 0 1 22.58 9"/><path d="M1.42 9a15.91 15.91 0 0 1 4.7-2.88"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1.2" fill="' + Theme.muted + '"/></svg>')
    readonly property string wifiSvgHigh: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1.2" fill="' + Theme.accent + '"/></svg>')
    readonly property string wifiSvgMid: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1.2" fill="' + Theme.accent + '"/></svg>')
    readonly property string wifiSvgLow: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><circle cx="12" cy="20" r="1.2" fill="' + Theme.accent + '"/></svg>')
    readonly property string wifiSvgMin: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="20" r="1.8" fill="' + Theme.accent + '"/></svg>')

    function getWifiSvg(signal, isEnabled) {
        if (!isEnabled) return root.wifiSvgDisabled
        if (signal >= 75) return root.wifiSvgHigh
        if (signal >= 50) return root.wifiSvgMid
        if (signal >= 25) return root.wifiSvgLow
        return root.wifiSvgMin
    }

    property var occupiedWorkspaces: []
    property var wsWindowCounts: ({})

    function updateOccupiedWorkspaces() {
        var occ = []
        var counts = {}
        var wsList = (Hyprland.workspaces && Hyprland.workspaces.values) ? Hyprland.workspaces.values : []
        for (var i = 0; i < wsList.length; i++) {
            var w = wsList[i]
            if (!w || w.id <= 0) continue
            var wins = (w.toplevels && w.toplevels.values) ? w.toplevels.values.length : ((w.lastIpcObject && w.lastIpcObject.windows !== undefined) ? w.lastIpcObject.windows : 0)
            if (wins > 0) {
                if (occ.indexOf(w.id) === -1) occ.push(w.id)
                counts[w.id] = wins
            }
        }
        var tls = (Hyprland.toplevels && Hyprland.toplevels.values) ? Hyprland.toplevels.values : []
        var tlCounts = {}
        for (var j = 0; j < tls.length; j++) {
            var tl = tls[j]
            if (!tl) continue
            var obj = tl.lastIpcObject || ({})
            if (obj.hidden || obj.mapped === false) continue
            var wid = (obj.workspace && obj.workspace.id) ? obj.workspace.id : (tl.workspace ? tl.workspace.id : -1)
            if (wid > 0) {
                if (occ.indexOf(wid) === -1) occ.push(wid)
                tlCounts[wid] = (tlCounts[wid] || 0) + 1
            }
        }
        for (var k in tlCounts) {
            counts[k] = Math.max(counts[k] || 0, tlCounts[k])
        }
        root.occupiedWorkspaces = occ
        root.wsWindowCounts = counts
    }

    Component.onCompleted: updateOccupiedWorkspaces()

    Connections {
        target: Hyprland.workspaces ? Hyprland.workspaces : null
        function onValuesChanged() { root.updateOccupiedWorkspaces() }
    }

    Connections {
        target: Hyprland.toplevels ? Hyprland.toplevels : null
        function onValuesChanged() { root.updateOccupiedWorkspaces() }
    }

    // ── NATIVE ZERO-LATENCY HYPRLAND WORKSPACE INTEGRATION ───────────────────
    Connections {
        target: Hyprland

        function onFocusedWorkspaceChanged() {
            if (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id > 0) {
                root.activeWorkspace = Hyprland.focusedWorkspace.id
            }
            Hyprland.refreshWorkspaces()
            root.updateOccupiedWorkspaces()
        }

        function onRawEvent(event) {
            if (event.name === "workspace" || event.name === "workspacev2") {
                var ws = parseInt(event.data, 10)
                if (!isNaN(ws) && ws > 0) {
                    root.activeWorkspace = ws
                }
                Hyprland.refreshWorkspaces()
                root.updateOccupiedWorkspaces()
            } else if (event.name === "openwindow" || event.name === "closewindow" || event.name === "movewindow" || event.name === "createworkspace" || event.name === "destroyworkspace" || event.name === "windowtitlev2") {
                Hyprland.refreshWorkspaces()
                Hyprland.refreshToplevels()
                root.updateOccupiedWorkspaces()
            } else if (event.name === "activelayout") {
                if (event.data && event.data.length > 0) {
                    var parts = event.data.split(",")
                    var layout = (parts.length > 1) ? parts[1].trim() : parts[0].trim()
                    if (layout.length > 0 && root.hyprlandLayoutInitialized && layout !== root.lastHyprlandLayout) {
                        root.triggerOsd("input", 0, layout, "keyboard", "Keyboard Layout")
                    }
                    root.lastHyprlandLayout = layout
                    root.hyprlandLayoutInitialized = true
                }
            }
        }
    }

    Process {
        id: wsProc
        command: []
    }

    function switchWorkspace(id) {
        root.activeWorkspace = id
        wsProc.running = false
        wsProc.command = ["hyprctl", "eval", "hl.dispatch(hl.dsp.focus({ workspace = " + id + " }))"]
        wsProc.running = true
    }

    // ── LIVE AUDIO MONITOR (ZERO-LATENCY PIPEWIRE STREAM) ────────────────────
    Process {
        id: audioMonitorProc
        command: [Quickshell.env("HOME") + "/.hyprconf/hypr/scripts/py/audio-monitor.py"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                if (!data || data.length === 0) return
                var line = data.trim()
                if (line.indexOf("sink:") === 0) {
                    var rest = line.substring(5)
                    var parts = rest.split(":")
                    if (parts.length >= 2) {
                        var v = parseFloat(parts[0])
                        var m = (parts[1] === "1")
                        if (!isNaN(v) && !root.isDraggingVolume) {
                            root.currentVolume = Math.max(0.0, Math.min(1.0, v))
                        }
                        root.isMuted = m
                        if (root.audioMonitorInitialized && rest !== root.lastSinkState) {
                            var pctStr = Math.round(v * 100) + "%"
                            var sIcon = m ? "volume-mute" : (v > 0.5 ? "volume-high" : (v > 0 ? "volume-low" : "volume-mute"))
                            root.triggerOsd("volume", Math.round(v * 100), m ? "Muted" : pctStr, sIcon, "")
                        }
                        root.lastSinkState = rest
                    }
                } else if (line.indexOf("source:") === 0) {
                    var rest = line.substring(7)
                    var parts = rest.split(":")
                    if (parts.length >= 2) {
                        var v = parseFloat(parts[0])
                        var m = (parts[1] === "1")
                        if (root.audioMonitorInitialized && rest !== root.lastSourceState) {
                            var pctStr = Math.round(v * 100) + "%"
                            var mIcon = m ? "mic-mute" : "mic"
                            root.triggerOsd("mic", Math.round(v * 100), m ? "Muted" : pctStr, mIcon, "")
                        }
                        root.lastSourceState = rest
                    }
                } else if (line.indexOf("rec_active:") === 0) {
                    root.isScreenRecording = (line.substring(11).trim() === "1")
                } else if (line.indexOf("mic_active:") === 0) {
                    root.isMicActive = (line.substring(11).trim() === "1")
                }
                if (!root.audioMonitorInitialized && root.lastSinkState.length > 0) {
                    root.audioMonitorInitialized = true
                }
            }
        }
    }

    // ── BATTERY & NETWORK STATUS (HIGH-PRECISION SYSFS + UPOWER + MOCK WATCHERS) ──
    property bool batDetectedDone: false
    property bool hasMockBattery: false

    function applyBatteryObj(d, fromMock) {
        if (!d || d.has_battery === undefined) return false
        if (fromMock) root.hasMockBattery = true
        root.hasBattery = Boolean(d.has_battery)
        if (d.is_laptop !== undefined) root.isLaptop = Boolean(d.is_laptop)
        if (d.has_sysfs !== undefined) root.batHasSysfs = Boolean(d.has_sysfs)
        var pctVal = parseFloat(d.percent)
        root.batteryPct = (!isNaN(pctVal) && pctVal >= 0) ? Math.max(0, Math.min(100, pctVal)) : -1
        root.batteryStatus = d.status || "Discharging"
        var sl = root.batteryStatus.toLowerCase()
        root.isCharging = (d.is_charging !== undefined)
            ? Boolean(d.is_charging)
            : (sl.indexOf("charging") !== -1 && sl.indexOf("dis") === -1 && sl.indexOf("not") === -1)
        return true
    }

    function clearMockBatteryState() {
        if (root.hasMockBattery) {
            root.hasMockBattery = false
            root.hasBattery = false
            root.batteryPct = -1
            if (!batDetectProc.running) batDetectProc.running = true
        }
    }

    FileView {
        id: mockBatView1
        path: root.homeDir + "/.local/share/hyprconf/.cache/mock_battery.json"
        watchChanges: true
        onLoaded: {
            try {
                if (text().trim()) root.applyBatteryObj(JSON.parse(text().trim()), true)
                else root.clearMockBatteryState()
            } catch(e) {}
        }
        onLoadFailed: root.clearMockBatteryState()
        onFileChanged: reload()
    }

    FileView {
        id: mockBatView2
        path: root.homeDir + "/.hyprconf/hypr/.cache/mock_battery.json"
        watchChanges: true
        onLoaded: {
            try {
                if (!mockBatView1.loaded && text().trim()) root.applyBatteryObj(JSON.parse(text().trim()), true)
                else if (!mockBatView1.loaded) root.clearMockBatteryState()
            } catch(e) {}
        }
        onLoadFailed: {
            if (!mockBatView1.loaded) root.clearMockBatteryState()
        }
        onFileChanged: reload()
    }

    // One-shot startup / UPower battery detection (0 polling overhead on desktops)
    Process {
        id: batDetectProc
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-battery.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root.batDetectedDone = true
                if (root.hasMockBattery) return
                try {
                    if (text && text.trim().length > 0) {
                        root.applyBatteryObj(JSON.parse(text.trim()), false)
                    }
                } catch(e) {}
            }
        }
    }

    // Ultra-lightweight sysfs energy/charge precision reader (~1ms, only runs on laptops with sysfs)
    Process {
        id: batSysfsProc
        command: [
            "sh", "-c",
            "awk '" +
            "BEGIN{en=0;ef=0;cn=0;cf=0;cs=0;nc=0;st=\"\";chg=0; " +
            "for(i=1;i<ARGC;i++){d=ARGV[i]; " +
            "if((getline t<(d\"/type\"))<=0){continue} close(d\"/type\"); if(tolower(t)!=\"battery\")continue; " +
            "sc=\"\"; if((getline sc<(d\"/scope\"))>0){close(d\"/scope\")} if(tolower(sc)==\"device\")continue; " +
            "s=\"\"; if((getline s<(d\"/status\"))>0){close(d\"/status\"); if(st==\"\")st=s; if(tolower(s)~/charging/ && tolower(s)!~/dis|not/){st=s;chg=1}} " +
            "v1=\"\";v2=\"\"; if((getline v1<(d\"/energy_now\"))>0){close(d\"/energy_now\"); if((getline v2<(d\"/energy_full\"))<=0 || v2+0<=0){close(d\"/energy_full\"); if((getline v2<(d\"/energy_full_design\"))>0)close(d\"/energy_full_design\")} else {close(d\"/energy_full\")} if(v2+0>0){en+=v1+0;ef+=v2+0}} " +
            "c1=\"\";c2=\"\"; if((getline c1<(d\"/charge_now\"))>0){close(d\"/charge_now\"); if((getline c2<(d\"/charge_full\"))<=0 || c2+0<=0){close(d\"/charge_full\"); if((getline c2<(d\"/charge_full_design\"))>0)close(d\"/charge_full_design\")} else {close(d\"/charge_full\")} if(c2+0>0){cn+=c1+0;cf+=c2+0}} " +
            "cp=\"\"; if((getline cp<(d\"/capacity\"))>0){close(d\"/capacity\"); cs+=cp+0; nc++} " +
            "} " +
            "pct=-1; if(ef>0)pct=(en/ef)*100; else if(cf>0)pct=(cn/cf)*100; else if(nc>0)pct=cs/nc; " +
            "if(pct>100)pct=100; if(pct<0 && nc==0){printf \"-1|None|0\\n\"} else {if(pct<0)pct=0; if(st==\"\")st=\"Discharging\"; printf \"%.2f|%s|%d\\n\",pct,st,chg} " +
            "exit}' /sys/class/power_supply/*"
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.hasMockBattery) return
                var parts = (text || "").trim().split("|")
                if (parts.length >= 3) {
                    var pct = parseFloat(parts[0])
                    if (!isNaN(pct) && pct >= 0) {
                        root.hasBattery = true
                        root.isLaptop = true
                        root.batteryPct = Math.max(0, Math.min(100, pct))
                        root.batteryStatus = parts[1] || "Discharging"
                        root.isCharging = (parts[2] === "1")
                    }
                }
            }
        }
    }

    // ── NETWORK STATUS (EVENT-DRIVEN VIA NMCLI MONITOR) ──────────────────────
    property string barNetType: "none"
    property int barNetSignal: 0
    property bool barNetConnected: false

    Process {
        id: barNetFetcher
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "status"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (!text || text.trim().length === 0) return
                try {
                    var d = JSON.parse(text.trim())
                    root.barNetType = d.type || "none"
                    root.barNetSignal = d.signal || 0
                    root.barNetConnected = d.connected
                } catch(e) {}
            }
        }
    }

    Process {
        id: netMonitorProc
        command: ["nmcli", "monitor"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line && line.trim().length > 0 && !barNetFetcher.running) {
                    barNetFetcher.running = true
                }
            }
        }
    }

    Timer {
        id: batPollTimer
        interval: 10000
        repeat: true
        // Only wake periodically on laptop batteries or active Wi-Fi in minimal_rail mode
        running: (root.batDetectedDone && root.hasBattery && !root.hasMockBattery) || (root.barNetType === "wifi" && root.islandStyle === "minimal_rail")
        onTriggered: {
            if (root.hasBattery && !root.hasMockBattery) {
                if (root.batHasSysfs && !batSysfsProc.running) {
                    batSysfsProc.running = true
                } else if (!root.batHasSysfs && !batDetectProc.running) {
                    batDetectProc.running = true
                }
            }
            if (root.barNetType === "wifi" && root.islandStyle === "minimal_rail" && !barNetFetcher.running) {
                barNetFetcher.running = true
            }
        }
    }

    Process {
        id: volSetter
        command: []
    }

    function setVolume(pct) {
        pct = Math.max(0.0, Math.min(1.0, pct))
        root.currentVolume = pct
        root.isMuted = false
        volSetter.running = false
        volSetter.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", pct.toFixed(2)]
        volSetter.running = true
    }

    function toggleMute() {
        volSetter.running = false
        volSetter.command = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
        volSetter.running = true
        root.isMuted = !root.isMuted
    }

    // ── 1. STANDARD COLLAPSED BAR CONTAINER (STYLE SPECIFIC ARCHITECTURE) ────
    Item {
        id: standardContainer
        anchors.fill: parent
        opacity: (root.isTimerActive || root.hasNotification || root.hasOsd) ? 0.0 : 1.0
        scale: (root.isTimerActive || root.hasNotification || root.hasOsd) ? 0.94 : 1.0
        visible: opacity > 0.001

        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // ═════════════════════════════════════════════════════════════════════
        // STYLE 1: PRISM BLADE (ARCHITECTURAL SQUIRCLE HUD & TELEMETRY CORE)
        // ═════════════════════════════════════════════════════════════════════
        Item {
            id: prismBladeItem
            anchors.centerIn: parent
            width: Math.max(352, prismContentRow.implicitWidth + 24)
            height: 36
            clip: false
            visible: root.islandStyle !== "orbital" && root.islandStyle !== "minimal_rail"

            // Ambient accent underglow
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 4
                height: parent.height + 4
                radius: 13
                color: Theme.alpha(Theme.accent, 0.10)
                z: -2
            }

            // Precision squircle obsidian shell
            Rectangle {
                anchors.fill: parent
                radius: 11
                color: Theme.alpha(Theme.background, root.surfaceOpacity)
                border.color: Theme.alpha(Theme.accent, 0.44)
                border.width: 1.1
            }

            // Specular optical catchlight along top bezel
            Rectangle {
                anchors.top: parent.top
                anchors.topMargin: 1
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(48, parent.width - 36)
                height: 1
                radius: 0.5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.25; color: Theme.alpha(Theme.foreground, 0.16) }
                    GradientStop { position: 0.50; color: Theme.alpha(Theme.accent, 0.48) }
                    GradientStop { position: 0.75; color: Theme.alpha(Theme.foreground, 0.16) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            // Subtle bottom accent razor accent bar under center telemetry core
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 1
                anchors.horizontalCenter: parent.horizontalCenter
                width: 44
                height: 1.5
                radius: 0.75
                color: Theme.alpha(Theme.accent, 0.45)
            }

            Row {
                id: prismContentRow
                anchors.centerIn: parent
                spacing: 8
                height: parent.height
                clip: false

                // ── ZONE 1: RECESSED TABULAR WORKSPACE MATRIX ────────────────
                Rectangle {
                    id: wsClusterPrism
                    visible: root.pillWorkspaces
                    width: 124
                    height: 26
                    radius: 7
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.alpha(Theme.surface, 0.62)
                    border.color: Theme.alpha(Theme.foreground, 0.08)
                    border.width: 1
                    clip: false

                    HoverHandler {
                        id: wsPrismHover
                        onHoveredChanged: root.updateWsHoverState()
                    }

                    WheelHandler {
                        onWheel: function(event) {
                            var delta = (event.angleDelta.y > 0) ? -1 : 1
                            var nextWs = Math.max(1, Math.min(5, root.activeWorkspace + delta))
                            root.switchWorkspace(nextWs)
                        }
                    }

                    Row {
                        spacing: 2
                        height: parent.height
                        anchors.centerIn: parent

                        Repeater {
                            model: 5
                            Item {
                                readonly property int wsId: index + 1
                                readonly property bool isActive: (root.activeWorkspace === wsId)
                                readonly property bool isOccupied: (root.occupiedWorkspaces && root.occupiedWorkspaces.indexOf(wsId) !== -1)
                                readonly property int winCount: (root.wsWindowCounts && root.wsWindowCounts[wsId]) ? root.wsWindowCounts[wsId] : 0
                                readonly property string labelText: (index >= 0 && index < root.wsLabels.length) ? root.wsLabels[index] : ("0" + wsId)

                                width: 22
                                height: parent.height

                                Text {
                                    anchors.centerIn: parent
                                    text: parent.labelText
                                    font.family: "JetBrainsMono Nerd Font, Outfit"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: parent.isOccupied ? Theme.secondary : Theme.foreground
                                    opacity: parent.isActive ? 0.0 : (slotMousePrism.containsMouse ? 1.0 : (parent.isOccupied ? 0.92 : 0.40))
                                    scale: slotMousePrism.containsMouse ? 1.12 : 1.0
                                    Behavior on opacity { NumberAnimation { duration: 160 } }
                                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                }

                                // Window occupancy micro-pip on top-right corner of occupied inactive slots
                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.topMargin: 4
                                    anchors.right: parent.right
                                    anchors.rightMargin: 2.5
                                    width: parent.winCount > 1 ? 6 : 3.5
                                    height: 3.5
                                    radius: 1.75
                                    color: parent.winCount > 1 ? Theme.primary : Theme.accent
                                    visible: parent.isOccupied && !parent.isActive
                                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                }

                                MouseArea {
                                    id: slotMousePrism
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: function(mouse) {
                                        mouse.accepted = true
                                        root.switchWorkspace(parent.wsId)
                                    }
                                }
                            }
                        }
                    }

                    // Active Workspace Squircle Tile
                    Rectangle {
                        id: prismMedallion
                        readonly property int targetIndex: Math.max(0, Math.min(4, root.activeWorkspace - 1))
                        width: 22
                        height: 20
                        radius: 5.5
                        color: Theme.accent
                        z: 20
                        y: (parent.height - height) / 2
                        x: Math.round(3 + targetIndex * 24)

                        Behavior on x {
                            NumberAnimation {
                                duration: 260
                                easing.type: Easing.OutBack
                                easing.overshoot: 1.12
                            }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width + 4
                            height: parent.height + 4
                            radius: 7.5
                            color: Theme.alpha(Theme.accent, 0.22)
                            z: -1
                        }

                        Text {
                            anchors.centerIn: parent
                            text: (prismMedallion.targetIndex >= 0 && prismMedallion.targetIndex < root.wsLabels.length) ? root.wsLabels[prismMedallion.targetIndex] : ("0" + root.activeWorkspace)
                            font.family: "JetBrainsMono Nerd Font, Outfit"
                            font.pixelSize: 10
                            font.weight: Font.Black
                            color: Theme.background
                        }
                    }

                    // Gliding bottom laser rail tracking active workspace tile
                    Rectangle {
                        width: 16
                        height: 2
                        radius: 1
                        color: Theme.accent
                        z: 25
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: -1
                        x: prismMedallion.x + 3
                    }
                }

                // Hairline Separator 1
                Rectangle {
                    width: 1
                    height: 16
                    color: Theme.alpha(Theme.accent, 0.25)
                    anchors.verticalCenter: parent.verticalCenter
                }

                // ── ZONE 2: CENTER TELEMETRY CORE (SPECTRUM WINGS + TIME/DAY) ─
                Row {
                    spacing: 7
                    anchors.verticalCenter: parent.verticalCenter
                    clip: false

                    AudioVisualizer {
                        id: prismLeftViz
                        anchors.verticalCenter: parent.verticalCenter
                        active: root.isAudioPlaying && root.visualizerEnabled && root.visible && (root.islandStyle !== "orbital" && root.islandStyle !== "minimal_rail")
                        wingMode: "left"
                        barCount: Math.max(2, Math.floor(root.visualizerBarCount / 2))
                        style: root.effectiveVizStyle
                        cavaValues: root.cavaBars
                        height: 16
                        barW: 2.4
                        gap: 1.8
                        visible: width > 0
                        width: (root.isAudioPlaying && root.visualizerEnabled) ? implicitWidth : 0
                        opacity: (root.isAudioPlaying && root.visualizerEnabled) ? Math.max(0.0, 1.0 - root.animProgress * 2.5) : 0.0
                        clip: true
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    }

                    Item {
                        visible: root.pillClock
                        width: prismClockRow.implicitWidth
                        height: 26
                        anchors.verticalCenter: parent.verticalCenter

                        Row {
                            id: prismClockRow
                            spacing: 6
                            anchors.centerIn: parent

                            // Signature 45° angular diamond core beacon
                            Rectangle {
                                width: 5
                                height: 5
                                radius: 1
                                rotation: 45
                                color: Theme.accent
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: root.timeString
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                font.letterSpacing: 0.3
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            // Compact accented weekday chip
                            Rectangle {
                                width: prismDayText.implicitWidth + 8
                                height: 15
                                radius: 4
                                color: Theme.alpha(Theme.accent, 0.14)
                                border.color: Theme.alpha(Theme.accent, 0.32)
                                border.width: 0.8
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    id: prismDayText
                                    anchors.centerIn: parent
                                    text: root.dayOfWeek
                                    font.family: "Outfit"
                                    font.pixelSize: 9
                                    font.weight: Font.Black
                                    font.letterSpacing: 0.6
                                    color: Theme.accent
                                }
                            }

                            IslandMediaIndicators {
                                isScreenRecording: root.isScreenRecording
                                isMicActive: root.isMicActive
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.clockClicked()
                        }
                    }

                    AudioVisualizer {
                        id: prismRightViz
                        anchors.verticalCenter: parent.verticalCenter
                        active: root.isAudioPlaying && root.visualizerEnabled && root.visible && (root.islandStyle !== "orbital" && root.islandStyle !== "minimal_rail")
                        wingMode: "right"
                        barCount: Math.max(2, Math.floor(root.visualizerBarCount / 2))
                        style: root.effectiveVizStyle
                        cavaValues: root.cavaBars
                        height: 16
                        barW: 2.4
                        gap: 1.8
                        visible: width > 0
                        width: (root.isAudioPlaying && root.visualizerEnabled) ? implicitWidth : 0
                        opacity: (root.isAudioPlaying && root.visualizerEnabled) ? Math.max(0.0, 1.0 - root.animProgress * 2.5) : 0.0
                        clip: true
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    }
                }

                // Hairline Separator 2
                Rectangle {
                    width: 1
                    height: 16
                    color: Theme.alpha(Theme.accent, 0.25)
                    anchors.verticalCenter: parent.verticalCenter
                }

                // ── ZONE 3: RIGHT RECESSED UTILITY MICRO-BAY ─────────────────
                Rectangle {
                    height: 26
                    width: prismRightRow.implicitWidth + 14
                    radius: 7
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.alpha(Theme.surface, 0.62)
                    border.color: Theme.alpha(Theme.foreground, 0.08)
                    border.width: 1
                    clip: false

                    Row {
                        id: prismRightRow
                        anchors.centerIn: parent
                        spacing: 7

                        // A. Interactive Volume Trigger + Inline Micro-Gauge
                        Item {
                            visible: root.pillVolume
                            width: 36
                            height: 20
                            anchors.verticalCenter: parent.verticalCenter

                            Row {
                                anchors.centerIn: parent
                                spacing: 4

                                Image {
                                    width: 13
                                    height: 13
                                    source: root.isMuted ? root.speakerMuteSvg : root.speakerSvg
                                    opacity: root.isMuted ? 0.50 : 1.0
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Rectangle {
                                    width: 16
                                    height: 3.5
                                    radius: 1.75
                                    color: Theme.alpha(Theme.foreground, 0.20)
                                    anchors.verticalCenter: parent.verticalCenter

                                    Rectangle {
                                        width: Math.max(root.isMuted ? 0 : 2, parent.width * (root.isMuted ? 0 : root.currentVolume))
                                        height: parent.height
                                        radius: parent.radius
                                        color: Theme.accent
                                        Behavior on width { NumberAnimation { duration: 120 } }
                                    }
                                }
                            }

                            WheelHandler {
                                onWheel: function(event) {
                                    var delta = (event.angleDelta.y > 0) ? 0.05 : -0.05
                                    root.setVolume(root.currentVolume + delta)
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(mouse) {
                                    mouse.accepted = true
                                    root.toggleMute()
                                }
                            }
                        }

                        // Subtle divider
                        Rectangle {
                            width: 1
                            height: 10
                            color: Theme.alpha(Theme.foreground, 0.14)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        // B. Adaptive Hardware Status: Net icon on Desktop OR Battery Pill on Laptop
                        Item {
                            width: 15
                            height: 15
                            anchors.verticalCenter: parent.verticalCenter
                            visible: root.pillBattery && (!root.hasBattery || root.batteryPct < 0)

                            Image {
                                anchors.centerIn: parent
                                width: 13
                                height: 13
                                source: root.barNetType === "ethernet" ? root.ethernetSvg : root.getWifiSvg(root.barNetSignal, true)
                            }
                        }

                        IslandBatteryIndicator {
                            hasBattery: root.hasBattery && root.pillBattery
                            batteryPct: root.batteryPct
                            batteryStatus: root.batteryStatus
                            isCharging: root.isCharging
                            anchors.verticalCenter: parent.verticalCenter
                            onClicked: root.clockClicked()
                        }

                        // C. Current System Mode Icon (Normal / Game / Class)
                        IslandModeIndicator {
                            iconSize: 13
                        }

                        // D. Notification Bell with Unread Badge
                        IslandNotifBell {
                            visible: root.pillNotifications
                            iconSize: 13
                            badgeHeight: 12
                            badgeFontSize: 8
                        }
                    }
                }
            }
        }



        // ═════════════════════════════════════════════════════════════════════
        // STYLE 2: ORBITAL SATELLITE (ACTION BUTTON & TOP-BORDER PEARL — IMAGE 2)
        // ═════════════════════════════════════════════════════════════════════
        Item {
            id: orbitalItem
            anchors.centerIn: parent
            width: Math.max(328, orbitalContentRow.implicitWidth + 32)
            height: 34
            clip: false
            visible: root.islandStyle === "orbital"

            // Ambient Glow Halo
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 4
                height: parent.height + 4
                radius: 19
                color: Theme.alpha(Theme.accent, 0.15)
                z: -1
            }

            // Main Pill Background
            Rectangle {
                anchors.fill: parent
                radius: 17
                color: Theme.alpha(Theme.background, root.surfaceOpacity)
                border.color: Theme.alpha(Theme.accent, 0.55)
                border.width: 1.2
            }

            // Main Horizontal Content Row (Matching Image 2)
            Row {
                id: orbitalContentRow
                anchors.centerIn: parent
                spacing: 10

                // 1. Action Knob Button (Circle with minus inside)
                Rectangle {
                    width: 24
                    height: 24
                    radius: 12
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.centerIn: parent
                        width: 9
                        height: 2.2
                        radius: 1.1
                        color: Theme.background
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.clockClicked()
                    }
                }

                // 2. Workspaces with Western digits 1, 2, 3, 4, 5
                Item {
                    id: wsClusterOrbital
                    visible: root.pillWorkspaces
                    width: 128
                    height: 24
                    anchors.verticalCenter: parent.verticalCenter

                    HoverHandler {
                        id: wsOrbitalHover
                        onHoveredChanged: root.updateWsHoverState()
                    }

                    WheelHandler {
                        onWheel: function(event) {
                            var delta = (event.angleDelta.y > 0) ? -1 : 1
                            var nextWs = Math.max(1, Math.min(5, root.activeWorkspace + delta))
                            root.switchWorkspace(nextWs)
                        }
                    }

                    Row {
                        id: slotsRowOrbital
                        spacing: 5
                        anchors.centerIn: parent
                        height: parent.height

                        Repeater {
                            model: 5
                            Item {
                                readonly property int wsId: index + 1
                                readonly property bool isActive: (root.activeWorkspace === wsId)
                                readonly property bool isOccupied: (root.occupiedWorkspaces && root.occupiedWorkspaces.indexOf(wsId) !== -1)
                                readonly property var digits: ["1", "2", "3", "4", "5"]
                                readonly property string labelText: (index >= 0 && index < digits.length) ? digits[index] : wsId.toString()

                                width: 20
                                height: parent.height

                                Text {
                                    anchors.centerIn: parent
                                    text: parent.labelText
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: parent.isOccupied ? Theme.secondary : Theme.foreground
                                    opacity: parent.isActive ? 0.0 : (slotMouseOrbital.containsMouse ? 1.0 : (parent.isOccupied ? 0.95 : 0.65))
                                    scale: slotMouseOrbital.containsMouse ? 1.2 : 1.0
                                    Behavior on opacity { NumberAnimation { duration: 180 } }
                                    Behavior on scale { NumberAnimation { duration: 140 } }
                                }

                                MouseArea {
                                    id: slotMouseOrbital
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: function(mouse) {
                                        mouse.accepted = true
                                        root.switchWorkspace(parent.wsId)
                                    }
                                }
                            }
                        }
                    }

                    // Active Workspace Squircle Badge
                    Rectangle {
                        id: orbitalMedallion
                        readonly property int targetIndex: Math.max(0, Math.min(4, root.activeWorkspace - 1))
                        width: 22
                        height: 22
                        radius: 5
                        color: Theme.accent
                        z: 20
                        y: (parent.height - height) / 2
                        x: {
                            var sw = 20
                            var sp = 5
                            var totalW = 5 * sw + 4 * sp
                            var rowStart = (parent.width - totalW) / 2
                            var centerX = rowStart + targetIndex * (sw + sp) + sw / 2
                            return Math.round(centerX - width / 2)
                        }

                        Behavior on x {
                            NumberAnimation {
                                duration: 280
                                easing.type: Easing.OutBack
                                easing.overshoot: 1.15
                            }
                        }

                        Text {
                            readonly property var digits: ["1", "2", "3", "4", "5"]
                            anchors.centerIn: parent
                            text: (orbitalMedallion.targetIndex >= 0 && orbitalMedallion.targetIndex < digits.length) ? digits[orbitalMedallion.targetIndex] : root.activeWorkspace.toString()
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.background
                        }
                    }
                }

                // 3. Vertical hairline divider |
                Rectangle {
                    width: 1
                    height: 14
                    color: Theme.alpha(Theme.accent, 0.40)
                    anchors.verticalCenter: parent.verticalCenter
                }

                // 4. Notification Bell Icon with Dynamic Count Badge
                IslandNotifBell {
                    visible: root.pillNotifications
                    iconSize: 14
                    badgeHeight: 13
                    badgeFontSize: 8
                }

                // 5. Clock Area with Media, Battery & Mode Indicators
                Row {
                    spacing: 6
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        visible: root.pillClock
                        text: root.timeString
                        font.family: "Outfit"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.clockClicked()
                        }
                    }

                    // Live Screen Recording & Microphone Indicators beside the clock
                    IslandMediaIndicators {
                        isScreenRecording: root.isScreenRecording
                        isMicActive: root.isMicActive
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Laptop Battery Indicator beside the clock
                    IslandBatteryIndicator {
                        hasBattery: root.hasBattery && root.pillBattery
                        batteryPct: root.batteryPct
                        batteryStatus: root.batteryStatus
                        isCharging: root.isCharging
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: root.clockClicked()
                    }

                    // Active System Mode Indicator (Normal / Game / Class)
                    IslandModeIndicator {
                        iconSize: 13
                    }
                }
            }

            // The Protruding Satellite Pearl (overlaps the top border right above active workspace!)
            Item {
                id: orbitalPearl
                visible: root.pillWorkspaces
                z: 40
                width: 8
                height: 8
                y: -4
                x: {
                    var wsClusterX = (orbitalItem.width - orbitalContentRow.width) / 2 + 24 + 10
                    return wsClusterX + orbitalMedallion.x + orbitalMedallion.width / 2 - width / 2
                }

                Behavior on x {
                    NumberAnimation {
                        duration: 280
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.15
                    }
                }

                // Diffuse glowing halo ring
                Rectangle {
                    anchors.centerIn: parent
                    width: 13
                    height: 13
                    radius: 6.5
                    color: Theme.alpha(Theme.accent, 0.28)
                    border.color: Theme.alpha(Theme.accent, 0.60)
                    border.width: 1
                }

                // Solid radiant center pearl
                Rectangle {
                    anchors.centerIn: parent
                    width: 6.5
                    height: 6.5
                    radius: 3.25
                    color: Theme.accent
                }
            }
        }

        // ═════════════════════════════════════════════════════════════════════
        // STYLE 3: MINIMAL DUAL-RAIL (ANIMATED RYOKU MATRIX CONVEYOR STREAM)
        // ═════════════════════════════════════════════════════════════════════
        Item {
            id: minimalRailItem
            anchors.centerIn: parent
            width: minimalContentRow.width
            height: 32
            visible: root.islandStyle === "minimal_rail"

            // ═════════════════════════════════════════════════════════════════════
            // ✦ RYOKU MATRIX STREAM BRIDGE (Between Modules)
            // ═════════════════════════════════════════════════════════════════════
            component RyokuStreamBridge: Item {
                id: bridgeItem
                width: 76
                height: 18
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                property bool reverse: false
                property int streamDuration: 1800

                // 1. Single Straight Center Line (Matching Reference Screenshot)
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 1.2
                    color: Theme.alpha(Theme.foreground, 0.22)
                }

                // 2. Static Ambient Constellation Dot Nodes on the Line
                Item {
                    anchors.fill: parent

                    Rectangle {
                        x: Math.round(parent.width * 0.26 - width / 2)
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2.2
                        height: 2.2
                        radius: 1.1
                        color: Theme.alpha(Theme.foreground, 0.35)
                    }

                    Rectangle {
                        x: Math.round(parent.width * 0.74 - width / 2)
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2.2
                        height: 2.2
                        radius: 1.1
                        color: Theme.alpha(Theme.foreground, 0.35)
                    }
                }

                // 3. Static minimal indicator when stream animation is toggled off
                Item {
                    anchors.centerIn: parent
                    width: 10
                    height: 10
                    visible: !root.matrixStreamEnabled
                    opacity: visible ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 180 } }

                    Rectangle {
                        anchors.centerIn: parent
                        width: 8
                        height: 8
                        radius: 4
                        color: Theme.alpha(Theme.accent, 0.25)
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 3.2
                        height: 3.2
                        radius: 1.6
                        color: Theme.accent
                    }
                }

                // 4. Dynamic Animated Glowing Dot/Particle Nodes Traveling on the Straight Line
                Item {
                    id: animStreamContainer
                    anchors.fill: parent
                    visible: root.matrixStreamEnabled
                    opacity: visible ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: 180 } }

                    property real streamPhase: 0.0
                    NumberAnimation on streamPhase {
                        from: 0.0
                        to: 1.0
                        duration: bridgeItem.streamDuration
                        loops: Animation.Infinite
                        running: root.matrixStreamEnabled && minimalRailItem.visible && root.visible
                        easing.type: Easing.Linear
                    }

                    Repeater {
                        model: 3
                        Item {
                            id: particleItem
                            readonly property real offset: index * 0.333
                            readonly property real progress: (animStreamContainer.streamPhase + offset) % 1.0
                            readonly property real nodeSpan: 24

                            // Both bars move towards each other (converging at center clock)
                            x: bridgeItem.reverse ?
                                ((1.0 - progress) * (bridgeItem.width + nodeSpan) - nodeSpan) :
                                (progress * (bridgeItem.width + nodeSpan) - nodeSpan)

                            anchors.verticalCenter: parent.verticalCenter
                            width: nodeSpan
                            height: 16

                            // Smooth fade in as it enters the bridge, fade out as it reaches the capsule
                            opacity: {
                                if (progress < 0.16) return progress / 0.16
                                if (progress > 0.84) return (1.0 - progress) / 0.16
                                return 1.0
                            }

                            // Alternating particle styles: index 0 & 2 are glowing halo nodes, index 1 is satellite dots
                            readonly property bool isHaloNode: (index % 2 === 0)

                            // ── GLOWING HALO PARTICLE ──
                            Item {
                                anchors.centerIn: parent
                                width: 14
                                height: 14
                                visible: particleItem.isHaloNode

                                // Outer diffuse glow halo
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 14
                                    height: 14
                                    radius: 7
                                    color: Theme.alpha(Theme.accent, 0.22)
                                }

                                // Mid radiant corona ring
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: Theme.alpha(Theme.accent, 0.50)
                                }

                                // High-intensity center core dot
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 3.4
                                    height: 3.4
                                    radius: 1.7
                                    color: "#ffffff"
                                }
                            }

                            // ── SATELLITE PARTICLE ──
                            Row {
                                anchors.centerIn: parent
                                spacing: 5
                                visible: !particleItem.isHaloNode

                                Rectangle {
                                    width: 2.2
                                    height: 2.2
                                    radius: 1.1
                                    color: Theme.alpha(Theme.accent, 0.85)
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Item {
                                    width: 8
                                    height: 8
                                    anchors.verticalCenter: parent.verticalCenter

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 8
                                        height: 8
                                        radius: 4
                                        color: Theme.alpha(Theme.accent, 0.35)
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 2.6
                                        height: 2.6
                                        radius: 1.3
                                        color: "#ffffff"
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Row {
                id: minimalContentRow
                anchors.centerIn: parent
                spacing: 0
                z: 10

                // ── Module 1: Celestial Workspace Cluster (Capsule 1) ───────
                Rectangle {
                    id: wsClusterMinimal
                    visible: root.pillWorkspaces
                    width: 136
                    height: 28
                    radius: 14
                    color: Theme.alpha(Theme.background, root.surfaceOpacity)
                    border.color: Theme.alpha(Theme.foreground, 0.16)
                    border.width: 1
                    anchors.verticalCenter: parent.verticalCenter

                    HoverHandler {
                        id: wsMinimalHover
                        onHoveredChanged: root.updateWsHoverState()
                    }

                    WheelHandler {
                        onWheel: function(event) {
                            var delta = (event.angleDelta.y > 0) ? -1 : 1
                            var nextWs = Math.max(1, Math.min(5, root.activeWorkspace + delta))
                            root.switchWorkspace(nextWs)
                        }
                    }

                    Row {
                        spacing: 4
                        height: parent.height
                        anchors.centerIn: parent

                        Repeater {
                            model: 5
                            Item {
                                readonly property int wsId: index + 1
                                readonly property bool isActive: (root.activeWorkspace === wsId)
                                readonly property bool isOccupied: (root.occupiedWorkspaces && root.occupiedWorkspaces.indexOf(wsId) !== -1)
                                readonly property var glyphs: ["✦", "◈", "◆", "❖", "⬡"]
                                readonly property string labelText: (index >= 0 && index < glyphs.length) ? glyphs[index] : wsId.toString()

                                width: 22
                                height: parent.height

                                Text {
                                    anchors.centerIn: parent
                                    text: parent.labelText
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: parent.isOccupied ? Theme.secondary : Theme.foreground
                                    opacity: parent.isActive ? 0.0 : (slotMouseMinimal.containsMouse ? 1.0 : (parent.isOccupied ? 0.95 : 0.40))
                                    scale: slotMouseMinimal.containsMouse ? 1.2 : 1.0
                                    Behavior on opacity { NumberAnimation { duration: 180 } }
                                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                }

                                Rectangle {
                                    readonly property int winCount: (root.wsWindowCounts && root.wsWindowCounts[parent.wsId]) ? root.wsWindowCounts[parent.wsId] : 0
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 2
                                    width: winCount > 1 ? Math.min(10, 2.5 + winCount * 2.2) : 2.5
                                    height: 2.5
                                    radius: 1.25
                                    color: winCount > 1 ? Theme.primary : Theme.secondary
                                    visible: parent.isOccupied && !parent.isActive
                                    opacity: visible ? 1.0 : 0.0
                                    Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                                    Behavior on opacity { NumberAnimation { duration: 180 } }
                                }

                                MouseArea {
                                    id: slotMouseMinimal
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: function(mouse) {
                                        mouse.accepted = true
                                        root.switchWorkspace(parent.wsId)
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: minimalMedallion
                        readonly property int targetIndex: Math.max(0, Math.min(4, root.activeWorkspace - 1))
                        width: 26
                        height: 20
                        radius: 10
                        color: Theme.accent
                        z: 20
                        y: (parent.height - height) / 2
                        x: {
                            var sw = 22
                            var sp = 4
                            var totalW = 5 * sw + 4 * sp
                            var rowStart = (parent.width - totalW) / 2
                            var centerX = rowStart + targetIndex * (sw + sp) + sw / 2
                            return Math.round(centerX - width / 2)
                        }

                        Behavior on x {
                            NumberAnimation {
                                duration: 280
                                easing.type: Easing.OutBack
                                easing.overshoot: 1.15
                            }
                        }

                        Text {
                            readonly property var glyphs: ["✦", "◈", "◆", "❖", "⬡"]
                            anchors.centerIn: parent
                            text: (minimalMedallion.targetIndex >= 0 && minimalMedallion.targetIndex < glyphs.length) ? glyphs[minimalMedallion.targetIndex] : root.activeWorkspace.toString()
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.background
                        }
                    }
                }

                // ── Conduit 1: Forward Ryoku Stream (Workspaces -> Clock) ──
                RyokuStreamBridge {
                    id: bridgeWsToClock
                    reverse: false
                }

                // ── Module 2: Swiss Minimal Clock & Day (Capsule 2) ────────
                Rectangle {
                    id: minimalClockModule
                    width: minimalClockRow.implicitWidth + 24
                    height: 28
                    radius: 14
                    color: clockHover.hovered ? Theme.alpha(Theme.background, Math.min(1.0, root.surfaceOpacity + 0.06)) : Theme.alpha(Theme.background, root.surfaceOpacity)
                    border.color: clockHover.hovered ? Theme.alpha(Theme.accent, 0.60) : Theme.alpha(Theme.foreground, 0.16)
                    border.width: 1
                    anchors.verticalCenter: parent.verticalCenter

                    Behavior on border.color { ColorAnimation { duration: 150 } }
                    Behavior on color { ColorAnimation { duration: 150 } }

                    HoverHandler {
                        id: clockHover
                        onHoveredChanged: {
                            root.minimalClockHovered(hovered)
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        z: 0
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.clockClicked()
                    }

                    Row {
                        id: minimalClockRow
                        anchors.centerIn: parent
                        z: 5
                        spacing: 7

                        Text {
                            id: minimalClockText
                            visible: root.pillClock
                            text: root.timeString + " • " + root.dayOfWeek
                            color: Theme.accent
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        // Live Screen Recording & Microphone Indicators beside the clock
                        IslandMediaIndicators {
                            isScreenRecording: root.isScreenRecording
                            isMicActive: root.isMicActive
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        // Laptop Battery Indicator beside the clock
                        IslandBatteryIndicator {
                            hasBattery: root.hasBattery && root.pillBattery
                            batteryPct: root.batteryPct
                            batteryStatus: root.batteryStatus
                            isCharging: root.isCharging
                            anchors.verticalCenter: parent.verticalCenter
                            onClicked: root.clockClicked()
                        }

                        // Active System Mode Indicator (Normal / Game / Class)
                        IslandModeIndicator {
                            iconSize: 12
                        }

                        // Notification Bell with Unread Badge
                        IslandNotifBell {
                            visible: root.pillNotifications
                            iconSize: 13
                            badgeHeight: 12
                            badgeFontSize: 8
                        }
                    }
                }

                // ── Conduit 2: Inward Ryoku Stream (Net Speed -> Clock) ────
                RyokuStreamBridge {
                    id: bridgeClockToNet
                    reverse: true
                }

                // ── Module 3: Internet Bandwidth Badge (Capsule 3) ─────────
                Rectangle {
                    id: minimalNetBadge
                    width: Math.max(120, netContentRow.implicitWidth + 20)
                    height: 28
                    radius: 14
                    color: Theme.alpha(Theme.background, root.surfaceOpacity)
                    border.color: Theme.alpha(Theme.foreground, 0.16)
                    border.width: 1
                    anchors.verticalCenter: parent.verticalCenter

                    Row {
                        id: netContentRow
                        anchors.centerIn: parent
                        spacing: 8

                        // Download Speed (Matching Clock Font Size 12 & Color Theme.accent)
                        Row {
                            spacing: 3
                            anchors.verticalCenter: parent.verticalCenter
                            Text {
                                text: "↓"
                                font.family: "Outfit"
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: Theme.accent
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: root.netDownString
                                font.family: "Outfit"
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: Theme.accent
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        // Subtle Divider Bar
                        Rectangle {
                            width: 1
                            height: 10
                            radius: 0.5
                            color: Theme.alpha(Theme.accent, 0.22)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        // Upload Speed (Matching Clock Font Size 12, Slightly Muter Accent Color)
                        Row {
                            spacing: 3
                            anchors.verticalCenter: parent.verticalCenter
                            Text {
                                text: "↑"
                                font.family: "Outfit"
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: Theme.alpha(Theme.accent, 0.60)
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: root.netUpString
                                font.family: "Outfit"
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: Theme.alpha(Theme.accent, 0.60)
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }
                }
            }
        }
    }

    // ── 2. DYNAMIC ISLAND EXPANDED NOTIFICATION POPUP VIEW ────────────────────
    Item {
        id: notificationRow
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 14
        anchors.topMargin: 10
        anchors.bottomMargin: 10
        opacity: (!root.isTimerActive && !root.hasOsd && root.hasNotification) ? 1.0 : 0.0
        scale: (!root.isTimerActive && !root.hasOsd && root.hasNotification) ? 1.0 : 0.94
        visible: opacity > 0.001

        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        Row {
            id: notifInnerRow
            anchors.fill: parent
            spacing: 12

            // Left: Large Squircle Notification / App Icon Badge
            Rectangle {
                id: notifIconBadge
                width: 38
                height: 38
                radius: 12
                color: Theme.alpha(Theme.accent, 0.16)
                border.color: Theme.alpha(Theme.accent, 0.38)
                border.width: 1
                anchors.top: (notifBodyText && notifBodyText.isMonoBox) ? parent.top : undefined
                anchors.topMargin: (notifBodyText && notifBodyText.isMonoBox) ? 2 : 0
                anchors.verticalCenter: (notifBodyText && notifBodyText.isMonoBox) ? undefined : parent.verticalCenter
                clip: true

                Image {
                    id: notifImg
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    fillMode: Image.PreserveAspectFit
                    source: (root.currentNotification && root.currentNotification.icon) ? root.currentNotification.icon : ""
                    visible: status === Image.Ready && source != ""
                }

                Image {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    source: root.bellSvg
                    visible: !notifImg.visible
                }
            }

            // Middle: Detailed Notification Column
            Column {
                id: notifContentCol
                width: parent.width - notifIconBadge.width - notifDismissBtn.width - 24
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                // Header Row: App Name + Bullet + Timestamp
                Row {
                    spacing: 6
                    width: parent.width

                    Text {
                        text: {
                            if (!root.currentNotification) return "NOTIFICATION"
                            var a = root.currentNotification.app || "NOTIFICATION"
                            return a.toUpperCase()
                        }
                        font.family: "Outfit"
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.6
                        color: Theme.alpha(Theme.foreground, 0.55)
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                    }

                    Text {
                        text: "•"
                        font.pixelSize: 8
                        color: Theme.alpha(Theme.foreground, 0.30)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "Now"
                        font.family: "Outfit"
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                // Summary / Title
                Text {
                    text: (root.currentNotification && root.currentNotification.summary) ? root.currentNotification.summary : "Notification"
                    font.family: "Outfit"
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: Theme.foreground
                    elide: Text.ElideRight
                    width: parent.width
                    maximumLineCount: 1
                }

                // Detailed Message Body (Wrapped for full viewing)
                Text {
                    id: notifBodyText
                    readonly property bool isMonoBox: text.indexOf("╭") >= 0 || text.indexOf("┌") >= 0 || text.indexOf("│") >= 0
                    text: {
                        if (!root.currentNotification) return ""
                        return root.currentNotification.body || ""
                    }
                    font.family: isMonoBox ? "JetBrainsMono Nerd Font, monospace" : "Outfit"
                    font.pixelSize: isMonoBox ? 10 : 11
                    font.weight: Font.Normal
                    lineHeight: isMonoBox ? 1.05 : 1.15
                    color: Theme.alpha(Theme.foreground, 0.85)
                    wrapMode: isMonoBox ? Text.NoWrap : Text.Wrap
                    maximumLineCount: isMonoBox ? 16 : 3
                    elide: Text.ElideRight
                    width: parent.width
                    visible: text.length > 0
                }

                // Action Buttons Row (only shown when notification has actions)
                Row {
                    id: notifActionsRow
                    spacing: 6
                    width: parent.width
                    visible: root.currentNotification &&
                             root.currentNotification.actions &&
                             root.currentNotification.actions.length > 0

                    Repeater {
                        model: (root.currentNotification && root.currentNotification.actions)
                               ? root.currentNotification.actions
                               : []

                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool isPrimary: index === 0
                            height: 20
                            width: Math.min(actionLabel.implicitWidth + 14, 120)
                            radius: 10
                            color: isPrimary
                                   ? (actionBtnMouse.containsMouse ? Theme.accent : Theme.primary)
                                   : (actionBtnMouse.containsMouse ? Theme.alpha(Theme.primary, 0.25) : Theme.alpha(Theme.surface, 0.78))
                            border.color: isPrimary
                                          ? "transparent"
                                          : Theme.alpha(Theme.primary, actionBtnMouse.containsMouse ? 0.65 : 0.32)
                            border.width: isPrimary ? 0 : 1

                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: actionLabel
                                anchors.centerIn: parent
                                text: modelData.text || ""
                                font.family: "Outfit"
                                font.pixelSize: 9
                                font.weight: Font.DemiBold
                                color: parent.isPrimary ? Theme.on_primary : Theme.foreground
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            MouseArea {
                                id: actionBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                preventStealing: true
                                onClicked: function(mouse) {
                                    mouse.accepted = true
                                    // Invoke the Quickshell NotificationAction
                                    try { modelData.action.invoke() } catch(e) {}
                                    // Dismiss popup after invoking
                                    root.dismissNotificationClicked()
                                }
                            }
                        }
                    }
                }
            }

            // Right: Quick Dismiss Button (✕)
            Rectangle {
                id: notifDismissBtn
                z: 100
                width: 24
                height: 24
                radius: 12
                color: dismissMouse.containsMouse ? Theme.alpha("#ef4444", 0.20) : Theme.alpha(Theme.foreground, 0.08)
                border.width: 1
                border.color: dismissMouse.containsMouse ? Theme.alpha("#ef4444", 0.40) : "transparent"
                anchors.top: (notifBodyText && notifBodyText.isMonoBox) ? parent.top : undefined
                anchors.topMargin: (notifBodyText && notifBodyText.isMonoBox) ? 2 : 0
                anchors.verticalCenter: (notifBodyText && notifBodyText.isMonoBox) ? undefined : parent.verticalCenter

                Image {
                    anchors.centerIn: parent
                    width: 10
                    height: 10
                    source: root.closeSvg
                    sourceSize: Qt.size(20, 20)
                }

                MouseArea {
                    id: dismissMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    preventStealing: true
                    onClicked: function(mouse) {
                        mouse.accepted = true
                        root.dismissNotificationClicked()
                    }
                }
            }
        }

        // Full toast mouse area: clicking body dismisses the notification
        // (does NOT expand the island — use the ✕ button or action buttons instead)
        MouseArea {
            id: notifPillMouse
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true
            z: -1
            onEntered: root.notificationHovered(true)
            onExited: root.notificationHovered(false)
            onClicked: root.dismissNotificationClicked()
        }
    }

    // ── 3. SCREENSHOT COUNTDOWN TIMER VIEW ───────────────────────────────────
    Item {
        id: timerRow
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        opacity: root.isTimerActive ? 1.0 : 0.0
        scale: root.isTimerActive ? 1.0 : 0.94
        visible: opacity > 0.001

        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        Row {
            anchors.fill: parent
            spacing: 8

            // Left: Glowing Camera badge with breathing pulse ring
            Rectangle {
                id: timerCameraBadge
                width: 24
                height: 24
                radius: 12
                color: Theme.alpha(Theme.accent, 0.20)
                border.color: Theme.alpha(Theme.accent, 0.50)
                border.width: 1
                anchors.verticalCenter: parent.verticalCenter

                Image {
                    anchors.centerIn: parent
                    width: 13
                    height: 13
                    source: root.cameraSvg
                }

                // Ambient pulse ring
                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    radius: 14
                    color: "transparent"
                    border.color: Theme.alpha(Theme.accent, 0.40)
                    border.width: 1

                    SequentialAnimation on scale {
                        loops: Animation.Infinite
                        running: root.isTimerActive
                        NumberAnimation { from: 1.0; to: 1.25; duration: 750; easing.type: Easing.InOutQuad }
                        NumberAnimation { from: 1.25; to: 1.0; duration: 750; easing.type: Easing.InOutQuad }
                    }
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: root.isTimerActive
                        NumberAnimation { from: 0.6; to: 0.0; duration: 750; easing.type: Easing.InOutQuad }
                        NumberAnimation { from: 0.0; to: 0.6; duration: 750; easing.type: Easing.InOutQuad }
                    }
                }
            }

            // Middle: Label, Countdown Pill & Progress Track
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                width: parent.width - timerCameraBadge.width - cancelBtn.width - 16

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Capturing in"
                    font.family: "Outfit"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Theme.alpha(Theme.foreground, 0.85)
                }

                // Number badge with pop animation on tick
                Rectangle {
                    id: timerNumPill
                    anchors.verticalCenter: parent.verticalCenter
                    height: 20
                    width: timerNumText.width + 12
                    radius: 10
                    color: Theme.alpha(Theme.accent, 0.22)
                    border.color: Theme.accent
                    border.width: 1

                    Text {
                        id: timerNumText
                        anchors.centerIn: parent
                        text: root.timerRemaining + "s"
                        font.family: "Outfit"
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: Theme.accent

                        transformOrigin: Item.Center
                    }

                    SequentialAnimation {
                        id: numPopAnim
                        NumberAnimation { target: timerNumText; property: "scale"; from: 1.4; to: 1.0; duration: 220; easing.type: Easing.OutBack }
                    }
                }

                // Mini horizontal progress line
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    height: 3
                    width: 44
                    radius: 1.5
                    color: Theme.alpha(Theme.foreground, 0.15)
                    clip: true

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        radius: 1.5
                        color: Theme.accent
                        width: parent.width * Math.max(0.0, Math.min(1.0, root.timerRemaining / Math.max(1, root.timerTotal)))

                        Behavior on width {
                            NumberAnimation { duration: 900; easing.type: Easing.Linear }
                        }
                    }
                }
            }

            // Right: Abort / Cancel Button (✕)
            Rectangle {
                id: cancelBtn
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                height: 22
                radius: 11
                color: cancelMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.16) : Theme.alpha(Theme.surface, 0.6)
                border.color: cancelMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.35) : Theme.alpha(Theme.foreground, 0.12)
                border.width: 1

                Image {
                    anchors.centerIn: parent
                    width: 10
                    height: 10
                    source: root.closeSvg
                }

                MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cancelTimerClicked()
                }
            }
        }
    }

    onTimerRemainingChanged: {
        if (root.isTimerActive) {
            numPopAnim.restart()
        }
    }

    // ── 4. DYNAMIC ISLAND EXPANDED OSD VIEW (VOLUME, BRIGHTNESS, MIC, INPUT) ──
    Item {
        id: osdRow
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        opacity: (!root.isTimerActive && root.hasOsd) ? 1.0 : 0.0
        scale: (!root.isTimerActive && root.hasOsd) ? 1.0 : 0.94
        visible: opacity > 0.001

        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        readonly property bool isMuted: {
            if (root.osdType === "volume") return (root.osdIcon.indexOf("mute") !== -1 || root.osdLabel === "Muted")
            if (root.osdType === "mic") return (root.osdIcon.indexOf("mute") !== -1 || root.osdLabel === "Muted")
            return false
        }

        readonly property string displayTitle: {
            if (root.osdType === "volume") return "Volume"
            if (root.osdType === "mic") return "Microphone"
            if (root.osdType === "brightness") return "Brightness"
            if (root.osdType === "input") return "Input Method"
            if (root.osdType === "power" || root.osdType === "power_profile") return "Power Profile"
            if (root.osdType === "system_mode" || root.osdType === "mode") return "System Mode"
            if (root.osdType === "caffeine") return "Caffeine Mode"
            if (root.osdType === "nightlight" || root.osdType === "sunset") return "Night Light"
            if (root.osdType === "capslock") return "Caps Lock"
            if (root.osdType === "screenshot" || root.osdType === "timer") return "Screenshot Timer"
            return "Setting"
        }

        readonly property string iconSvg: {
            var v = root.osdValue   // 0.0 – 1.0
            var c = Theme.accent
            var m = Theme.muted
            var e = Theme.error

            if (root.osdType === "screenshot" || root.osdType === "timer") {
                return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M23 19a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h4l2-3h6l2 3h4a2 2 0 0 1 2 2z"/><circle cx="12" cy="13" r="4"/></svg>')
            }
            if (root.osdType === "volume") {
                if (isMuted) return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + e + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line x1="23" y1="9" x2="17" y2="15"/><line x1="17" y1="9" x2="23" y2="15"/></svg>')
                if (v <= 0.33)
                    // Low volume: speaker cone only
                    return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M15.54 8.46a5 5 0 0 1 0 7.07"/></svg>')
                // High volume: speaker cone + 2 arcs
                return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M15.54 8.46a5 5 0 0 1 0 7.07"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14"/></svg>')
            }
            if (root.osdType === "mic") {
                return isMuted ? root.micMuteSvg : root.micSvg
            }
            if (root.osdType === "brightness") {
                // Sun with rays that grow with brightness:
                var r = (v <= 0.33) ? 3.5 : (v <= 0.66) ? 4.5 : 5.5
                var rayLen = (v <= 0.33) ? 1.0 : (v <= 0.66) ? 1.8 : 2.8
                var numRays = (v <= 0.33) ? 4 : (v <= 0.66) ? 6 : 8
                var cx = 12, cy = 12
                var innerR = r + 1.8
                var outerR = innerR + rayLen
                var paths = ''
                for (var i = 0; i < numRays; i++) {
                    var angle = (i / numRays) * 2 * Math.PI - Math.PI / 2
                    var x1 = (cx + innerR * Math.cos(angle)).toFixed(2)
                    var y1 = (cy + innerR * Math.sin(angle)).toFixed(2)
                    var x2 = (cx + outerR * Math.cos(angle)).toFixed(2)
                    var y2 = (cy + outerR * Math.sin(angle)).toFixed(2)
                    paths += '<line x1="' + x1 + '" y1="' + y1 + '" x2="' + x2 + '" y2="' + y2 + '"/>'
                }
                return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="' + cx + '" cy="' + cy + '" r="' + r + '"/>' + paths + '</svg>')
            }
            if (root.osdType === "power" || root.osdType === "power_profile") {
                return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/></svg>')
            }
            if (root.osdType === "caffeine") {
                return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8h1a4 4 0 0 1 0 8h-1"/><path d="M2 8h16v9a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4V8z"/><line x1="6" y1="1" x2="6" y2="4"/><line x1="10" y1="1" x2="10" y2="4"/><line x1="14" y1="1" x2="14" y2="4"/></svg>')
            }
            if (root.osdType === "system_mode" || root.osdType === "mode") {
                if (root.osdIcon === "gamepad" || root.osdValue === 1.0) {
                    return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="6" x2="10" y1="12" y2="12"/><line x1="8" x2="8" y1="10" y2="14"/><line x1="15" x2="15.01" y1="13" y2="13"/><line x1="18" x2="18.01" y1="11" y2="11"/><path d="M17.32 5H6.68a4 4 0 0 0-3.98 3.59C2.6 9.42 2 14.46 2 16a3 3 0 0 0 3 3c1 0 1.5-.5 2-1l1.41-1.41A2 2 0 0 1 9.83 16h4.34a2 2 0 0 1 1.41.59L17 18c.5.5 1 1 2 1a3 3 0 0 0 3-3c0-1.55-.6-6.58-.69-7.26A4 4 0 0 0 17.32 5z"/></svg>')
                }
                if (root.osdIcon === "presentation" || root.osdValue === 2.0) {
                    return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M2 3h20"/><path d="M21 3v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V3"/><path d="m7 21 5-5 5 5"/></svg>')
                }
                return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="3" width="20" height="14" rx="2"/><line x1="8" y1="21" x2="16" y2="21"/><line x1="12" y1="17" x2="12" y2="21"/></svg>')
            }
            if (root.osdType === "nightlight" || root.osdType === "sunset") {
                return root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>')
            }
            if (root.osdType === "input") {
                return root.keyboardSvg
            }
            return root.speakerSvg
        }

        Row {
            anchors.fill: parent
            spacing: 12

            // Left: Icon Badge with soft glow
            Rectangle {
                id: osdIconBadge
                width: 28
                height: 28
                radius: 10
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.alpha(osdRow.isMuted ? Theme.error : Theme.accent, 0.16)
                border.width: 1
                border.color: Theme.alpha(osdRow.isMuted ? Theme.error : Theme.accent, 0.35)

                Image {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: osdRow.iconSvg
                    sourceSize: Qt.size(32, 32)
                }
            }

            // Right: Text info and progress bar track
            Column {
                width: parent.width - osdIconBadge.width - 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                // Top line: Label + Value Badge
                Item {
                    width: parent.width
                    height: 16

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: osdRow.displayTitle
                        font.family: "Outfit"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: Theme.foreground
                        elide: Text.ElideRight
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            if (root.osdType === "volume") {
                                return osdRow.isMuted ? "Muted" : Math.round(root.osdValue * 100) + "%"
                            }
                            if (root.osdType === "brightness") {
                                return Math.round(root.osdValue * 100) + "%"
                            }
                            return root.osdLabel
                        }
                        font.family: "Outfit"
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: osdRow.isMuted ? Theme.error : Theme.accent
                    }
                }

                // Bottom line: Level bar or sub-tag
                Item {
                    width: parent.width
                    height: 6

                    readonly property bool isContinuous: root.osdType === "volume" || root.osdType === "mic" || root.osdType === "brightness" || root.osdType === "power" || root.osdType === "power_profile" || root.osdType === "screenshot" || root.osdType === "timer"

                    // Track
                    Rectangle {
                        anchors.fill: parent
                        radius: 3
                        color: Theme.alpha(Theme.foreground, 0.12)
                        visible: parent.isContinuous
                    }

                    // Fill bar
                    Rectangle {
                        height: parent.height
                        width: Math.max(0, Math.min(parent.width, parent.width * root.osdValue))
                        radius: 3
                        color: osdRow.isMuted ? Theme.error : Theme.accent
                        visible: parent.isContinuous

                        Behavior on width {
                            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                        }
                    }

                    // Subtitle for non-continuous states
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.osdSubLabel.length > 0 ? root.osdSubLabel : root.osdLabel
                        font.family: "Outfit"
                        font.pixelSize: 9
                        color: Theme.alpha(Theme.foreground, 0.50)
                        visible: !parent.isContinuous
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}

