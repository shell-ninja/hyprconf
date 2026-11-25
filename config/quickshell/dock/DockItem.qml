import QtQuick
import QtQuick.Layouts
import Quickshell
import "."

Item {
    id: dockItemRoot

    property var itemData: null
    property int itemIndex: 0
    property int pinnedCount: 0
    property string dockPosition: "bottom" // "bottom" | "top" | "left" | "right"
    property real iconSize: 48
    property string hoverEffect: "zoom"    // "zoom" | "lift" | "glow" | "subtle" | "none"
    property bool showTooltips: true
    property bool showIndicators: true
    property real pointerAxisPos: -1
    property bool pointerActive: false
    property real containerOrigin: 0

    readonly property bool isHorizDock: dockPosition === "bottom" || dockPosition === "top"
    readonly property real itemAxisCenter: containerOrigin + (isHorizDock ? (x + width * 0.5) : (y + height * 0.5))
    readonly property real parabolicProximity: {
        if (hoverEffect !== "zoom" || isDragging || !pointerActive || pointerAxisPos < 0) return 0.0
        var reach = iconSize * 2.25
        var dist = Math.abs(pointerAxisPos - itemAxisCenter)
        if (dist >= reach) return 0.0
        var norm = 1.0 - (dist / reach) * (dist / reach)
        return norm * norm
    }

    width: iconSize + 16
    height: iconSize + 16
    z: isDragging ? 100 : (isHovered ? 30 : (parabolicProximity > 0.05 ? 10 : 1))

    readonly property bool isPinned: itemData ? !!itemData.isPinned : false
    readonly property bool isHovered: itemMouse.containsMouse
    readonly property bool isRunning: itemData ? !!itemData.isRunning : false
    readonly property bool isActive: itemData ? !!itemData.isActive : false
    readonly property int windowCount: itemData ? (itemData.windowCount || 0) : 0

    property bool isDragging: false
    property real dragDelta: 0

    signal itemClicked()
    signal itemRightClicked(Item visualItem)
    signal hoverStateChanged(bool hovered)
    signal reorderPinned(int fromIndex, int toIndex)
    signal requestTooltip(var itemData, Item visualItem, int winCount)
    signal hideTooltip()

    onIsHoveredChanged: {
        dockItemRoot.hoverStateChanged(isHovered)
    }

    // Default fallback icon
    readonly property string defaultSvg: "data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='%23" + Theme.accent.toString().replace('#', '') + "' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'><rect x='3' y='3' width='18' height='18' rx='4'/><path d='m9 10 2 2 4-4'/></svg>"

    // ── GLOW BACKDROP EFFECT ────────────────────────────────────────────────
    Rectangle {
        id: glowAura
        anchors.centerIn: iconContainer
        width: iconSize * 1.24
        height: iconSize * 1.24
        radius: iconSize * 0.34
        color: Theme.alpha(Theme.accent, 0.20)
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.38)
        opacity: (dockItemRoot.isHovered && !dockItemRoot.isDragging && (hoverEffect === "glow" || hoverEffect === "zoom")) ? 1.0 : 0.0
        scale: dockItemRoot.isHovered ? 1.04 : 0.72
        visible: hoverEffect === "glow" || hoverEffect === "zoom"

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
    }

    // ── ICON CONTAINER & ANIMATIONS ─────────────────────────────────────────
    Item {
        id: iconContainer
        anchors.centerIn: parent
        width: iconSize
        height: iconSize

        // Transformations based on hoverEffect, parabolic neighbor wave & dragging/press
        scale: {
            if (dockItemRoot.isDragging) return 1.18
            if (itemMouse.pressed) return 0.92
            if (hoverEffect === "zoom") {
                var p = dockItemRoot.isHovered ? 1.0 : dockItemRoot.parabolicProximity
                return 1.0 + 0.30 * p
            }
            if (!dockItemRoot.isHovered) return 1.0
            if (hoverEffect === "subtle") return 1.10
            return 1.0
        }

        transform: [
            Translate {
                id: liftTranslate
                x: {
                    if (dockItemRoot.isDragging) return 0
                    var shift = 0
                    if (hoverEffect === "zoom") {
                        shift = 7.0 * (dockItemRoot.isHovered ? 1.0 : dockItemRoot.parabolicProximity)
                    } else if (dockItemRoot.isHovered && hoverEffect === "lift") {
                        shift = 8.0
                    }
                    if (shift <= 0) return 0
                    if (dockPosition === "left") return shift
                    if (dockPosition === "right") return -shift
                    return 0
                }
                y: {
                    if (dockItemRoot.isDragging) return 0
                    var shift = 0
                    if (hoverEffect === "zoom") {
                        shift = 7.0 * (dockItemRoot.isHovered ? 1.0 : dockItemRoot.parabolicProximity)
                    } else if (dockItemRoot.isHovered && hoverEffect === "lift") {
                        shift = 8.0
                    }
                    if (shift <= 0) return 0
                    if (dockPosition === "bottom") return -shift
                    if (dockPosition === "top") return shift
                    return 0
                }

                Behavior on x { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
            },
            Translate {
                id: dragTranslate
                x: (dockPosition === "bottom" || dockPosition === "top") ? dockItemRoot.dragDelta : 0
                y: (dockPosition === "left" || dockPosition === "right") ? dockItemRoot.dragDelta : 0
            }
        ]

        Behavior on scale {
            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
        }

        // The Application Icon Image
        Image {
            id: appImg
            anchors.fill: parent
            source: (itemData && itemData.icon_path) ? itemData.icon_path : ""
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            asynchronous: true
            visible: status === Image.Ready
        }

        Image {
            anchors.fill: parent
            source: dockItemRoot.defaultSvg
            fillMode: Image.PreserveAspectFit
            smooth: true
            visible: appImg.status !== Image.Ready
        }
    }

    // ── RUNNING / ACTIVE WINDOW INDICATOR (UNIFIED MULTI-INSTANCE DOTS) ─────
    Grid {
        id: indicatorContainer
        visible: showIndicators && isRunning && !isDragging
        readonly property bool isHoriz: dockPosition === "bottom" || dockPosition === "top"
        columns: isHoriz ? 4 : 1
        spacing: 3

        anchors.horizontalCenter: isHoriz ? parent.horizontalCenter : undefined
        anchors.verticalCenter: !isHoriz ? parent.verticalCenter : undefined
        anchors.bottom: dockPosition === "bottom" ? parent.bottom : undefined
        anchors.bottomMargin: dockPosition === "bottom" ? 3 : 0
        anchors.top: dockPosition === "top" ? parent.top : undefined
        anchors.topMargin: dockPosition === "top" ? 3 : 0
        anchors.left: dockPosition === "left" ? parent.left : undefined
        anchors.leftMargin: dockPosition === "left" ? 3 : 0
        anchors.right: dockPosition === "right" ? parent.right : undefined
        anchors.rightMargin: dockPosition === "right" ? 3 : 0

        Repeater {
            model: Math.min(3, Math.max(1, dockItemRoot.windowCount))

            delegate: Rectangle {
                required property int index
                readonly property bool isPrimaryDot: index === 0
                readonly property bool isHorizDot: indicatorContainer.isHoriz
                width: isHorizDot ? ((isPrimaryDot && dockItemRoot.isActive) ? 16 : 5) : 4
                height: !isHorizDot ? ((isPrimaryDot && dockItemRoot.isActive) ? 16 : 5) : 4
                radius: 2
                color: isPrimaryDot
                    ? (dockItemRoot.isActive ? Theme.accent : Theme.alpha(Theme.foreground, 0.78))
                    : (dockItemRoot.isActive ? Theme.tertiary : Theme.alpha(Theme.foreground, 0.45))

                // Soft luminous halo behind active app indicator pill
                Rectangle {
                    visible: isPrimaryDot && dockItemRoot.isActive
                    anchors.centerIn: parent
                    width: parent.width + 6
                    height: parent.height + 4
                    radius: height / 2
                    color: Theme.alpha(Theme.accent, 0.28)
                    z: -1
                }

                Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: 180 } }
            }
        }
    }

    // ── INTERACTION MOUSE AREA WITH DRAG TO PLACE SUPPORT ───────────────────
    MouseArea {
        id: itemMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: dockItemRoot.isDragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        property real startX: 0
        property real startY: 0
        property bool dragActive: false
        property bool wasDragged: false

        onContainsMouseChanged: {
            if (containsMouse && showTooltips && !dockItemRoot.isDragging && dockItemRoot.itemData && dockItemRoot.itemData.name) {
                dockItemRoot.requestTooltip(dockItemRoot.itemData, dockItemRoot, dockItemRoot.windowCount)
            } else {
                dockItemRoot.hideTooltip()
            }
        }

        onPressed: (mouse) => {
            dockItemRoot.hideTooltip()
            wasDragged = false
            dragActive = false
            if (mouse.button === Qt.LeftButton && dockItemRoot.isPinned) {
                startX = mouse.x
                startY = mouse.y
            }
        }

        onPositionChanged: (mouse) => {
            if (pressed && (mouse.buttons & Qt.LeftButton) && dockItemRoot.isPinned) {
                var isHoriz = (dockPosition === "bottom" || dockPosition === "top")
                var delta = isHoriz ? (mouse.x - startX) : (mouse.y - startY)
                if (!dragActive && Math.abs(delta) > 6) {
                    dragActive = true
                    wasDragged = true
                    dockItemRoot.isDragging = true
                    dockItemRoot.hideTooltip()
                }
                if (dragActive) {
                    dockItemRoot.dragDelta = delta
                }
            }
        }

        onReleased: (mouse) => {
            if (dragActive) {
                var isHoriz = (dockPosition === "bottom" || dockPosition === "top")
                var slotSize = isHoriz ? (dockItemRoot.width + 4) : (dockItemRoot.height + 4)
                var slotShift = Math.round(dockItemRoot.dragDelta / slotSize)
                if (slotShift !== 0 && dockItemRoot.pinnedCount > 1) {
                    var newIndex = Math.max(0, Math.min(dockItemRoot.pinnedCount - 1, dockItemRoot.itemIndex + slotShift))
                    if (newIndex !== dockItemRoot.itemIndex) {
                        dockItemRoot.reorderPinned(dockItemRoot.itemIndex, newIndex)
                    }
                }
                dockItemRoot.isDragging = false
                dockItemRoot.dragDelta = 0
                dragActive = false
            }
        }

        onClicked: (mouse) => {
            dockItemRoot.hideTooltip()
            if (mouse.button === Qt.RightButton) {
                dockItemRoot.itemRightClicked(dockItemRoot)
            } else if (!wasDragged) {
                dockItemRoot.itemClicked()
            }
            wasDragged = false
        }
    }
}
