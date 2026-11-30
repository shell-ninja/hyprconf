import QtQuick
import QtQuick.Controls

Slider {
    id: sliderControl
    implicitHeight: 30

    background: Rectangle {
        x: sliderControl.leftPadding
        y: sliderControl.topPadding + sliderControl.availableHeight / 2 - height / 2
        implicitWidth: 200
        implicitHeight: 6
        width: sliderControl.availableWidth
        height: implicitHeight
        radius: 3
        color: Theme.alpha(Theme.background, 0.65)
        border.width: 1
        border.color: Theme.alpha(Theme.foreground, 0.10)

        Rectangle {
            width: sliderControl.visualPosition * parent.width
            height: parent.height
            radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Theme.primary }
                GradientStop { position: 1.0; color: Theme.accent }
            }
        }
    }

    handle: Rectangle {
        x: sliderControl.leftPadding + sliderControl.visualPosition * (sliderControl.availableWidth - width)
        y: sliderControl.topPadding + sliderControl.availableHeight / 2 - height / 2
        implicitWidth: 16
        implicitHeight: 16
        radius: 8
        color: Theme.background
        border.width: 2.5
        border.color: sliderControl.pressed ? Qt.lighter(Theme.accent, 1.25) : Theme.accent

        scale: sliderControl.pressed ? 1.18 : (sliderControl.hovered ? 1.10 : 1.0)
        Behavior on scale { NumberAnimation { duration: 100 } }
        Behavior on border.color { ColorAnimation { duration: 120 } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.NoButton
    }
}
