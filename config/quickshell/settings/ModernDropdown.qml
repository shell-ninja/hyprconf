import QtQuick
import QtQuick.Controls

Item {
    id: root

    property var model: []
    property string currentValue: ""
    property string placeholder: "Select..."
    signal selected(string value, int index)

    implicitWidth: 180
    implicitHeight: 34

    property real lastCloseTime: 0

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    Rectangle {
        id: buttonBox
        anchors.fill: parent
        radius: 9
        color: btnMouse.containsMouse ? Theme.alpha(Theme.surface, 0.78) : Theme.alpha(Theme.background, 0.56)
        border.width: 1
        border.color: popup.visible ? Theme.accent : (btnMouse.containsMouse ? Theme.alpha(Theme.accent, 0.36) : Theme.alpha(Theme.foreground, 0.10))

        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on border.color { ColorAnimation { duration: 120 } }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: arrowIcon.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: root.currentValue ? root.currentValue : root.placeholder
            color: root.currentValue ? Theme.foreground : Theme.alpha(Theme.foreground, 0.45)
            font.family: "Outfit"
            font.pixelSize: 11
            font.weight: Font.Medium
            elide: Text.ElideRight
        }

        Image {
            id: arrowIcon
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 11
            height: 11
            sourceSize: Qt.size(22, 22)
            rotation: popup.visible ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            source: root.svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"/></svg>')
        }

        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                var elapsed = Date.now() - root.lastCloseTime
                if (popup.visible) {
                    popup.close()
                } else if (elapsed > 200) {
                    popup.open()
                }
            }
        }
    }

    Popup {
        id: popup
        y: root.height + 4
        width: Math.max(root.width, 160)
        implicitHeight: Math.min(220, listCol.implicitHeight + 12)
        padding: 4
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        onAboutToHide: root.lastCloseTime = Date.now()
        onClosed: root.lastCloseTime = Date.now()

        background: Rectangle {
            radius: 11
            color: Theme.alpha(Theme.background, 0.96)
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.35)
        }

        contentItem: ScrollView {
            clip: true
            contentWidth: availableWidth

            Column {
                id: listCol
                width: parent.width
                spacing: 2

                Repeater {
                    model: root.model

                    Rectangle {
                        width: parent.width
                        height: 30
                        radius: 7
                        readonly property string itemText: (typeof modelData === "object" && modelData.text !== undefined) ? modelData.text : String(modelData)
                        readonly property string itemVal: (typeof modelData === "object" && modelData.value !== undefined) ? modelData.value : String(modelData)
                        readonly property bool isCurrent: root.currentValue === itemVal

                        color: isCurrent
                            ? Theme.alpha(Theme.accent, 0.18)
                            : (itemMouse.containsMouse ? Theme.alpha(Theme.surface, 0.65) : "transparent")

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.itemText
                            color: parent.isCurrent ? Theme.accent : Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: parent.isCurrent ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            id: itemMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.currentValue = parent.itemVal
                                root.selected(parent.itemVal, index)
                                popup.close()
                            }
                        }
                    }
                }
            }
        }
    }
}
