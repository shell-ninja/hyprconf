import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import "."

Item {
    id: root

    property var bar: null
    property var notifItem: null
    property bool shown: false
    property var queue: []

    readonly property int totalDuration: 4500
    property int remainingTime: totalDuration
    property bool isPaused: hoverHandler.hovered

    readonly property bool hasFrame: (typeof bar !== "undefined" && bar && bar.hasScreenFrame)
    readonly property int frameThickness: hasFrame ? bar.frameThickness : 0
    readonly property int frameCornerRadius: hasFrame ? bar.frameCornerRadius : 0
    readonly property int rightOverlap: (hasFrame && typeof bar !== "undefined" && bar && bar.barOpacity >= 0.99) ? 1 : 0

    // Smooth rounded fillets where the notification attaches to the vertical frame (matching tooltips)
    readonly property int fT: hasFrame ? 12 : 0
    readonly property int fB: hasFrame ? 12 : 0
    readonly property int r: 16

    readonly property int bodyWidth: (root.notifItem && root.notifItem.body && (root.notifItem.body.indexOf("╭") >= 0 || root.notifItem.body.indexOf("┌") >= 0)) ? 430 : 340
    readonly property int bodyHeight: mainCol.implicitHeight + 24

    // Geometry: Positioned at the bottom-right, strictly bounded by the frame area
    readonly property int bottomMargin: hasFrame ? (frameThickness + frameCornerRadius + 8 - fB) : 16
    anchors.bottom: parent ? parent.bottom : undefined
    anchors.bottomMargin: bottomMargin

    width: bodyWidth
    implicitHeight: bodyHeight + fT + fB
    height: implicitHeight
    z: 100

    // Positioned flush with the inner edge of the right frame (bounding box stays resting width for Region mask)
    x: parent ? (hasFrame ? (parent.width - frameThickness - width) : (parent.width - width - 16)) : 0
    clip: false

    property real openFraction: 0.0
    property real fadeOpacity: 0.0
    readonly property real revealW: Math.max(0, (bodyWidth + rightOverlap) * openFraction)

    visible: hasFrame ? (revealW > 0.5 || fadeOpacity > 0.005) : (fadeOpacity > 0.005)

    states: [
        State {
            name: "open"
            when: root.shown
            PropertyChanges {
                target: root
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
                    target: root
                    property: "openFraction"
                    spring: 5.8
                    damping: 0.27
                    epsilon: 0.003
                }
                NumberAnimation {
                    target: root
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
                    target: root
                    property: "openFraction"
                    duration: 155
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                }
                NumberAnimation {
                    target: root
                    property: "fadeOpacity"
                    duration: 140
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                }
            }
        }
    ]

    function show(item) {
        if (!item) return
        if (shown) {
            var q = queue.slice()
            if (q.length < 10) {
                q.push(item)
                queue = q
            }
            return
        }
        queueTimer.stop()
        notifItem = item
        remainingTime = totalDuration
        shown = true
        tickTimer.restart()
    }

    Timer {
        id: queueTimer
        interval: 220
        repeat: false
        onTriggered: {
            if (!root.shown && root.queue.length > 0) {
                var q = root.queue.slice()
                var next = q.shift()
                root.queue = q
                root.show(next)
            }
        }
    }

    function dismiss() {
        shown = false
        tickTimer.stop()
        if (notifItem && notifItem.rawNotif && typeof notifItem.rawNotif.dismiss === "function") {
            try { notifItem.rawNotif.dismiss() } catch(e) {}
        }
        if (queue.length > 0) queueTimer.restart()
    }

    function invokeDefault() {
        if (notifItem && notifItem.rawNotif) {
            try {
                if (notifItem.rawNotif.actions) {
                    for (var i = 0; i < notifItem.rawNotif.actions.length; i++) {
                        var a = notifItem.rawNotif.actions[i]
                        if (a && a.identifier === "default" && typeof a.invoke === "function") {
                            a.invoke()
                            break
                        }
                    }
                }
            } catch(e) {}
        }
        dismiss()
    }

    Timer {
        id: tickTimer
        interval: 100
        repeat: true
        running: root.shown && !root.isPaused
        onTriggered: {
            root.remainingTime -= 100
            if (root.remainingTime <= 0) {
                root.dismiss()
            }
        }
    }

    HoverHandler {
        id: hoverHandler
    }

    // Clip strictly at the right screen frame boundary while giving dynamic left headroom for spring bounce
    Item {
        id: frameBoundaryClip
        readonly property int leftHeadroom: Math.max(96, Math.round(root.bodyWidth * 0.30))
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.rightMargin: root.hasFrame ? -root.rightOverlap : -32
        width: root.width + (root.hasFrame ? (leftHeadroom + root.rightOverlap) : (leftHeadroom + 32))
        clip: root.hasFrame

        // Floating card wrapper handles Caelestia spring pop in Islands mode
        Item {
            id: cardSurface
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.rightMargin: root.hasFrame ? 0 : 32
            width: root.bodyWidth + (root.hasFrame ? root.rightOverlap : 0)

            opacity: root.hasFrame ? 1.0 : root.fadeOpacity
            transform: [
                Translate { x: root.hasFrame ? 0 : (24 * (1.0 - root.openFraction)) },
                Scale {
                    origin.x: cardSurface.width
                    origin.y: cardSurface.height / 2
                    xScale: root.hasFrame ? 1.0 : (0.84 + 0.16 * root.openFraction)
                    yScale: root.hasFrame ? 1.0 : (0.84 + 0.16 * root.openFraction)
                }
            ]

            // 1. Attached Monolithic Glass Background with Inverted Rounded Fillets (Screen Frame mode)
            //    Grows leftward out of the right frame seam so fillets remain welded cleanly throughout spring bounce.
            Shape {
                id: attachedBg
                visible: root.hasFrame && width > 2
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                width: root.revealW
                antialiasing: true
                preferredRendererType: Shape.CurveRenderer

                readonly property real w: width
                readonly property int h: root.height
                readonly property real effFT: Math.min(root.fT, w * 0.45)
                readonly property real effFB: Math.min(root.fB, w * 0.45)
                readonly property real effR: Math.min(root.r, w * 0.48, root.bodyHeight * 0.48)
                readonly property int fT: root.fT
                readonly property int bodyHeight: root.bodyHeight
                readonly property color surfaceFill: (typeof bar !== "undefined" && bar) ? Theme.alpha(Theme.background, bar.barOpacity) : Theme.alpha(Theme.background, 0.90)

                // Monolithic Fill (welded flush on right against the frame)
                ShapePath {
                    fillColor: attachedBg.surfaceFill
                    strokeColor: "transparent"
                    strokeWidth: 0

                    startX: attachedBg.w
                    startY: attachedBg.fT - attachedBg.effFT

                    // Top fillet curving from the vertical right frame into the top edge
                    PathArc {
                        x: attachedBg.w - attachedBg.effFT
                        y: attachedBg.fT
                        radiusX: Math.max(1, attachedBg.effFT)
                        radiusY: Math.max(1, attachedBg.effFT)
                        direction: PathArc.Clockwise
                    }

                    // Top horizontal line of card body
                    PathLine {
                        x: attachedBg.effR
                        y: attachedBg.fT
                    }

                    // Top-left rounded corner
                    PathArc {
                        x: 0
                        y: attachedBg.fT + attachedBg.effR
                        radiusX: Math.max(1, attachedBg.effR)
                        radiusY: Math.max(1, attachedBg.effR)
                        direction: PathArc.Counterclockwise
                    }

                    // Left vertical edge of card body
                    PathLine {
                        x: 0
                        y: Math.max(attachedBg.fT + attachedBg.effR, attachedBg.fT + attachedBg.bodyHeight - attachedBg.effR)
                    }

                    // Bottom-left rounded corner
                    PathArc {
                        x: attachedBg.effR
                        y: attachedBg.fT + attachedBg.bodyHeight
                        radiusX: Math.max(1, attachedBg.effR)
                        radiusY: Math.max(1, attachedBg.effR)
                        direction: PathArc.Counterclockwise
                    }

                    // Bottom horizontal line of card body
                    PathLine {
                        x: attachedBg.w - attachedBg.effFB
                        y: attachedBg.fT + attachedBg.bodyHeight
                    }

                    // Bottom fillet curving from the bottom edge into the vertical right frame
                    PathArc {
                        x: attachedBg.w
                        y: attachedBg.fT + attachedBg.bodyHeight + attachedBg.effFB
                        radiusX: Math.max(1, attachedBg.effFB)
                        radiusY: Math.max(1, attachedBg.effFB)
                        direction: PathArc.Clockwise
                    }

                    // Close along the right frame seam
                    PathLine {
                        x: attachedBg.w
                        y: attachedBg.fT - attachedBg.effFT
                    }
                }
            }

            // 2. Floating Glass Card Background (Islands mode)
            Rectangle {
                id: floatingBg
                visible: !root.hasFrame
                anchors.fill: parent
                radius: 16
                color: (typeof bar !== "undefined" && bar) ? Theme.alpha(Theme.background, bar.barOpacity) : Theme.alpha(Theme.background, 0.90)
                border.width: 1
                border.color: hoverHandler.hovered ? Theme.alpha(Theme.accent, 0.45) : Theme.alpha(Theme.accent, 0.28)
            }

            // Clip inner content horizontally to the emerging attached shape width
            Item {
                id: contentClip
                anchors.top: parent.top
                anchors.topMargin: root.fT
                anchors.right: parent.right
                height: root.bodyHeight
                width: root.hasFrame ? root.revealW : parent.width
                clip: root.hasFrame

                // Card Content Container
                Item {
                    id: contentHolder
                    anchors.right: parent.right
                    anchors.rightMargin: root.hasFrame ? root.rightOverlap : 0
                    anchors.top: parent.top
                    width: root.bodyWidth
                    height: root.bodyHeight
                    opacity: root.hasFrame ? root.fadeOpacity : 1.0
                    scale: root.hasFrame ? (0.88 + 0.12 * root.openFraction) : 1.0
                    transformOrigin: Item.Right
                    transform: Translate {
                        x: root.hasFrame ? (18 * (1.0 - root.openFraction)) : 0
                    }

            // Glass highlight line at top (floating mode only, matching Bar.qml)
            Rectangle {
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.80
                height: 1
                color: Theme.alpha(Theme.foreground, 0.12)
                visible: !root.hasFrame
            }

            // Inner Click Area for opening
            MouseArea {
                anchors.fill: parent
                anchors.bottomMargin: 8
                cursorShape: Qt.PointingHandCursor
                onClicked: root.invokeDefault()
            }

            ColumnLayout {
                id: mainCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 14
                anchors.rightMargin: root.hasFrame ? 16 : 14
                spacing: 8

                // Top Header: App Icon, App Name, Time, Dismiss Button
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    // App Icon
                    Rectangle {
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        radius: 6
                        color: Theme.alpha(Theme.accent, 0.16)
                        border.width: 1
                        border.color: Theme.alpha(Theme.accent, 0.28)

                        Image {
                            id: appIconImg
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: (root.notifItem && root.notifItem.appIcon)
                                    ? ((root.notifItem.appIcon.indexOf("/") === 0 || root.notifItem.appIcon.indexOf("file://") === 0)
                                        ? root.notifItem.appIcon
                                        : Quickshell.iconPath(root.notifItem.appIcon, true))
                                    : ""
                            sourceSize: Qt.size(32, 32)
                            visible: status === Image.Ready
                        }

                        SvgIcon {
                            anchors.centerIn: parent
                            size: 14
                            name: "bell"
                            color: Theme.accent
                            visible: appIconImg.status !== Image.Ready
                        }
                    }

                    // App Name
                    Text {
                        text: root.notifItem ? (root.notifItem.appName || "Notification") : "Notification"
                        font.family: "Outfit"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: Theme.alpha(Theme.foreground, 0.85)
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    // Time
                    Text {
                        text: root.notifItem ? (root.notifItem.time || "Just now") : "Just now"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        color: Theme.alpha(Theme.foreground, 0.45)
                    }

                    // Dismiss Button (×)
                    Rectangle {
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20
                        radius: 10
                        color: closeHover.hovered ? Theme.alpha(Theme.error, 0.20) : "transparent"

                        SvgIcon {
                            anchors.centerIn: parent
                            size: 11
                            name: "x"
                            color: closeHover.hovered ? Theme.error : Theme.alpha(Theme.foreground, 0.50)
                        }

                        HoverHandler { id: closeHover }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.dismiss()
                        }
                    }
                }

                // Summary Title
                Text {
                    Layout.fillWidth: true
                    text: root.notifItem ? (root.notifItem.summary || "") : ""
                    font.family: "Outfit"
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: Theme.foreground
                    elide: Text.ElideRight
                    visible: text.length > 0
                }

                // Body Text
                Text {
                    readonly property bool isMonoBox: text.indexOf("╭") >= 0 || text.indexOf("┌") >= 0 || text.indexOf("│") >= 0
                    Layout.fillWidth: true
                    text: root.notifItem ? (root.notifItem.body || "") : ""
                    font.family: isMonoBox ? "JetBrainsMono Nerd Font, monospace" : "Outfit"
                    font.pixelSize: isMonoBox ? 10 : 11
                    color: Theme.alpha(Theme.foreground, 0.85)
                    wrapMode: isMonoBox ? Text.NoWrap : Text.Wrap
                    maximumLineCount: isMonoBox ? 16 : 4
                    elide: Text.ElideRight
                    lineHeight: isMonoBox ? 1.05 : 1.2
                    visible: text.length > 0
                }

                // Action Buttons (if notification provided actions)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: actionRepeater.count > 0

                    Repeater {
                        id: actionRepeater
                        model: (root.notifItem && root.notifItem.rawNotif && root.notifItem.rawNotif.actions)
                               ? root.notifItem.rawNotif.actions.filter(function(a) { return a.identifier !== "default" })
                               : []

                        Rectangle {
                            required property var modelData
                            required property int index
                            readonly property bool isPrimary: index === 0
                            Layout.preferredHeight: 24
                            Layout.preferredWidth: Math.max(64, btnText.implicitWidth + 16)
                            radius: 12
                            color: isPrimary
                                ? (btnHover.hovered ? Theme.accent : Theme.primary)
                                : (btnHover.hovered ? Theme.alpha(Theme.primary, 0.24) : Theme.alpha(Theme.surface, 0.80))
                            border.width: isPrimary ? 0 : 1
                            border.color: isPrimary ? "transparent" : Theme.alpha(Theme.primary, btnHover.hovered ? 0.65 : 0.35)

                            HoverHandler { id: btnHover }

                            Text {
                                id: btnText
                                anchors.centerIn: parent
                                text: modelData.text || modelData.identifier
                                font.family: "Outfit"
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                color: parent.isPrimary ? Theme.on_primary : Theme.foreground
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    try { modelData.invoke() } catch(e) {}
                                    root.dismiss()
                                }
                            }
                        }
                    }
                }
            }

                // Bottom Animated Countdown Progress Line
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    anchors.left: parent.left
                    anchors.leftMargin: root.hasFrame ? 14 : 12
                    height: 2
                    width: (parent.width - (root.hasFrame ? 26 : 24)) * Math.max(0.0, Math.min(1.0, root.remainingTime / root.totalDuration))
                    color: Theme.accent
                    radius: 1

                    Behavior on width {
                        NumberAnimation { duration: 100; easing.type: Easing.Linear }
                    }
                }
                }
            }
        }
    }
}
