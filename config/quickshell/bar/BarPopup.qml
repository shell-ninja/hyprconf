import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "."

// Hover panel that grows out of the top bar as one continuous shape.
// Must be a direct child of the full-window frame Item (it reads parent.width).
Item {
    id: popup

    property var trigger: null            // a Pill (needs .hovered, mapToItem)
    property string align: "center"       // "left" | "center" | "right"
    property int popupWidth: 320
    property int maxContentHeight: 540
    property color surface: (typeof bar !== "undefined" && bar) ? Theme.alpha(Theme.background, bar.barOpacity) : Theme.alpha(Theme.background, 0.90)
    readonly property bool isFloating: (typeof bar !== "undefined" && bar && !bar.hasScreenFrame && bar.capsuleStyle === "islands")
    property int barHeight: (typeof bar !== "undefined" && bar) ? bar.barH : 36
    property int edge: 12
    property int bottomRadius: 18
    property int fillet: 16
    property int padding: 18
    property int duration: 400
    readonly property int topOverlap: 1   // hides the AA seam against the bar

    readonly property int minScreenX: (typeof bar !== "undefined" && bar && bar.hasScreenFrame) ? (bar.frameThickness + 4) : 8
    readonly property int maxScreenX: (typeof bar !== "undefined" && bar && bar.hasScreenFrame) ? (parent.width - bar.frameThickness - 4) : (parent.width - 8)

    // Dynamic fillet widths based on proximity to screen boundaries
    readonly property int fL: isFloating ? 0 : ((bodyX - fillet >= minScreenX) ? fillet : 0)
    readonly property int fR: isFloating ? 0 : ((bodyX + popupWidth + fillet <= maxScreenX) ? fillet : 0)

    default property alias content: contentHolder.data

    property bool hoverOpen: true
    property bool shown: false
    property bool suppressed: false
    property real bodyX: edge

    onShownChanged: {
        if (shown) {
            reposition()
            popup.forceActiveFocus()
        }
    }

    readonly property bool wantOpen: (trigger ? trigger.hovered : false) || hover.hovered
    readonly property real fullHeight: Math.min(contentHolder.implicitHeight + padding * 2 + topOverlap, maxContentHeight)
    property real openFraction: 0.0
    property real contentOpacity: 0.0
    readonly property real revealHeight: Math.max(0, fullHeight * openFraction)

    states: [
        State {
            name: "open"
            when: popup.shown
            PropertyChanges {
                target: popup
                openFraction: 1.0
                contentOpacity: 1.0
            }
        }
    ]

    transitions: [
        Transition {
            to: "open"
            ParallelAnimation {
                SpringAnimation {
                    target: popup
                    property: "openFraction"
                    spring: 5.2
                    damping: 0.27
                    epsilon: 0.003
                }
                NumberAnimation {
                    target: popup
                    property: "contentOpacity"
                    duration: 180
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                }
            }
        },
        Transition {
            to: ""
            ParallelAnimation {
                NumberAnimation {
                    target: popup
                    property: "openFraction"
                    duration: 165
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                }
                NumberAnimation {
                    target: popup
                    property: "contentOpacity"
                    duration: 135
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                }
            }
        }
    ]

    function reposition() {
        if (!parent) return
        var targetCx = parent.width / 2

        if (trigger) {
            try {
                var p = trigger.mapToItem(parent, 0, 0)
                targetCx = p.x + trigger.width / 2
            } catch(e) {
                targetCx = parent.width / 2
            }
        } else if (align === "left") {
            targetCx = minScreenX + popupWidth / 2
        } else if (align === "right") {
            targetCx = maxScreenX - popupWidth / 2
        }

        var idealBodyX = targetCx - popupWidth / 2
        bodyX = Math.max(minScreenX, Math.min(maxScreenX - popupWidth, idealBodyX))
    }

    function close() {
        shown = false
        suppressed = true
    }

    Timer {
        id: hoverIntentTimer
        interval: 180
        repeat: false
        onTriggered: {
            if (popup.hoverOpen && popup.wantOpen && !popup.suppressed) {
                popup.reposition()
                popup.shown = true
            }
        }
    }

    onWantOpenChanged: {
        if (!hoverOpen) return
        if (wantOpen) {
            closeTimer.stop()
            if (!suppressed && !shown) {
                hoverIntentTimer.restart()
            }
        } else {
            hoverIntentTimer.stop()
            suppressed = false
            closeTimer.restart()
        }
    }

    // 160ms debounce: moving between pill and panel never flickers.
    Timer {
        id: closeTimer
        interval: 160
        onTriggered: if (popup.hoverOpen && !popup.wantOpen) popup.shown = false
    }

    Shortcut {
        sequence: "Escape"
        enabled: popup.shown
        onActivated: popup.close()
    }

    x: bodyX - fL
    y: isFloating ? ((typeof bar !== "undefined" && bar) ? (bar.marginTop + bar.barH + 6) : 48) : (barHeight - topOverlap)
    z: 20
    width: popupWidth + fL + fR
    height: revealHeight
    visible: height > 0.5
    clip: true

    HoverHandler { id: hover }

    // Unified Attached Monolithic Background (Top fillets + Body in one continuous shape)
    Shape {
        id: unifiedBg
        anchors.fill: parent
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        visible: !popup.isFloating

        readonly property int fL: popup.fL
        readonly property int fR: popup.fR
        readonly property int br: popup.bottomRadius
        readonly property int w: popup.popupWidth
        readonly property int h: popup.height
        readonly property real effFL: Math.min(fL, h * 0.48)
        readonly property real effFR: Math.min(fR, h * 0.48)
        readonly property real effBr: Math.min(br, h * 0.48)

        // 1. Fill Path (Monolithic Dropdown Fill)
        ShapePath {
            fillColor: popup.surface
            strokeColor: "transparent"
            strokeWidth: 0

            startX: 0
            startY: 0

            PathArc {
                x: unifiedBg.fL
                y: unifiedBg.effFL
                radiusX: Math.max(1, unifiedBg.effFL)
                radiusY: Math.max(1, unifiedBg.effFL)
                direction: PathArc.Clockwise
            }

            PathLine {
                x: unifiedBg.fL
                y: Math.max(unifiedBg.effFL, unifiedBg.h - unifiedBg.effBr)
            }

            PathArc {
                x: unifiedBg.fL + unifiedBg.effBr
                y: unifiedBg.h
                radiusX: Math.max(1, unifiedBg.effBr)
                radiusY: Math.max(1, unifiedBg.effBr)
                direction: PathArc.Counterclockwise
            }

            PathLine {
                x: unifiedBg.fL + unifiedBg.w - unifiedBg.effBr
                y: unifiedBg.h
            }

            PathArc {
                x: unifiedBg.fL + unifiedBg.w
                y: Math.max(unifiedBg.effFL, unifiedBg.h - unifiedBg.effBr)
                radiusX: Math.max(1, unifiedBg.effBr)
                radiusY: Math.max(1, unifiedBg.effBr)
                direction: PathArc.Counterclockwise
            }

            PathLine {
                x: unifiedBg.fL + unifiedBg.w
                y: unifiedBg.effFR
            }

            PathArc {
                x: unifiedBg.fL + unifiedBg.w + unifiedBg.fR
                y: 0
                radiusX: Math.max(1, unifiedBg.effFR)
                radiusY: Math.max(1, unifiedBg.effFR)
                direction: PathArc.Clockwise
            }

            // Close across the top edge back to (0, 0)
            PathLine {
                x: 0
                y: 0
            }
        }

        // 2. Stroke Path (Borderless — clean seamless glass silhouette)
        ShapePath {
            fillColor: "transparent"
            strokeColor: "transparent"
            strokeWidth: 0

            startX: 0
            startY: 0

            PathArc {
                x: unifiedBg.fL
                y: unifiedBg.fL
                radiusX: Math.max(1, unifiedBg.fL)
                radiusY: Math.max(1, unifiedBg.fL)
                direction: PathArc.Clockwise
            }

            PathLine {
                x: unifiedBg.fL
                y: Math.max(unifiedBg.fL, unifiedBg.h - unifiedBg.br)
            }

            PathArc {
                x: unifiedBg.fL + unifiedBg.br
                y: unifiedBg.h
                radiusX: unifiedBg.br
                radiusY: unifiedBg.br
                direction: PathArc.Counterclockwise
            }

            PathLine {
                x: unifiedBg.fL + unifiedBg.w - unifiedBg.br
                y: unifiedBg.h
            }

            PathArc {
                x: unifiedBg.fL + unifiedBg.w
                y: Math.max(unifiedBg.fL, unifiedBg.h - unifiedBg.br)
                radiusX: unifiedBg.br
                radiusY: unifiedBg.br
                direction: PathArc.Counterclockwise
            }

            PathLine {
                x: unifiedBg.fL + unifiedBg.w
                y: unifiedBg.fR
            }

            PathArc {
                x: unifiedBg.fL + unifiedBg.w + unifiedBg.fR
                y: 0
                radiusX: Math.max(1, unifiedBg.fR)
                radiusY: Math.max(1, unifiedBg.fR)
                direction: PathArc.Clockwise
            }
        }
    }

    Rectangle {
        id: floatingBg
        visible: popup.isFloating
        anchors.fill: parent
        radius: 16
        color: popup.surface
        border.width: 0
        border.color: "transparent"
    }

    Item {
        id: body
        anchors.fill: parent
        clip: true

        // Inner subtle glass rim at top (floating only)
        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: popup.popupWidth * 0.75
            height: 1
            color: Theme.alpha(Theme.foreground, 0.12)
            visible: popup.isFloating
        }

        ColumnLayout {
            id: contentHolder
            x: popup.fL + popup.padding
            y: popup.topOverlap + popup.padding
            width: popup.popupWidth - popup.padding * 2
            spacing: 10

            opacity: popup.contentOpacity
            scale: 0.88 + 0.12 * popup.openFraction
            transformOrigin: Item.Top
            transform: Translate {
                y: -14 * (1.0 - popup.openFraction)
            }
        }
    }
}
