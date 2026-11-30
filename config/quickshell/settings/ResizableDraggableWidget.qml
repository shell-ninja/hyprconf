import QtQuick
import "."

Item {
    id: root

    property string moduleKey: ""
    property string title: ""
    property real normX: 0.5
    property real normY: 0.5
    property real widgetScale: 1.0
    property real previewScale: 1.0
    readonly property real effectiveScale: widgetScale * previewScale
    property real canvasWidth: 600
    property real canvasHeight: 400
    property bool isSelected: false
    property bool interactive: true
    property bool isDragging: dragArea.drag.active
    property bool isResizing: resizeMouse.drag.active

    signal positionDropped(real newNormX, real newNormY)
    signal scaleModified(real newScale)
    signal widgetSelected(string key)

    default property alias content: contentWrapper.data

    width: (contentWrapper.childrenRect.width > 0 ? contentWrapper.childrenRect.width : 100) * effectiveScale
    height: (contentWrapper.childrenRect.height > 0 ? contentWrapper.childrenRect.height : 50) * effectiveScale

    function updatePositionFromNorm() {
        if (!isDragging && canvasWidth > 0 && canvasHeight > 0) {
            x = Math.round(normX * canvasWidth - width / 2)
            y = Math.round(normY * canvasHeight - height / 2)
        }
    }

    onNormXChanged: updatePositionFromNorm()
    onNormYChanged: updatePositionFromNorm()
    onCanvasWidthChanged: updatePositionFromNorm()
    onCanvasHeightChanged: updatePositionFromNorm()
    onWidgetScaleChanged: updatePositionFromNorm()
    onPreviewScaleChanged: updatePositionFromNorm()
    onWidthChanged: updatePositionFromNorm()
    onHeightChanged: updatePositionFromNorm()

    Component.onCompleted: updatePositionFromNorm()

    // Hover & Active Selection / Drag Bounding Ring
    Rectangle {
        id: selectionRing
        anchors.fill: parent
        anchors.margins: -4
        radius: 12
        visible: root.interactive && (root.isSelected || root.isDragging || root.isResizing || dragArea.containsMouse)
        color: root.isDragging
            ? Theme.alpha(Theme.accent, 0.12)
            : (root.isSelected ? Theme.alpha(Theme.accent, 0.05) : "transparent")
        border.width: (root.isSelected || root.isDragging || root.isResizing) ? 1.5 : (dragArea.containsMouse ? 1 : 0)
        border.color: (root.isSelected || root.isDragging || root.isResizing)
            ? Theme.accent
            : Theme.alpha(Theme.accent, 0.45)
        Behavior on border.width { NumberAnimation { duration: 90 } }
        Behavior on color { ColorAnimation { duration: 110 } }

        // Top-left precision corner handle
        Rectangle {
            width: 4; height: 4; radius: 2
            x: -2; y: -2
            color: Theme.accent
            visible: root.isSelected || root.isDragging || root.isResizing
        }
        // Top-right precision corner handle
        Rectangle {
            width: 4; height: 4; radius: 2
            x: parent.width - 2; y: -2
            color: Theme.accent
            visible: root.isSelected || root.isDragging || root.isResizing
        }
        // Bottom-left precision corner handle
        Rectangle {
            width: 4; height: 4; radius: 2
            x: -2; y: parent.height - 2
            color: Theme.accent
            visible: root.isSelected || root.isDragging || root.isResizing
        }
    }

    // Top Coordinate & Scale Pill Badge (Only shows while actively dragging or resizing)
    Rectangle {
        anchors.bottom: parent.top
        anchors.bottomMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        height: 22
        width: dragTagRow.implicitWidth + 18
        radius: 11
        color: Theme.alpha(Theme.surface, 0.95)
        border.width: 1
        border.color: Theme.accent
        visible: root.interactive && (root.isDragging || root.isResizing)
        z: 200

        Row {
            id: dragTagRow
            anchors.centerIn: parent
            spacing: 6

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                color: Theme.foreground
                font.family: "Outfit"
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }

            Rectangle {
                width: 1; height: 10
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.alpha(Theme.accent, 0.35)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(((root.x + root.width / 2) / Math.max(1, root.canvasWidth)) * 100) + "%, "
                    + Math.round(((root.y + root.height / 2) / Math.max(1, root.canvasHeight)) * 100) + "%"
                color: Theme.accent
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 9
                font.weight: Font.Bold
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "• " + root.widgetScale.toFixed(2) + "x"
                color: Theme.alpha(Theme.foreground, 0.70)
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 9
            }
        }
    }

    // Scaled Content Wrapper
    Item {
        id: contentWrapper
        scale: root.effectiveScale
        transformOrigin: Item.TopLeft
        x: contentWrapper.childrenRect.x < 0 ? -contentWrapper.childrenRect.x * root.effectiveScale : 0
        y: contentWrapper.childrenRect.y < 0 ? -contentWrapper.childrenRect.y * root.effectiveScale : 0
    }

    // Drag Mouse Area
    MouseArea {
        id: dragArea
        anchors.fill: parent
        hoverEnabled: root.interactive
        enabled: root.interactive
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        drag.target: root
        drag.axis: Drag.XAndYAxis
        drag.minimumX: -root.canvasWidth * 0.85
        drag.maximumX: root.canvasWidth * 1.85
        drag.minimumY: -root.canvasHeight * 0.85
        drag.maximumY: root.canvasHeight * 1.85

        onPressed: {
            root.widgetSelected(root.moduleKey)
        }

        onReleased: {
            var rawCenterX = root.x + root.width / 2
            var rawCenterY = root.y + root.height / 2

            // Magnetic snap to center X (within 3%)
            if (Math.abs(rawCenterX - root.canvasWidth / 2) < root.canvasWidth * 0.03) {
                rawCenterX = root.canvasWidth / 2
                root.x = Math.round(rawCenterX - root.width / 2)
            } else if (root.moduleKey !== "user_avatar" && typeof window !== "undefined" && window && window.config && window.config.positions && window.config.positions.user_avatar && window.config.positions.user_avatar.x !== undefined) {
                var avNormX = window.config.positions.user_avatar.x
                var avPixelX = avNormX * root.canvasWidth
                if (Math.abs(rawCenterX - avPixelX) < root.canvasWidth * 0.03) {
                    rawCenterX = avPixelX
                    root.x = Math.round(rawCenterX - root.width / 2)
                }
            }
            // Magnetic snap to center Y (within 3%)
            if (Math.abs(rawCenterY - root.canvasHeight / 2) < root.canvasHeight * 0.03) {
                rawCenterY = root.canvasHeight / 2
                root.y = Math.round(rawCenterY - root.height / 2)
            }

            var calcNormX = Number((rawCenterX / Math.max(1, root.canvasWidth)).toFixed(4))
            var calcNormY = Number((rawCenterY / Math.max(1, root.canvasHeight)).toFixed(4))

            root.positionDropped(calcNormX, calcNormY)
        }
    }

    // Bottom-Right Corner Resize Handle
    Rectangle {
        id: resizeHandle
        width: 14
        height: 14
        radius: 7
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: -5
        visible: root.interactive && (root.isSelected || dragArea.containsMouse || root.isResizing)
        color: resizeMouse.containsMouse || root.isResizing ? Theme.accent : Theme.alpha(Theme.surface, 0.95)
        border.width: 1.5
        border.color: Theme.accent
        z: 300
        scale: resizeMouse.containsMouse || root.isResizing ? 1.25 : 1.0
        Behavior on scale { NumberAnimation { duration: 120 } }

        Rectangle {
            anchors.centerIn: parent
            width: 4
            height: 4
            radius: 2
            color: resizeMouse.containsMouse || root.isResizing ? Theme.on_primary : Theme.accent
        }

        MouseArea {
            id: resizeMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.SizeFDiagCursor

            property real startWindowX: 0
            property real startWindowY: 0
            property real startScale: 1.0

            onPressed: function(mouse) {
                root.widgetSelected(root.moduleKey)
                var pt = resizeMouse.mapToItem(null, mouse.x, mouse.y)
                startWindowX = pt.x
                startWindowY = pt.y
                startScale = root.widgetScale
            }

            onPositionChanged: function(mouse) {
                if (pressed) {
                    var pt = resizeMouse.mapToItem(null, mouse.x, mouse.y)
                    var delta = (pt.x - startWindowX + pt.y - startWindowY) / (120.0 * Math.max(0.2, root.previewScale))
                    var newS = Math.max(0.55, Math.min(2.20, startScale + delta))
                    root.widgetScale = Math.round(newS * 20) / 20.0
                    root.scaleModified(root.widgetScale)
                }
            }
        }
    }

    Item {
        id: resizeProxy
    }
}
