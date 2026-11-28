import QtQuick
import "."

Item {
    id: root

    property string title: ""
    property int value: 50
    property int minValue: 0
    property int maxValue: 100
    property color fillColor: Theme.accent
    property string iconSvg: ""
    property bool interactive: true
    property bool isMuted: false

    property string orientation: "vertical" // "vertical" | "horizontal" | "auto"
    property int colSpan: 1
    property int rowSpan: 3
    property bool showMixerBadge: false
    readonly property bool isHorizontal: orientation === "horizontal" || (orientation !== "vertical" && (colSpan > rowSpan || width > height))

    signal sliderMoved(int newValue)
    signal iconClicked()
    signal rightClicked()
    signal mixerRequested()

    function handleWheel(wheel) {
        if (!root.interactive || !wheel) return
        var rawDelta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x
        if (rawDelta === 0 && wheel.pixelDelta) {
            rawDelta = wheel.pixelDelta.y !== 0 ? wheel.pixelDelta.y : wheel.pixelDelta.x
        }
        if (rawDelta === 0) return
        wheel.accepted = true
        var step = rawDelta > 0 ? 5 : -5
        var nextVal = Math.max(root.minValue, Math.min(root.maxValue, root.value + step))
        if (nextVal !== root.value) {
            root.sliderMoved(nextVal)
        }
    }

    implicitWidth: isHorizontal ? 218 : 58
    implicitHeight: isHorizontal ? 46 : 166

    // Futuristic Obsidian Glass HUD Slider Track
    Rectangle {
        id: track
        anchors.fill: parent
        radius: root.isHorizontal ? Math.min(14, height / 2) : 15
        color: Theme.alpha(Theme.background, 0.56)
        border.color: trackMouse.containsMouse ? Theme.alpha(root.fillColor, 0.45) : Theme.alpha(Theme.foreground, 0.08)
        border.width: 1
        clip: true
        scale: trackMouse.pressed ? 0.985 : 1.0

        Behavior on border.color { ColorAnimation { duration: 150 } }
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        GlassRim {
            horizontalInset: root.isHorizontal ? 14 : 10
            peakOpacity: 0.70
        }

        // Holographic translucent level indicator with luminous meniscus cap
        Rectangle {
            id: fillLevel
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.right: root.isHorizontal ? undefined : parent.right
            anchors.top: root.isHorizontal ? parent.top : undefined

            height: root.isHorizontal ? parent.height : parent.height * Math.max(0.0, Math.min(1.0, root.value / root.maxValue))
            width: root.isHorizontal ? parent.width * Math.max(0.0, Math.min(1.0, root.value / root.maxValue)) : parent.width

            radius: root.isHorizontal ? Math.min(14, height / 2) : 15
            clip: true

            readonly property color effectiveColor: root.isMuted ? Theme.muted : root.fillColor

            gradient: Gradient {
                orientation: root.isHorizontal ? Gradient.Horizontal : Gradient.Vertical
                GradientStop { position: 0.0; color: root.isHorizontal ? Theme.alpha(fillLevel.effectiveColor, 0.18) : Theme.alpha(fillLevel.effectiveColor, 0.56) }
                GradientStop { position: 1.0; color: root.isHorizontal ? Theme.alpha(fillLevel.effectiveColor, 0.56) : Theme.alpha(fillLevel.effectiveColor, 0.18) }
            }

            Behavior on height {
                enabled: !root.isHorizontal
                NumberAnimation { duration: 80; easing.type: Easing.OutQuad }
            }
            Behavior on width {
                enabled: root.isHorizontal
                NumberAnimation { duration: 80; easing.type: Easing.OutQuad }
            }
        }

        // Circular or inline icon badge
        Rectangle {
            id: iconBadge
            z: 10
            anchors.bottom: root.isHorizontal ? undefined : parent.bottom
            anchors.bottomMargin: root.isHorizontal ? 0 : 9
            anchors.horizontalCenter: root.isHorizontal ? undefined : parent.horizontalCenter
            anchors.left: root.isHorizontal ? parent.left : undefined
            anchors.leftMargin: root.isHorizontal ? 10 : 0
            anchors.verticalCenter: root.isHorizontal ? parent.verticalCenter : undefined

            width: root.isHorizontal ? 26 : 28
            height: root.isHorizontal ? 26 : 28
            radius: width / 2
            color: iconMouse.containsMouse
                ? Theme.alpha(Theme.foreground, 0.16)
                : (root.value > 8 ? Theme.alpha(Theme.background, 0.38) : "transparent")
            border.width: root.value > 8 || iconMouse.containsMouse ? 1 : 0
            border.color: iconMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.24) : Theme.alpha(Theme.foreground, 0.10)

            Behavior on color { ColorAnimation { duration: 120 } }

            Image {
                anchors.centerIn: parent
                width: root.isHorizontal ? 14 : 15
                height: root.isHorizontal ? 14 : 15
                sourceSize: Qt.size(32, 32)
                source: root.iconSvg
            }

            MouseArea {
                id: iconMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.iconClicked()
                onWheel: function(wheel) { root.handleWheel(wheel) }
            }
        }

        // Title label (in Horizontal mode)
        Text {
            id: horizontalTitle
            visible: root.isHorizontal && (root.title.length > 0)
            anchors.left: iconBadge.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.title
            font.family: "Outfit"
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: Theme.foreground
            opacity: 0.92
        }

        // Crisp Percentage Readout
        Text {
            id: percentLabel
            anchors.top: root.isHorizontal ? undefined : parent.top
            anchors.topMargin: root.isHorizontal ? 0 : 10
            anchors.horizontalCenter: root.isHorizontal ? undefined : parent.horizontalCenter
            anchors.right: root.isHorizontal ? parent.right : undefined
            anchors.rightMargin: root.isHorizontal ? 12 : 0
            anchors.verticalCenter: root.isHorizontal ? parent.verticalCenter : undefined

            text: root.isMuted ? "MUTE" : (root.value + "%")
            font.family: "JetBrains Mono"
            font.pixelSize: 10
            font.weight: Font.Bold
            color: root.isMuted ? Theme.error : Theme.foreground
            opacity: 0.92
        }

        // Mouse interaction across the slider track
        MouseArea {
            id: trackMouse
            anchors.fill: parent
            enabled: root.interactive
            hoverEnabled: true
            preventStealing: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            function updateFromCoord(posX, posY) {
                var norm = 0.0
                if (root.isHorizontal) {
                    norm = posX / track.width
                } else {
                    norm = 1.0 - (posY / track.height)
                }
                var clamped = Math.max(0.0, Math.min(1.0, norm))
                var newVal = Math.round(clamped * (root.maxValue - root.minValue) + root.minValue)
                root.sliderMoved(newVal)
            }

            onPressed: function(mouse) {
                if (mouse.button === Qt.RightButton) {
                    root.rightClicked()
                    return
                }
                updateFromCoord(mouse.x, mouse.y)
            }
            onPositionChanged: function(mouse) {
                if (pressed && (mouse.buttons & Qt.LeftButton)) {
                    updateFromCoord(mouse.x, mouse.y)
                }
            }
            onWheel: function(wheel) { root.handleWheel(wheel) }
        }

        // Compact Mixer Trigger Badge (Volume slider)
        Rectangle {
            visible: root.showMixerBadge && !root.isHorizontal
            z: 12
            anchors.top: percentLabel.bottom
            anchors.topMargin: 4
            anchors.horizontalCenter: parent.horizontalCenter
            width: 24
            height: 14
            radius: 7
            color: mixerMouse.containsMouse ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.background, 0.45)
            border.width: 1
            border.color: mixerMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.14)

            Row {
                anchors.centerIn: parent
                spacing: 2
                Rectangle { width: 2.5; height: 2.5; radius: 1.25; color: mixerMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.72) }
                Rectangle { width: 2.5; height: 2.5; radius: 1.25; color: mixerMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.72) }
                Rectangle { width: 2.5; height: 2.5; radius: 1.25; color: mixerMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.72) }
            }

            MouseArea {
                id: mixerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.mixerRequested()
                onWheel: function(wheel) { root.handleWheel(wheel) }
            }
        }
    }
}
