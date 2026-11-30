import QtQuick
import QtQuick.Controls

Switch {
    id: switchControl
    implicitWidth: 44
    implicitHeight: 22
    padding: 0

    indicator: Rectangle {
        implicitWidth: 44
        implicitHeight: 22
        radius: 11
        color: switchControl.checked ? Theme.alpha(Theme.accent, 0.24) : Theme.alpha(Theme.background, 0.60)
        border.width: 1
        border.color: switchControl.checked ? Theme.accent : Theme.alpha(Theme.foreground, 0.16)
        Behavior on color { ColorAnimation { duration: 160 } }
        Behavior on border.color { ColorAnimation { duration: 160 } }

        Rectangle {
            width: 14
            height: 14
            radius: 7
            color: switchControl.checked ? Theme.accent : Theme.alpha(Theme.foreground, 0.68)
            anchors.verticalCenter: parent.verticalCenter
            x: switchControl.checked ? (parent.width - width - 4) : 4

            Behavior on x {
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }
            Behavior on color { ColorAnimation { duration: 160 } }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.NoButton
    }
}
