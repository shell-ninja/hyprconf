import QtQuick
import "./effects_mod" as Effects

Rectangle {
    id: root

    default property alias content: innerContent.data
    property string title: ""
    property string description: ""

    width: parent ? parent.width : 200
    implicitHeight: mainLayout.implicitHeight + 28
    height: implicitHeight
    radius: 14
    clip: true
    color: Theme.alpha(Theme.surface, 0.44)
    border.width: 1
    border.color: Theme.alpha(Theme.foreground, 0.08)

    Effects.SpotlightBorder {
        cornerRadius: root.radius
        borderWidth: 1.5
        spotRadius: 150
        proximityMargin: 24
        glowColor: Theme.foreground
    }

    // Specular top rim hairline
    Rectangle {
        z: 2
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.25; color: Theme.alpha(Theme.foreground, 0.08) }
            GradientStop { position: 0.5; color: Theme.alpha(Theme.accent, 0.26) }
            GradientStop { position: 0.75; color: Theme.alpha(Theme.foreground, 0.08) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    Column {
        id: mainLayout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 12

        Column {
            width: parent.width
            spacing: 2
            visible: root.title.length > 0

            Text {
                text: root.title
                color: Theme.foreground
                font.family: "Outfit"
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Text {
                text: root.description
                color: Theme.alpha(Theme.foreground, 0.54)
                font.family: "Outfit"
                font.pixelSize: 11
                visible: root.description.length > 0
            }
        }

        Column {
            id: innerContent
            width: parent.width
            spacing: 10
        }
    }
}
