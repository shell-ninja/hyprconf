import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "."

Item {
    id: root

    anchors.fill: parent
    z: 100
    visible: opacity > 0.001
    opacity: isOpen ? 1.0 : 0.0
    enabled: isOpen

    property bool isOpen: false
    property bool nightLightEnabled: false
    property string scheduleType: "auto" // "auto" | "manual" | "on"
    property string manualStart: "21:00"
    property string manualEnd: "06:30"
    property int temperature: 4500
    property var solarInfo: null
    property bool isBusy: false

    signal closed()
    signal statusUpdated()

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string arrowLeftSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="19" y1="12" x2="5" y2="12"/><polyline points="12 19 5 12 12 5"/></svg>')
    readonly property string moonSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>')
    readonly property string sunWarmSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#f59e0b" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="M20 12h2"/><path d="m19.07 4.93-1.41 1.41"/><path d="M2 12h2"/><circle cx="12" cy="14" r="4"/><line x1="3" y1="20" x2="21" y2="20"/></svg>')

    function applyStatusJson(raw) {
        if (!raw || !raw.trim()) return
        try {
            var d = JSON.parse(raw.trim())
            if (d.enabled !== undefined) root.nightLightEnabled = Boolean(d.enabled)
            if (d.schedule_type) root.scheduleType = String(d.schedule_type)
            if (d.manual_start) root.manualStart = String(d.manual_start)
            if (d.manual_end) root.manualEnd = String(d.manual_end)
            if (d.temperature !== undefined) root.temperature = Number(d.temperature)
            if (d.solar) root.solarInfo = d.solar
            root.statusUpdated()
        } catch(e) {}
    }

    Process {
        id: statusProc
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/nightlight-manager.py", "status"]
        stdout: StdioCollector {
            onTextChanged: root.applyStatusJson(text)
        }
    }

    Process {
        id: saveProc
        stdout: StdioCollector {
            onTextChanged: root.applyStatusJson(text)
        }
        onExited: root.isBusy = false
    }

    Timer {
        id: debouncedSave
        interval: 80
        repeat: false
        onTriggered: root.commitConfig()
    }

    function refreshStatus() {
        if (!statusProc.running) statusProc.running = true
    }

    function commitConfig() {
        saveProc.running = false
        root.isBusy = true
        saveProc.command = [
            "python3", root.homeDir + "/.hyprconf/hypr/scripts/py/nightlight-manager.py",
            "config",
            "--enabled", root.nightLightEnabled ? "true" : "false",
            "--schedule-type", root.scheduleType,
            "--start", root.manualStart,
            "--end", root.manualEnd,
            "--temp", String(Math.round(root.temperature))
        ]
        saveProc.running = true
        root.statusUpdated()
    }

    function stepTimeStr(hhmm, deltaMins) {
        var parts = (hhmm || "20:00").split(":")
        var h = parseInt(parts[0], 10) || 0
        var m = parseInt(parts[1], 10) || 0
        var total = (h * 60 + m + deltaMins + 1440) % 1440
        var nh = Math.floor(total / 60)
        var nm = total % 60
        return (nh < 10 ? "0" : "") + nh + ":" + (nm < 10 ? "0" : "") + nm
    }

    function open() {
        isOpen = true
        refreshStatus()
    }

    function close() {
        isOpen = false
        closed()
    }

    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Theme.background
        border.color: Theme.alpha(Theme.foreground, 0.12)
        border.width: 1
        clip: true

        GlassRim { horizontalInset: 18; peakOpacity: 0.90 }

        Column {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            // 1. HEADER ROW
            RowLayout {
                width: parent.width
                height: 38
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    radius: 17
                    color: backMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : Theme.alpha(Theme.surface, 0.6)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Image { anchors.centerIn: parent; width: 16; height: 16; sourceSize: Qt.size(32, 32); source: root.arrowLeftSvg }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: "Night Light"
                        font.family: "Outfit"
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    Text {
                        text: !root.nightLightEnabled
                            ? "Blue light filter is off"
                            : (root.scheduleType === "on"
                                ? ("Always On · " + root.temperature + "K")
                                : (root.scheduleType === "manual"
                                    ? ("Manual (" + root.manualStart + " – " + root.manualEnd + ") · " + root.temperature + "K")
                                    : ("Auto Solar · " + root.temperature + "K")))
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: Theme.muted
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                // Master Power Switch
                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 24
                    radius: 12
                    color: root.nightLightEnabled ? Theme.accent : Theme.alpha(Theme.muted, 0.35)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.15)
                    Behavior on color { ColorAnimation { duration: 180 } }

                    Rectangle {
                        width: 18; height: 18; radius: 9
                        color: Theme.foreground
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.nightLightEnabled ? (parent.width - width - 3) : 3
                        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.nightLightEnabled = !root.nightLightEnabled
                            root.commitConfig()
                        }
                    }
                }
            }

            // Divider
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.alpha(Theme.foreground, 0.06)
            }

            // 2. BODY CONTENT
            Item {
                width: parent.width
                height: parent.height - 62

                // Disabled Empty State
                Column {
                    anchors.centerIn: parent
                    spacing: 12
                    visible: !root.nightLightEnabled

                    Rectangle {
                        width: 60; height: 60; radius: 30
                        color: Theme.alpha(Theme.surface, 0.6)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)
                        anchors.horizontalCenter: parent.horizontalCenter
                        Image { anchors.centerIn: parent; width: 26; height: 26; sourceSize: Qt.size(52, 52); source: root.moonSvg; opacity: 0.65 }
                    }

                    Text {
                        text: "Night Light is Turned Off"
                        font.family: "Outfit"
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: Theme.foreground
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    Text {
                        text: "Reduce blue light strain using solar cycles or custom hours"
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: Theme.muted
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    Rectangle {
                        width: 156; height: 36; radius: 10
                        color: enableMouse.containsMouse ? Theme.alpha(Theme.accent, 0.28) : Theme.alpha(Theme.accent, 0.18)
                        border.width: 1
                        border.color: Theme.accent
                        anchors.horizontalCenter: parent.horizontalCenter

                        Text {
                            anchors.centerIn: parent
                            text: "Enable Night Light"
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.accent
                        }

                        MouseArea {
                            id: enableMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.nightLightEnabled = true
                                root.commitConfig()
                            }
                        }
                    }
                }

                // Active Controls
                Column {
                    anchors.fill: parent
                    spacing: 12
                    visible: root.nightLightEnabled

                    // Mode Selector Card (Auto Solar / Manual / Always On)
                    Rectangle {
                        width: parent.width
                        height: 82
                        radius: 13
                        color: Theme.alpha(Theme.surface, 0.55)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)

                        Column {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            Text {
                                text: "SCHEDULE MODE"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                font.letterSpacing: 0.8
                                color: Theme.muted
                            }

                            Row {
                                width: parent.width
                                spacing: 6

                                Repeater {
                                    model: [
                                        { id: "auto", label: "Auto Solar" },
                                        { id: "manual", label: "Manual" },
                                        { id: "on", label: "Always On" }
                                    ]
                                    delegate: Rectangle {
                                        readonly property bool isSel: root.scheduleType === modelData.id
                                        width: (parent.width - 12) / 3
                                        height: 34
                                        radius: 9
                                        color: isSel ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                                        border.width: 1
                                        border.color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                        Behavior on color { ColorAnimation { duration: 120 } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: isSel ? Font.DemiBold : Font.Medium
                                            color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.78)
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.scheduleType = modelData.id
                                                root.commitConfig()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Auto Solar Horizon Telemetry Card
                    Rectangle {
                        visible: root.scheduleType === "auto"
                        width: parent.width
                        height: 70
                        radius: 13
                        color: Theme.alpha(Theme.surface, 0.55)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Image {
                                Layout.preferredWidth: 22
                                Layout.preferredHeight: 22
                                sourceSize: Qt.size(44, 44)
                                source: root.sunWarmSvg
                            }

                            Column {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: "Solar Window (" + (root.solarInfo && root.solarInfo.tz_name ? root.solarInfo.tz_name : "Local") + ")"
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: Theme.foreground
                                }

                                Text {
                                    text: "Sunset " + (root.solarInfo && root.solarInfo.sunset ? root.solarInfo.sunset : "--") + "  ·  Sunrise " + (root.solarInfo && root.solarInfo.sunrise ? root.solarInfo.sunrise : "--")
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 10
                                    color: Theme.muted
                                }
                            }

                            Rectangle {
                                readonly property bool nightNow: Boolean(root.solarInfo && root.solarInfo.is_night)
                                Layout.preferredHeight: 24
                                Layout.preferredWidth: nightBadgeTxt.implicitWidth + 14
                                radius: 12
                                color: nightNow ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.foreground, 0.08)
                                border.width: 1
                                border.color: nightNow ? Theme.accent : Theme.alpha(Theme.foreground, 0.14)

                                Text {
                                    id: nightBadgeTxt
                                    anchors.centerIn: parent
                                    text: parent.nightNow ? "Night Active" : "Daytime"
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    color: parent.nightNow ? Theme.accent : Theme.muted
                                }
                            }
                        }
                    }

                    // Manual Schedule Start / End Stepper Card
                    Rectangle {
                        visible: root.scheduleType === "manual"
                        width: parent.width
                        height: 76
                        radius: 13
                        color: Theme.alpha(Theme.surface, 0.55)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 12

                            // Start time stepper
                            Column {
                                Layout.fillWidth: true
                                spacing: 4
                                Text { text: "Start Time"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.muted }
                                RowLayout {
                                    width: parent.width
                                    spacing: 4
                                    Rectangle {
                                        Layout.preferredWidth: 28; Layout.preferredHeight: 28; radius: 7
                                        color: Theme.alpha(Theme.background, 0.55); border.width: 1; border.color: Theme.alpha(Theme.foreground, 0.10)
                                        Text { anchors.centerIn: parent; text: "−"; color: Theme.foreground; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.manualStart = root.stepTimeStr(root.manualStart, -30); debouncedSave.restart() } }
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true; Layout.preferredHeight: 28; radius: 7
                                        color: Theme.alpha(Theme.background, 0.45); border.width: 1; border.color: Theme.alpha(Theme.accent, 0.25)
                                        Text { anchors.centerIn: parent; text: root.manualStart; color: Theme.foreground; font.family: "JetBrains Mono"; font.pixelSize: 12; font.weight: Font.Bold }
                                    }
                                    Rectangle {
                                        Layout.preferredWidth: 28; Layout.preferredHeight: 28; radius: 7
                                        color: Theme.alpha(Theme.background, 0.55); border.width: 1; border.color: Theme.alpha(Theme.foreground, 0.10)
                                        Text { anchors.centerIn: parent; text: "+"; color: Theme.foreground; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.manualStart = root.stepTimeStr(root.manualStart, 30); debouncedSave.restart() } }
                                    }
                                }
                            }

                            // End time stepper
                            Column {
                                Layout.fillWidth: true
                                spacing: 4
                                Text { text: "End Time"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.muted }
                                RowLayout {
                                    width: parent.width
                                    spacing: 4
                                    Rectangle {
                                        Layout.preferredWidth: 28; Layout.preferredHeight: 28; radius: 7
                                        color: Theme.alpha(Theme.background, 0.55); border.width: 1; border.color: Theme.alpha(Theme.foreground, 0.10)
                                        Text { anchors.centerIn: parent; text: "−"; color: Theme.foreground; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.manualEnd = root.stepTimeStr(root.manualEnd, -30); debouncedSave.restart() } }
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true; Layout.preferredHeight: 28; radius: 7
                                        color: Theme.alpha(Theme.background, 0.45); border.width: 1; border.color: Theme.alpha(Theme.accent, 0.25)
                                        Text { anchors.centerIn: parent; text: root.manualEnd; color: Theme.foreground; font.family: "JetBrains Mono"; font.pixelSize: 12; font.weight: Font.Bold }
                                    }
                                    Rectangle {
                                        Layout.preferredWidth: 28; Layout.preferredHeight: 28; radius: 7
                                        color: Theme.alpha(Theme.background, 0.55); border.width: 1; border.color: Theme.alpha(Theme.foreground, 0.10)
                                        Text { anchors.centerIn: parent; text: "+"; color: Theme.foreground; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.manualEnd = root.stepTimeStr(root.manualEnd, 30); debouncedSave.restart() } }
                                    }
                                }
                            }
                        }
                    }

                    // Color Temperature Card
                    Rectangle {
                        width: parent.width
                        height: 124
                        radius: 13
                        color: Theme.alpha(Theme.surface, 0.55)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)

                        Column {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            RowLayout {
                                width: parent.width
                                Text {
                                    text: "COLOR TEMPERATURE"
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    font.letterSpacing: 0.8
                                    color: Theme.muted
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: root.temperature + "K · " + (root.temperature <= 3200 ? "Deep Amber" : (root.temperature <= 4400 ? "Warm" : "Neutral Mild"))
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    color: "#f59e0b"
                                }
                            }

                            // Kelvin Warmth Bar (2500K - 6000K)
                            Rectangle {
                                width: parent.width
                                height: 14
                                radius: 7
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: "#f97316" }
                                    GradientStop { position: 0.55; color: "#fbbf24" }
                                    GradientStop { position: 1.0; color: "#e0f2fe" }
                                }
                                border.width: 1
                                border.color: Theme.alpha(Theme.foreground, 0.18)

                                readonly property real normPos: Math.max(0.0, Math.min(1.0, (root.temperature - 2500) / 3500.0))

                                Rectangle {
                                    width: 18; height: 18; radius: 9
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(parent.width - width, parent.width * parent.normPos - width / 2))
                                    color: Theme.foreground
                                    border.width: 2
                                    border.color: Theme.background
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    function updateTemp(mx) {
                                        var norm = Math.max(0.0, Math.min(1.0, mx / width))
                                        root.temperature = Math.round((2500 + norm * 3500) / 100) * 100
                                        debouncedSave.restart()
                                    }
                                    onPressed: function(m) { updateTemp(m.x) }
                                    onPositionChanged: function(m) { if (pressed) updateTemp(m.x) }
                                }
                            }

                            // Quick Kelvin Presets
                            Row {
                                width: parent.width
                                spacing: 6
                                Repeater {
                                    model: [
                                        { k: 2700, label: "2700K" },
                                        { k: 3500, label: "3500K" },
                                        { k: 4500, label: "4500K" },
                                        { k: 5500, label: "5500K" }
                                    ]
                                    delegate: Rectangle {
                                        readonly property bool isSel: Math.abs(root.temperature - modelData.k) < 100
                                        width: (parent.width - 18) / 4
                                        height: 28
                                        radius: 8
                                        color: isSel ? Theme.alpha("#f59e0b", 0.20) : Theme.alpha(Theme.background, 0.50)
                                        border.width: 1
                                        border.color: isSel ? "#f59e0b" : Theme.alpha(Theme.foreground, 0.10)

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: 10
                                            font.weight: isSel ? Font.Bold : Font.Medium
                                            color: isSel ? "#f59e0b" : Theme.alpha(Theme.foreground, 0.78)
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.temperature = modelData.k
                                                root.commitConfig()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
