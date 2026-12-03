import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "."

// Attached / floating bar hover tooltip with Caelestia Shell spring drop animation.
Item {
    id: tip

    property bool shown: false
    property var anchorItem: parent
    property var targetItem: anchorItem
    property int bodyWidth: Math.max(160, Math.min(280, tipContentCol.implicitWidth + paddingX * 2))
    property int paddingX: 10
    property int paddingY: 8
    property int bottomRadius: 12
    property int fillet: 10
    property color surface: (typeof bar !== "undefined" && bar)
                            ? Theme.alpha(Theme.background, bar.barOpacity)
                            : Theme.alpha(Theme.background, 0.90)
    readonly property bool isGlass: (typeof bar !== "undefined" && bar && (bar.hasScreenFrame || bar.capsuleStyle === "glass"))
    readonly property int fL: isGlass ? fillet : 0
    readonly property int fR: isGlass ? fillet : 0
    readonly property int topOverlap: 1

    default property alias content: tipContentCol.data

    readonly property int fullHeight: tipContentCol.implicitHeight + paddingY * 2 + (isGlass ? topOverlap : 0)
    property real openFraction: 0.0
    property real fadeOpacity: 0.0
    property real cachedBodyX: 0
    readonly property bool hovered: tipHover.hovered

    HoverHandler { id: tipHover }

    states: [
        State {
            name: "open"
            when: tip.shown
            PropertyChanges {
                target: tip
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
                    target: tip
                    property: "openFraction"
                    spring: 6.0
                    damping: 0.26
                    epsilon: 0.003
                }
                NumberAnimation {
                    target: tip
                    property: "fadeOpacity"
                    duration: 160
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                }
            }
        },
        Transition {
            to: ""
            ParallelAnimation {
                NumberAnimation {
                    target: tip
                    property: "openFraction"
                    duration: 150
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                }
                NumberAnimation {
                    target: tip
                    property: "fadeOpacity"
                    duration: 135
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                }
            }
        }
    ]

    function updatePosition() {
        if (!anchorItem) return
        var refItem = targetItem || anchorItem
        var idealBodyX = 0
        try {
            var centerInAnchor = refItem.mapToItem(anchorItem, refItem.width / 2, 0).x
            idealBodyX = centerInAnchor - bodyWidth / 2
            var anchorScreenX = anchorItem.mapToItem(null, 0, 0).x
            var minScreenX = (typeof bar !== "undefined" && bar && bar.hasScreenFrame) ? (bar.frameThickness + 4) : 8
            var maxScreenX = (typeof bar !== "undefined" && bar && bar.hasScreenFrame && bar.width > 0)
                             ? (bar.width - bar.frameThickness - 4)
                             : ((typeof bar !== "undefined" && bar && bar.width > 0) ? (bar.width - 8) : 1912)
            cachedBodyX = Math.max(minScreenX - anchorScreenX, Math.min(maxScreenX - bodyWidth - anchorScreenX, idealBodyX))
        } catch(e) {
            cachedBodyX = idealBodyX
        }
    }

    onShownChanged: {
        if (shown) updatePosition()
    }
    onTargetItemChanged: {
        if (shown) updatePosition()
    }
    onBodyWidthChanged: {
        if (shown) updatePosition()
    }

    readonly property real revealHeight: Math.max(0, fullHeight * openFraction)

    z: 999
    x: cachedBodyX - fL
    y: isGlass
       ? ((typeof bar !== "undefined" && bar && anchorItem) ? Math.round((bar.barH + anchorItem.height) / 2 - topOverlap) : ((parent ? parent.height : 36) - topOverlap))
       : ((anchorItem ? anchorItem.height : (parent ? parent.height : 36)) + 6)
    width: bodyWidth + fL + fR
    height: isGlass ? revealHeight : fullHeight
    opacity: isGlass ? (revealHeight > 0.5 ? 1.0 : 0.0) : fadeOpacity
    visible: isGlass ? (revealHeight > 0.5) : (fadeOpacity > 0.005)
    clip: isGlass

    transform: [
        Translate { y: tip.isGlass ? 0 : (-14 * (1.0 - tip.openFraction)) },
        Scale {
            origin.x: tip.width / 2
            origin.y: 0
            xScale: tip.isGlass ? 1.0 : (0.82 + 0.18 * tip.openFraction)
            yScale: tip.isGlass ? 1.0 : (0.82 + 0.18 * tip.openFraction)
        }
    ]

    // 1. Glass / Screen Frame Monolithic Attached Shape
    Shape {
        id: attachedShape
        anchors.fill: parent
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        visible: tip.isGlass && height > 1

        readonly property int fL: tip.fL
        readonly property int fR: tip.fR
        readonly property int br: tip.bottomRadius
        readonly property int w: tip.bodyWidth
        readonly property real h: tip.height
        readonly property real effFL: Math.min(fL, h * 0.48)
        readonly property real effFR: Math.min(fR, h * 0.48)
        readonly property real effBr: Math.min(br, h * 0.48)

        ShapePath {
            fillColor: tip.surface
            strokeColor: "transparent"
            strokeWidth: 0

            startX: 0
            startY: 0

            PathArc {
                x: attachedShape.fL
                y: attachedShape.effFL
                radiusX: Math.max(1, attachedShape.effFL)
                radiusY: Math.max(1, attachedShape.effFL)
                direction: PathArc.Clockwise
            }
            PathLine { x: attachedShape.fL; y: Math.max(attachedShape.effFL, attachedShape.h - attachedShape.effBr) }
            PathArc {
                x: attachedShape.fL + attachedShape.effBr
                y: attachedShape.h
                radiusX: Math.max(1, attachedShape.effBr)
                radiusY: Math.max(1, attachedShape.effBr)
                direction: PathArc.Counterclockwise
            }
            PathLine { x: attachedShape.fL + attachedShape.w - attachedShape.effBr; y: attachedShape.h }
            PathArc {
                x: attachedShape.fL + attachedShape.w
                y: Math.max(attachedShape.effFL, attachedShape.h - attachedShape.effBr)
                radiusX: Math.max(1, attachedShape.effBr)
                radiusY: Math.max(1, attachedShape.effBr)
                direction: PathArc.Counterclockwise
            }
            PathLine { x: attachedShape.fL + attachedShape.w; y: attachedShape.effFR }
            PathArc {
                x: attachedShape.fL + attachedShape.w + attachedShape.fR
                y: 0
                radiusX: Math.max(1, attachedShape.effFR)
                radiusY: Math.max(1, attachedShape.effFR)
                direction: PathArc.Clockwise
            }
            PathLine { x: 0; y: 0 }
        }
    }

    // 2. Floating Card Background (Islands style)
    Rectangle {
        anchors.fill: parent
        visible: !tip.isGlass
        radius: tip.bottomRadius
        color: tip.surface
        border.width: 0
        border.color: "transparent"
    }

    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: 1
        x: tip.fL + 12
        width: tip.bodyWidth - 24
        height: 1
        color: Theme.alpha(Theme.foreground, 0.12)
        visible: !tip.isGlass
    }

    ColumnLayout {
        id: tipContentCol
        x: tip.fL + tip.paddingX
        y: (tip.isGlass ? tip.topOverlap : 0) + tip.paddingY
        width: tip.bodyWidth - tip.paddingX * 2
        spacing: 6
        opacity: tip.fadeOpacity
        scale: tip.isGlass ? (0.86 + 0.14 * tip.openFraction) : 1.0
        transformOrigin: Item.Top
        transform: Translate {
            y: tip.isGlass ? (-10 * (1.0 - tip.openFraction)) : 0
        }
    }
}
