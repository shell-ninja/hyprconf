import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "."

PopupWindow {
    id: tooltipRoot
    color: "transparent"
    visible: false

    property var itemData: null
    property string dockPosition: "bottom"
    property int windowCount: 0
    property bool shown: false
    readonly property int pad: 6

    implicitWidth: Math.max(80, Math.max(tooltipHeaderRow.implicitWidth, peekCol.visible ? peekCol.implicitWidth : 0) + 24) + pad * 2
    implicitHeight: Math.max(28, peekMainCol.implicitHeight + 14) + pad * 2

    readonly property var peekWindows: (itemData && itemData.windows) ? itemData.windows.slice(0, 3) : []
    readonly property int extraCount: (itemData && itemData.windows && itemData.windows.length > 3) ? (itemData.windows.length - 3) : 0

    Timer {
        id: hideCloseTimer
        interval: 165
        repeat: false
        onTriggered: {
            if (!tooltipRoot.shown) {
                tooltipRoot.visible = false
                tooltipRoot.itemData = null
            }
        }
    }

    function show(item, visualItem, position, parentWin, winCount) {
        if (!item || !item.name || !visualItem || !parentWin) return
        hideCloseTimer.stop()
        itemData = item
        dockPosition = position
        windowCount = winCount || 0
        anchor.window = parentWin
        anchor.item = visualItem

        if (dockPosition === "bottom") {
            anchor.edges = Edges.Top
            anchor.gravity = Edges.Top
            anchor.margins.bottom = 6
            anchor.margins.top = 0
            anchor.margins.left = 0
            anchor.margins.right = 0
        } else if (dockPosition === "top") {
            anchor.edges = Edges.Bottom
            anchor.gravity = Edges.Bottom
            anchor.margins.top = 6
            anchor.margins.bottom = 0
            anchor.margins.left = 0
            anchor.margins.right = 0
        } else if (dockPosition === "left") {
            anchor.edges = Edges.Right
            anchor.gravity = Edges.Right
            anchor.margins.left = 6
            anchor.margins.right = 0
            anchor.margins.top = 0
            anchor.margins.bottom = 0
        } else if (dockPosition === "right") {
            anchor.edges = Edges.Left
            anchor.gravity = Edges.Left
            anchor.margins.right = 6
            anchor.margins.left = 0
            anchor.margins.top = 0
            anchor.margins.bottom = 0
        }
        visible = true
        Qt.callLater(function() {
            if (tooltipRoot.visible) tooltipRoot.shown = true
        })
    }

    function hide() {
        shown = false
        hideCloseTimer.restart()
    }

    Rectangle {
        id: tipCard
        anchors.fill: parent
        anchors.margins: tooltipRoot.pad
        radius: 12
        clip: true
        color: Theme.glassElevated
        border.width: 0
        border.color: "transparent"

        property real openFraction: 0.0
        property real fadeOpacity: 0.0
        opacity: fadeOpacity
        scale: 0.82 + 0.18 * openFraction
        transformOrigin: {
            if (tooltipRoot.dockPosition === "top") return Item.Top
            if (tooltipRoot.dockPosition === "left") return Item.Left
            if (tooltipRoot.dockPosition === "right") return Item.Right
            return Item.Bottom
        }
        transform: Translate {
            readonly property real dist: 10 * (1.0 - tipCard.openFraction)
            y: tooltipRoot.dockPosition === "bottom" ? dist : (tooltipRoot.dockPosition === "top" ? -dist : 0)
            x: tooltipRoot.dockPosition === "left" ? -dist : (tooltipRoot.dockPosition === "right" ? dist : 0)
        }

        states: [
            State {
                name: "open"
                when: tooltipRoot.shown
                PropertyChanges {
                    target: tipCard
                    openFraction: 1.0
                    fadeOpacity: 1.0
                }
            }
        ]

        transitions: [
            Transition {
                to: "open"
                ParallelAnimation {
                    SpringAnimation {
                        target: tipCard
                        property: "openFraction"
                        spring: 6.2
                        damping: 0.26
                        epsilon: 0.003
                    }
                    NumberAnimation {
                        target: tipCard
                        property: "fadeOpacity"
                        duration: 150
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
            },
            Transition {
                to: ""
                ParallelAnimation {
                    NumberAnimation {
                        target: tipCard
                        property: "openFraction"
                        duration: 140
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                    }
                    NumberAnimation {
                        target: tipCard
                        property: "fadeOpacity"
                        duration: 120
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                    }
                }
            }
        ]

        // Specular top rim on floating tooltip pill
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.50; color: Theme.alpha(Theme.foreground, 0.22) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Column {
            id: peekMainCol
            anchors.centerIn: parent
            spacing: 5

            // App Name + Running Window Count Badge
            Row {
                id: tooltipHeaderRow
                spacing: 6
                anchors.horizontalCenter: parent.horizontalCenter

                Text {
                    id: tooltipText
                    anchors.verticalCenter: parent.verticalCenter
                    text: tooltipRoot.itemData ? (tooltipRoot.itemData.name || "") : ""
                    color: Theme.foreground
                    font.family: "Outfit"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    visible: tooltipRoot.windowCount > 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: winBadgeTxt.implicitWidth + 10
                    height: 15
                    radius: 7.5
                    color: Theme.alpha(Theme.primary, 0.22)
                    border.width: 0
                    border.color: "transparent"

                    Text {
                        id: winBadgeTxt
                        anchors.centerIn: parent
                        text: tooltipRoot.windowCount + (tooltipRoot.windowCount === 1 ? " win" : " wins")
                        font.family: "Outfit"
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: Theme.primary
                    }
                }
            }

            // Up to 3 Running Windows Preview
            Column {
                id: peekCol
                visible: tooltipRoot.peekWindows.length > 0
                spacing: 3

                Repeater {
                    model: tooltipRoot.peekWindows
                    delegate: Row {
                        required property var modelData
                        spacing: 5

                        Rectangle {
                            width: 5
                            height: 5
                            radius: 2.5
                            anchors.verticalCenter: parent.verticalCenter
                            color: (modelData && modelData.activated) ? Theme.primary : Theme.alpha(Theme.foreground, 0.38)
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: (modelData && modelData.title) ? modelData.title : (tooltipRoot.itemData ? tooltipRoot.itemData.name : "")
                            font.family: "Outfit"
                            font.pixelSize: 10
                            color: (modelData && modelData.activated) ? Theme.foreground : Theme.alpha(Theme.foreground, 0.72)
                            elide: Text.ElideRight
                            width: Math.min(160, implicitWidth)
                        }

                        Text {
                            visible: Boolean(modelData && modelData.workspace && modelData.workspace > 0)
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData ? ("WS" + modelData.workspace) : ""
                            font.family: "Outfit"
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            color: Theme.tertiary
                        }
                    }
                }

                Text {
                    visible: tooltipRoot.extraCount > 0
                    text: "+" + tooltipRoot.extraCount + " more open"
                    font.family: "Outfit"
                    font.pixelSize: 9
                    color: Theme.alpha(Theme.foreground, 0.55)
                }
            }
        }
    }
}
