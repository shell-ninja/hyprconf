import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import ".."

Pill {
    id: rootPill
    hPad: 4
    spacing: 3
    clickable: false

    // System Mode (Tri-State: 0 Normal, 1 Game, 2 Presentation)
    Item {
        id: systemModeBtn
        width: 26
        height: 26
        implicitWidth: 26
        implicitHeight: 26
        Layout.preferredWidth: 26
        Layout.preferredHeight: 26
        z: isHovered ? 1000 : 1
        readonly property bool isHovered: modeHover.hovered || modeMouse.containsMouse
        readonly property int currentMode: (typeof bar !== "undefined" && bar) ? bar.systemMode : 0

        property bool modePulse: false
        Timer {
            id: pulseResetTimer
            interval: 220
            repeat: false
            onTriggered: systemModeBtn.modePulse = false
        }
        onCurrentModeChanged: {
            systemModeBtn.modePulse = true
            pulseResetTimer.restart()
        }

        // Scaled Visual Badge
        Rectangle {
            anchors.fill: parent
            radius: 13
            color: systemModeBtn.currentMode === 1
                   ? Theme.accent
                   : (systemModeBtn.currentMode === 2
                      ? Theme.secondary
                      : (systemModeBtn.isHovered ? Theme.alpha(Theme.accent, 0.18) : "transparent"))
            scale: systemModeBtn.isHovered ? (modeMouse.pressed ? 0.90 : 1.12) : 1.0
            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on scale {
                NumberAnimation {
                    duration: 280
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ]
                }
            }

            SvgIcon {
                anchors.centerIn: parent
                name: systemModeBtn.currentMode === 1 ? "gamepad" : (systemModeBtn.currentMode === 2 ? "presentation" : "desktop")
                size: 13
                color: (systemModeBtn.currentMode === 1 || systemModeBtn.currentMode === 2)
                       ? Theme.background
                       : (systemModeBtn.isHovered ? Theme.accent : Theme.alpha(Theme.foreground, 0.75))
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }

        HoverHandler {
            id: modeHover
        }

        MouseArea {
            id: modeMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (typeof bar !== "undefined" && bar) bar.cycleSystemMode()
        }

        // Obsidian Glass Hover Tooltip (Caelestia Expressive Drop-down)
        BarTooltip {
            id: modeTooltip
            anchorItem: systemModeBtn
            targetItem: systemModeBtn
            shown: systemModeBtn.isHovered
            bodyWidth: 260
            paddingX: 10
            paddingY: 10
            bottomRadius: 12

                // Header: Icon + Title + Status Badge
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    SvgIcon {
                        name: systemModeBtn.currentMode === 1 ? "gamepad" : (systemModeBtn.currentMode === 2 ? "presentation" : "desktop")
                        size: 14
                        color: systemModeBtn.currentMode === 1 ? Theme.accent : (systemModeBtn.currentMode === 2 ? Theme.secondary : Theme.foreground)
                        scale: systemModeBtn.modePulse ? 1.25 : 1.0
                        rotation: systemModeBtn.currentMode * 120
                        Behavior on color { ColorAnimation { duration: 180 } }
                        Behavior on scale {
                            NumberAnimation {
                                duration: 280
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ]
                            }
                        }
                        Behavior on rotation {
                            NumberAnimation {
                                duration: 360
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: [ 0.38, 1.21, 0.22, 1.0, 1, 1 ]
                            }
                        }
                    }

                    Text {
                        text: systemModeBtn.currentMode === 1 ? "Game Mode" : (systemModeBtn.currentMode === 2 ? "Class Mode" : "Normal Mode")
                        font.family: "Outfit"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.foreground
                        scale: systemModeBtn.modePulse ? 1.05 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: badgeText.implicitWidth + 12
                        implicitHeight: 18
                        radius: 9
                        scale: systemModeBtn.modePulse ? 1.15 : 1.0
                        color: systemModeBtn.currentMode === 1
                               ? Theme.alpha(Theme.accent, 0.25)
                               : (systemModeBtn.currentMode === 2
                                  ? Theme.alpha(Theme.secondary, 0.25)
                                  : Theme.alpha(Theme.foreground, 0.10))
                        border.width: 0
                        border.color: "transparent"

                        Behavior on scale {
                            NumberAnimation {
                                duration: 280
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ]
                            }
                        }
                        Behavior on color { ColorAnimation { duration: 180 } }
                        Behavior on border.color { ColorAnimation { duration: 180 } }

                        Text {
                            id: badgeText
                            anchors.centerIn: parent
                            text: systemModeBtn.currentMode === 1 ? "GAME ON" : (systemModeBtn.currentMode === 2 ? "CLASS" : "STANDARD")
                            font.family: "Outfit"
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            color: systemModeBtn.currentMode === 1 ? Theme.accent : (systemModeBtn.currentMode === 2 ? Theme.secondary : Theme.alpha(Theme.foreground, 0.60))
                        }
                    }
                }

                // Divider
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.alpha(Theme.accent, 0.15)
                }

                // Feature Lists Animated Container
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 74

                    // Normal Mode (0)
                    ColumnLayout {
                        id: normalCol
                        anchors.fill: parent
                        spacing: 5
                        opacity: systemModeBtn.currentMode === 0 ? 1.0 : 0.0
                        visible: opacity > 0.01
                        transform: Translate { y: systemModeBtn.currentMode === 0 ? 0 : (systemModeBtn.currentMode > 0 ? -6 : 6) }
                        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
                        Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.accent }
                            Text {
                                text: "Obsidian glass & window blur active"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.accent }
                            Text {
                                text: "Smooth spring physics animations"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.accent }
                            Text {
                                text: "Desktop notifications & toasts active"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.accent }
                            Text {
                                text: "Standard sleep & balanced power"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                    }

                    // Game Mode (1)
                    ColumnLayout {
                        id: gameCol
                        anchors.fill: parent
                        spacing: 5
                        opacity: systemModeBtn.currentMode === 1 ? 1.0 : 0.0
                        visible: opacity > 0.01
                        transform: Translate { y: systemModeBtn.currentMode === 1 ? 0 : (systemModeBtn.currentMode > 1 ? -6 : 6) }
                        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
                        Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.accent }
                            Text {
                                text: "100% opacity on all windows"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.accent }
                            Text {
                                text: "0ms latency direct scanout tearing"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.accent }
                            Text {
                                text: "Blur, wobble, motion blur & anim off"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.accent }
                            Text {
                                text: "Max performance CPU profile"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                    }

                    // Class Mode (2)
                    ColumnLayout {
                        id: presCol
                        anchors.fill: parent
                        spacing: 5
                        opacity: systemModeBtn.currentMode === 2 ? 1.0 : 0.0
                        visible: opacity > 0.01
                        transform: Translate { y: systemModeBtn.currentMode === 2 ? 0 : (systemModeBtn.currentMode < 2 ? 6 : -6) }
                        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }
                        Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.secondary }
                            Text {
                                text: "100% window opacity & blur/wobble off"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.secondary }
                            Text {
                                text: "Smooth window animations active"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.secondary }
                            Text {
                                text: "Do Not Disturb (DND) — popups silenced"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                        RowLayout {
                            spacing: 6
                            Rectangle { width: 4; height: 4; radius: 2; color: Theme.secondary }
                            Text {
                                text: "Display sleep & lock inhibited (Caffeine)"
                                font.family: "Outfit"; font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.85)
                            }
                        }
                    }
                }

                // Footer: Click hint
                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.alpha(Theme.foreground, 0.08)
                }

                Text {
                    text: systemModeBtn.currentMode === 0
                          ? "Click to switch to Game Mode"
                          : (systemModeBtn.currentMode === 1
                             ? "Click to switch to Class Mode"
                             : "Click to switch to Normal Mode")
                    font.family: "Outfit"
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                    color: Theme.alpha(Theme.foreground, 0.50)
                }
        }
    }

    // Caffeine
    Rectangle {
        id: caffeineBtn
        implicitWidth: 26
        implicitHeight: 26
        radius: 13
        color: (typeof bar !== "undefined" && bar && bar.caffeine)
               ? Theme.accent
               : (caffeineMouse.containsMouse ? Theme.alpha(Theme.accent, 0.18) : "transparent")
        scale: caffeineMouse.containsMouse ? (caffeineMouse.pressed ? 0.90 : 1.12) : 1.0
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on scale {
            NumberAnimation {
                duration: 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ]
            }
        }

        SvgIcon {
            anchors.centerIn: parent
            name: "coffee"
            size: 13
            color: (typeof bar !== "undefined" && bar && bar.caffeine)
                   ? Theme.background
                   : (caffeineMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.75))
            Behavior on color { ColorAnimation { duration: 150 } }
        }
        MouseArea {
            id: caffeineMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (typeof bar !== "undefined" && bar) bar.toggleCaffeine()
        }
    }

    // Night Light
    Rectangle {
        id: nightLightBtn
        implicitWidth: 26
        implicitHeight: 26
        radius: 13
        color: (typeof bar !== "undefined" && bar && bar.nightLight)
               ? Theme.accent
               : (nightLightMouse.containsMouse ? Theme.alpha(Theme.accent, 0.18) : "transparent")
        scale: nightLightMouse.containsMouse ? (nightLightMouse.pressed ? 0.90 : 1.12) : 1.0
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on scale {
            NumberAnimation {
                duration: 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ]
            }
        }

        SvgIcon {
            anchors.centerIn: parent
            name: "moonStar"
            size: 13
            color: (typeof bar !== "undefined" && bar && bar.nightLight)
                   ? Theme.background
                   : (nightLightMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.75))
            Behavior on color { ColorAnimation { duration: 150 } }
        }
        MouseArea {
            id: nightLightMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (typeof bar !== "undefined" && bar) bar.toggleNightLight()
        }
    }

    // Clipboard
    Rectangle {
        id: clipBtn
        implicitWidth: clipRow.implicitWidth + 10
        implicitHeight: 26
        radius: 13
        color: clipMouse.containsMouse ? Theme.alpha(Theme.accent, 0.18) : "transparent"
        scale: clipMouse.containsMouse ? (clipMouse.pressed ? 0.90 : 1.10) : 1.0
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on scale {
            NumberAnimation {
                duration: 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ]
            }
        }

        RowLayout {
            id: clipRow
            anchors.centerIn: parent
            spacing: 4

            SvgIcon {
                name: "clipboard"
                size: 13
                color: clipMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.78)
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            Text {
                visible: ((typeof bar !== "undefined" && bar) ? bar.clipCount : 0) > 0
                text: ((typeof bar !== "undefined" && bar) ? bar.clipCount : 0).toString()
                font.family: "JetBrains Mono, Outfit, monospace"
                font.pixelSize: 10
                font.weight: Font.Bold
                color: clipMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.72)
                Behavior on color { ColorAnimation { duration: 150 } }
            }
        }
        MouseArea {
            id: clipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (typeof bar !== "undefined" && bar) bar.toggleClipboard(clipBtn)
        }
    }

    Component.onCompleted: {
        if (typeof bar !== "undefined" && bar) bar.togglesTrigger = rootPill
    }
    Component.onDestruction: {
        if (typeof bar !== "undefined" && bar && bar.togglesTrigger === rootPill) bar.togglesTrigger = null
    }
}
