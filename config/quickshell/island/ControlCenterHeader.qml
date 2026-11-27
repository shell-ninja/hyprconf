import QtQuick
import Quickshell
import Quickshell.Io
import "."

Rectangle {
    id: root

    implicitWidth: 444
    implicitHeight: 34
    radius: 12
    color: Theme.alpha(Theme.background, 0.48)
    border.color: Theme.alpha(Theme.foreground, 0.07)
    border.width: 1
    clip: true

    GlassRim {
        horizontalInset: 14
        peakOpacity: 0.60
    }

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string settingsSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.alpha(Theme.foreground, 0.82) + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>')
    readonly property string clockSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg>')

    property string currentTime: "12:00"
    property string currentDate: "Thu, Nov 19"
    property string ramString: "RAM -- GB"

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var now = new Date()
            var hh = now.getHours().toString().padStart(2, '0')
            var mm = now.getMinutes().toString().padStart(2, '0')
            root.currentTime = hh + ":" + mm

            var days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
            var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
            root.currentDate = days[now.getDay()] + ", " + months[now.getMonth()] + " " + now.getDate()
        }
    }

    Process {
        id: ramReader
        command: ["awk", "/MemTotal/{t=$2} /MemAvailable/{a=$2} END {printf \"RAM %.1f GB\", (t-a)/1048576}", "/proc/meminfo"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (text && text.trim().length > 0) root.ramString = text.trim()
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: {
            if (!ramReader.running) ramReader.running = true
        }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 8

        // Left: Time & Date
        Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Image {
                width: 13
                height: 13
                source: root.clockSvg
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: root.currentTime
                font.family: "Outfit"
                font.pixelSize: 12
                font.weight: Font.Bold
                color: Theme.foreground
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: "• " + root.currentDate
                font.family: "Outfit"
                font.pixelSize: 11
                font.weight: Font.Medium
                color: Theme.alpha(Theme.foreground, 0.60)
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Right side: RAM pill + Settings gear
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            // RAM load capsule
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                height: 20
                width: ramText.implicitWidth + 14
                radius: 10
                color: Theme.alpha(Theme.accent, 0.12)
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.28)

                Text {
                    id: ramText
                    anchors.centerIn: parent
                    text: root.ramString
                    font.family: "JetBrains Mono"
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    color: Theme.accent
                }
            }

            // Settings button
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 24
                radius: 12
                color: setMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.12) : "transparent"
                border.width: 1
                border.color: setMouse.containsMouse ? Theme.alpha(Theme.accent, 0.35) : "transparent"
                scale: setMouse.pressed ? 0.92 : (setMouse.containsMouse ? 1.05 : 1.0)

                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on border.color { ColorAnimation { duration: 120 } }

                Image {
                    anchors.centerIn: parent
                    width: 13
                    height: 13
                    source: root.settingsSvg
                }

                MouseArea {
                    id: setMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["bash", Quickshell.env("HOME") ? (Quickshell.env("HOME") + "/.hyprconf/hypr/scripts/sh/qs-settings.sh") : "/home/" + Quickshell.env("USER") + "/.hyprconf/hypr/scripts/sh/qs-settings.sh", "--island"])
                    }
                }
            }
        }
    }
}
