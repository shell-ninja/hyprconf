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
    property bool caffeineActive: false
    property int timerDuration: 30
    property int remainingSeconds: 0
    property int screenOffTimeout: 300
    property int suspendTimeout: 1800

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
    readonly property string coffeeActiveSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8h1a4 4 0 0 1 0 8h-1"/><path d="M2 8h16v9a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4V8z"/><line x1="6" y1="1" x2="6" y2="4"/><line x1="10" y1="1" x2="10" y2="4"/><line x1="14" y1="1" x2="14" y2="4"/></svg>')
    readonly property string coffeeMutedSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8h1a4 4 0 0 1 0 8h-1"/><path d="M2 8h16v9a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4V8z"/></svg>')

    function formatRemaining(sec) {
        if (!sec || sec <= 0) return "Indefinite"
        var m = Math.ceil(sec / 60)
        if (m >= 60) {
            var h = Math.floor(m / 60)
            var rem = m % 60
            return rem > 0 ? (h + "h " + rem + "m") : (h + "h")
        }
        return m + "m left"
    }

    function applyStatusJson(raw) {
        if (!raw || !raw.trim()) return
        try {
            var d = JSON.parse(raw.trim())
            if (d.active !== undefined) root.caffeineActive = Boolean(d.active)
            if (d.timer_duration !== undefined) root.timerDuration = Number(d.timer_duration)
            if (d.remaining_seconds !== undefined) root.remainingSeconds = Number(d.remaining_seconds)
            if (d.screen_off_timeout !== undefined) root.screenOffTimeout = Number(d.screen_off_timeout)
            if (d.suspend_timeout !== undefined) root.suspendTimeout = Number(d.suspend_timeout)
            root.statusUpdated()
        } catch(e) {}
    }

    Process {
        id: statusProc
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/caffeine-manager.py", "status"]
        stdout: StdioCollector {
            onTextChanged: root.applyStatusJson(text)
        }
    }

    Process {
        id: cmdProc
        onExited: root.refreshStatus()
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.isOpen && root.caffeineActive && root.remainingSeconds > 0
        onTriggered: root.refreshStatus()
    }

    function refreshStatus() {
        if (!statusProc.running) statusProc.running = true
    }

    function setActive(enable, minsOverride) {
        var mins = (minsOverride !== undefined) ? minsOverride : root.timerDuration
        root.caffeineActive = enable
        if (minsOverride !== undefined) root.timerDuration = minsOverride
        cmdProc.running = false
        if (enable) {
            cmdProc.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/caffeine-manager.py", "on", String(mins)]
        } else {
            cmdProc.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/caffeine-manager.py", "off"]
        }
        cmdProc.running = true
        root.statusUpdated()
    }

    function selectDuration(mins) {
        root.timerDuration = mins
        if (root.caffeineActive) {
            setActive(true, mins)
        } else {
            cmdProc.running = false
            cmdProc.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/caffeine-manager.py", "config", "--timer", String(mins)]
            cmdProc.running = true
        }
    }

    function updateTimeouts(screenSec, suspSec) {
        root.screenOffTimeout = screenSec
        root.suspendTimeout = suspSec
        cmdProc.running = false
        cmdProc.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/caffeine-manager.py", "set-idle-timeouts", String(screenSec), String(suspSec)]
        cmdProc.running = true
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
                        text: "Idle Inhibitor"
                        font.family: "Outfit"
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    Text {
                        text: root.caffeineActive
                            ? ("Keeping awake · " + root.formatRemaining(root.remainingSeconds))
                            : "Normal hypridle sleep policy active"
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: root.caffeineActive ? Theme.accent : Theme.muted
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                // Inhibitor Switch
                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 24
                    radius: 12
                    color: root.caffeineActive ? Theme.accent : Theme.alpha(Theme.muted, 0.35)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.15)
                    Behavior on color { ColorAnimation { duration: 180 } }

                    Rectangle {
                        width: 18; height: 18; radius: 9
                        color: Theme.foreground
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.caffeineActive ? (parent.width - width - 3) : 3
                        Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.setActive(!root.caffeineActive)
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
            Flickable {
                width: parent.width
                height: parent.height - 62
                contentWidth: width
                contentHeight: bodyCol.height
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                Column {
                    id: bodyCol
                    width: parent.width
                    spacing: 12

                    // Hero Status Card
                    Rectangle {
                        width: parent.width
                        height: 68
                        radius: 13
                        color: root.caffeineActive ? Theme.alpha(Theme.accent, 0.14) : Theme.alpha(Theme.surface, 0.55)
                        border.width: 1
                        border.color: root.caffeineActive ? Theme.alpha(Theme.accent, 0.45) : Theme.alpha(Theme.foreground, 0.08)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 38
                                Layout.preferredHeight: 38
                                radius: 19
                                color: root.caffeineActive ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.foreground, 0.06)
                                Image {
                                    anchors.centerIn: parent
                                    width: 18; height: 18; sourceSize: Qt.size(36, 36)
                                    source: root.caffeineActive ? root.coffeeActiveSvg : root.coffeeMutedSvg
                                }
                            }

                            Column {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    text: root.caffeineActive ? "Caffeine Active" : "Caffeine Standby"
                                    font.family: "Outfit"
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    color: Theme.foreground
                                }
                                Text {
                                    text: root.caffeineActive ? "Screen lock and system suspend inhibited" : "System sleeps after configured idle timeouts"
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    color: Theme.muted
                                    elide: Text.ElideRight
                                    width: parent.width
                                }
                            }

                            Rectangle {
                                Layout.preferredHeight: 28
                                Layout.preferredWidth: heroBtnTxt.implicitWidth + 18
                                radius: 9
                                color: Theme.alpha(Theme.accent, 0.18)
                                border.width: 1
                                border.color: Theme.accent
                                Text {
                                    id: heroBtnTxt
                                    anchors.centerIn: parent
                                    text: root.caffeineActive ? "Disable" : "Keep Awake"
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: Theme.accent
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.setActive(!root.caffeineActive)
                                }
                            }
                        }
                    }

                    // Awake Timer Duration Card
                    Rectangle {
                        width: parent.width
                        height: 112
                        radius: 13
                        color: Theme.alpha(Theme.surface, 0.55)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)

                        Column {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            Text {
                                text: "INHIBITOR SESSION DURATION"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                font.letterSpacing: 0.8
                                color: Theme.muted
                            }

                            Grid {
                                width: parent.width
                                columns: 3
                                spacing: 6

                                Repeater {
                                    model: [
                                        { m: 0, label: "Indefinite" },
                                        { m: 15, label: "15m" },
                                        { m: 30, label: "30m" },
                                        { m: 60, label: "1h" },
                                        { m: 120, label: "2h" },
                                        { m: 240, label: "4h" }
                                    ]
                                    delegate: Rectangle {
                                        readonly property bool isSel: root.timerDuration === modelData.m
                                        width: (parent.width - 12) / 3
                                        height: 30
                                        radius: 8
                                        color: isSel ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                                        border.width: 1
                                        border.color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: 10
                                            font.weight: isSel ? Font.Bold : Font.Medium
                                            color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.78)
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.selectDuration(modelData.m)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Hypridle Timeouts Card
                    Rectangle {
                        width: parent.width
                        height: 138
                        radius: 13
                        color: Theme.alpha(Theme.surface, 0.55)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)

                        Column {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Text {
                                text: "HYPRIDLE TIMEOUT POLICY"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                font.letterSpacing: 0.8
                                color: Theme.muted
                            }

                            // Screen Off Row
                            Column {
                                width: parent.width
                                spacing: 4
                                Text { text: "Display Sleep Timeout"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.alpha(Theme.foreground, 0.75) }
                                Row {
                                    width: parent.width
                                    spacing: 5
                                    Repeater {
                                        model: [
                                            { s: 120, l: "2m" },
                                            { s: 300, l: "5m" },
                                            { s: 600, l: "10m" },
                                            { s: 900, l: "15m" },
                                            { s: 0, l: "Never" }
                                        ]
                                        delegate: Rectangle {
                                            readonly property bool isSel: root.screenOffTimeout === modelData.s
                                            width: (parent.width - 20) / 5
                                            height: 26
                                            radius: 7
                                            color: isSel ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                                            border.width: 1
                                            border.color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.l
                                                font.family: "JetBrains Mono"; font.pixelSize: 9
                                                font.weight: isSel ? Font.Bold : Font.Medium
                                                color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.75)
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.updateTimeouts(modelData.s, root.suspendTimeout)
                                            }
                                        }
                                    }
                                }
                            }

                            // Suspend Row
                            Column {
                                width: parent.width
                                spacing: 4
                                Text { text: "System Suspend Timeout"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.alpha(Theme.foreground, 0.75) }
                                Row {
                                    width: parent.width
                                    spacing: 5
                                    Repeater {
                                        model: [
                                            { s: 900, l: "15m" },
                                            { s: 1800, l: "30m" },
                                            { s: 3600, l: "1h" },
                                            { s: 7200, l: "2h" },
                                            { s: 0, l: "Never" }
                                        ]
                                        delegate: Rectangle {
                                            readonly property bool isSel: root.suspendTimeout === modelData.s
                                            width: (parent.width - 20) / 5
                                            height: 26
                                            radius: 7
                                            color: isSel ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.background, 0.50)
                                            border.width: 1
                                            border.color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.l
                                                font.family: "JetBrains Mono"; font.pixelSize: 9
                                                font.weight: isSel ? Font.Bold : Font.Medium
                                                color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.75)
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.updateTimeouts(root.screenOffTimeout, modelData.s)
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
