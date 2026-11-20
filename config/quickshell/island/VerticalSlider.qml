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
    readonly property bool isHorizontal: orientation === "horizontal" || (orientation !== "vertical" && (colSpan > rowSpan || width > height))

    signal sliderMoved(int newValue)
    signal iconClicked()

    implicitWidth: isHorizontal ? 218 : 70
    implicitHeight: isHorizontal ? 48 : 164

    // Frosted glass slider track
    Rectangle {
        id: track
        anchors.fill: parent
        radius: root.isHorizontal ? Math.min(16, height / 2) : 20
        color: Theme.glassElevated
        border.color: trackMouse.containsMouse ? Theme.alpha(root.fillColor, 0.35) : Theme.alpha(Theme.foreground, 0.10)
        border.width: 1
        clip: true
        scale: trackMouse.pressed ? 0.985 : 1.0

        Behavior on border.color { ColorAnimation { duration: 150 } }
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        GlassRim {
            horizontalInset: root.isHorizontal ? 16 : 12
            peakOpacity: 0.9
        }

        // Filled level indicator (adapts: vertical grows upward from bottom; horizontal grows rightward from left)
        Rectangle {
            id: fillLevel
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.right: root.isHorizontal ? undefined : parent.right
            anchors.top: root.isHorizontal ? parent.top : undefined

            height: root.isHorizontal ? parent.height : parent.height * Math.max(0.0, Math.min(1.0, root.value / root.maxValue))
            width: root.isHorizontal ? parent.width * Math.max(0.0, Math.min(1.0, root.value / root.maxValue)) : parent.width

            radius: root.isHorizontal ? Math.min(16, height / 2) : 20
            opacity: 0.96
            clip: true

            gradient: Gradient {
                orientation: root.isHorizontal ? Gradient.Horizontal : Gradient.Vertical
                GradientStop { position: 0.0; color: root.isMuted ? Theme.muted : Qt.lighter(root.fillColor, 1.10) }
                GradientStop { position: 1.0; color: root.isMuted ? Theme.alpha(Theme.muted, 0.85) : root.fillColor }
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
            anchors.bottomMargin: root.isHorizontal ? 0 : 10
            anchors.horizontalCenter: root.isHorizontal ? undefined : parent.horizontalCenter
            anchors.left: root.isHorizontal ? parent.left : undefined
            anchors.leftMargin: root.isHorizontal ? 10 : 0
            anchors.verticalCenter: root.isHorizontal ? parent.verticalCenter : undefined

            width: root.isHorizontal ? 28 : 32
            height: root.isHorizontal ? 28 : 32
            radius: width / 2
            color: iconMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.15) : "transparent"

            Image {
                anchors.centerIn: parent
                width: root.isHorizontal ? 15 : 18
                height: root.isHorizontal ? 15 : 18
                sourceSize: Qt.size(36, 36)
                source: root.iconSvg
            }

            MouseArea {
                id: iconMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.iconClicked()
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
            color: (fillLevel.width >= (horizontalTitle.x + horizontalTitle.width * 0.6)) ? Theme.background : Theme.foreground
            opacity: 0.92
            Behavior on color { ColorAnimation { duration: 100 } }
        }

        // Percentage value badge
        Text {
            id: percentLabel
            anchors.top: root.isHorizontal ? undefined : parent.top
            anchors.topMargin: root.isHorizontal ? 0 : 10
            anchors.horizontalCenter: root.isHorizontal ? undefined : parent.horizontalCenter
            anchors.right: root.isHorizontal ? parent.right : undefined
            anchors.rightMargin: root.isHorizontal ? 12 : 0
            anchors.verticalCenter: root.isHorizontal ? parent.verticalCenter : undefined

            text: root.isMuted ? "MUTE" : (root.value + "%")
            font.family: "Outfit"
            font.pixelSize: 12
            font.weight: Font.Bold
            color: root.isHorizontal
                ? ((fillLevel.width >= (percentLabel.x + percentLabel.width * 0.5)) ? Theme.background : Theme.foreground)
                : ((fillLevel.height >= (parent.height - 28)) ? Theme.background : Theme.foreground)
            opacity: 0.95
            Behavior on color { ColorAnimation { duration: 100 } }
        }

        // Mouse interaction across the slider track
        MouseArea {
            id: trackMouse
            anchors.fill: parent
            enabled: root.interactive
            hoverEnabled: true
            preventStealing: true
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

            onPressed: function(mouse) { updateFromCoord(mouse.x, mouse.y) }
            onPositionChanged: function(mouse) {
                if (pressed) {
                    updateFromCoord(mouse.x, mouse.y)
                }
            }

            onWheel: function(wheel) {
                var delta = wheel.angleDelta.y > 0 ? 5 : -5
                var newVal = Math.max(root.minValue, Math.min(root.maxValue, root.value + delta))
                root.sliderMoved(newVal)
            }
        }

        WheelHandler {
            target: track
            enabled: root.interactive
            onWheel: function(event) {
                var delta = event.angleDelta.y > 0 ? 5 : -5
                var newVal = Math.max(root.minValue, Math.min(root.maxValue, root.value + delta))
                root.sliderMoved(newVal)
            }
        }
    }
}
