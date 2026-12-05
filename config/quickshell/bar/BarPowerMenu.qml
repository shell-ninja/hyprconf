import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import "."

Item {
    id: root

    required property var bar

    property var triggerItem: null
    property bool manualOpen: false

    readonly property var activeTrigger: triggerItem ? triggerItem : (bar ? bar.powerTrigger : null)
    readonly property bool hasPowerTrigger: Boolean(activeTrigger)

    readonly property bool isExpanded: manualOpen
    readonly property bool shown: isExpanded

    readonly property int menuWidth: 430
    readonly property int menuHeight: 360

    readonly property bool hasFrame: (typeof bar !== "undefined" && bar && bar.hasScreenFrame)
    readonly property int frameThickness: hasFrame ? bar.frameThickness : 0
    readonly property int frameCornerRadius: hasFrame ? bar.frameCornerRadius : 0

    readonly property bool isTopMode: hasPowerTrigger
    readonly property bool isTopFloating: isTopMode && (!bar || bar.capsuleStyle === "islands")
    readonly property bool isTopAttached: isTopMode && !isTopFloating
    readonly property bool isRightAttached: !isTopMode && hasFrame
    readonly property bool isRightFloating: !isTopMode && !hasFrame

    readonly property int minScreenX: hasFrame ? (frameThickness + 4) : 8
    readonly property int maxScreenX: parent ? (hasFrame ? (parent.width - frameThickness - 4) : (parent.width - 8)) : 1912
    property real topBodyX: minScreenX

    readonly property int fillet: 16
    readonly property int fL: isTopAttached ? ((topBodyX - fillet >= minScreenX) ? fillet : 0) : 0
    readonly property int fR: isTopAttached ? ((topBodyX + menuWidth + fillet <= maxScreenX) ? fillet : 0) : 0
    readonly property int topOverlap: isTopAttached ? 1 : 0
    readonly property int topBarHeight: (typeof bar !== "undefined" && bar) ? ((bar.capsuleStyle === "glass") ? bar.barH : (bar.marginTop + bar.barH)) : 36
    readonly property real fullTopHeight: menuHeight + topOverlap

    readonly property int fT: isRightAttached ? 12 : 0
    readonly property int fB: isRightAttached ? 12 : 0
    readonly property int rightOverlap: (isRightAttached && typeof bar !== "undefined" && bar && bar.barOpacity >= 0.99) ? 1 : 0
    readonly property int leftHeadroom: Math.max(96, Math.round(menuWidth * 0.30))

    property real openFraction: 0.0
    property real fadeOpacity: 0.0
    readonly property real revealH: Math.max(0, fullTopHeight * openFraction)
    readonly property real revealW: Math.max(0, (menuWidth + rightOverlap) * openFraction)

    readonly property color surface: (typeof bar !== "undefined" && bar) ? Theme.alpha(Theme.background, bar.barOpacity) : Theme.alpha(Theme.background, 0.90)

    readonly property int rightAnchoredY: {
        if (!parent) return 120
        var topSafe = isRightAttached ? topBarHeight : 36
        var bottomSafe = hasFrame ? frameThickness : 16
        var totalH = menuHeight + fT + fB
        return Math.round(topSafe + Math.max(12, (parent.height - topSafe - bottomSafe - totalH) / 2))
    }

    function reposition() {
        if (!parent || !activeTrigger) return
        var targetCx = parent.width / 2
        try {
            var p = activeTrigger.mapToItem(parent, 0, 0)
            if (p && !isNaN(p.x)) {
                targetCx = p.x + activeTrigger.width / 2
            }
        } catch(e) {}
        var idealX = targetCx - menuWidth / 2
        topBodyX = Math.max(minScreenX, Math.min(maxScreenX - menuWidth, idealX))
    }

    onActiveTriggerChanged: if (shown) reposition()

    x: {
        if (!parent) return 0
        if (isTopMode) return isTopAttached ? (topBodyX - fL) : topBodyX
        return hasFrame ? (parent.width - frameThickness - width) : (parent.width - width - 16)
    }
    y: {
        if (isTopMode) {
            return isTopAttached ? (topBarHeight - topOverlap) : ((typeof bar !== "undefined" && bar) ? (bar.marginTop + bar.barH + 6) : 48)
        }
        return rightAnchoredY
    }
    width: isTopAttached ? (menuWidth + fL + fR) : menuWidth
    height: isTopAttached ? revealH : (isRightAttached ? (menuHeight + fT + fB) : menuHeight)
    z: 25
    clip: false

    visible: {
        if (isTopAttached) return revealH > 0.5
        if (isRightAttached) return revealW > 0.5 || fadeOpacity > 0.005
        return fadeOpacity > 0.005
    }

    states: [
        State {
            name: "open"
            when: root.isExpanded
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
                    spring: root.isTopMode ? 5.2 : 5.8
                    damping: 0.27
                    epsilon: 0.003
                }
                NumberAnimation {
                    target: root
                    property: "fadeOpacity"
                    duration: root.isTopMode ? 170 : 160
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
                    duration: root.isTopMode ? 165 : 155
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                }
                NumberAnimation {
                    target: root
                    property: "fadeOpacity"
                    duration: root.isTopMode ? 135 : 140
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                }
            }
        }
    ]

    readonly property string homeDir: bar ? bar.homeDir : (Quickshell.env("HOME") || "/home/" + (Quickshell.env("USER") || "user"))
    readonly property string userName: (Quickshell.env("USER") || "user") + "@" + (Quickshell.env("HOSTNAME") || "hyprconf")

    // Countdown timer state for power actions (3-second delay, matching Island)
    property string pendingAction: ""
    property int countdownSeconds: 3
    readonly property bool isCountingDown: pendingAction !== ""
    property real countdownProgress: 1.0

    readonly property string pendingActionLabel: {
        if (pendingAction === "shutdown") return "Power Off"
        if (pendingAction === "reboot") return "Reboot"
        if (pendingAction === "logout") return "Logout"
        return ""
    }

    readonly property color pendingActionColor: {
        if (pendingAction === "shutdown") return Theme.error
        if (pendingAction === "reboot") return "#f59e0b"
        if (pendingAction === "logout") return Theme.secondary
        return Theme.accent
    }

    // Timer for counting down 3 seconds
    Timer {
        id: countdownSecTimer
        interval: 1000
        repeat: true
        running: false
        onTriggered: {
            if (root.countdownSeconds > 1) {
                root.countdownSeconds -= 1
            } else {
                countdownSecTimer.stop()
                progressAnim.stop()
                root.executePendingAction()
            }
        }
    }

    NumberAnimation {
        id: progressAnim
        target: root
        property: "countdownProgress"
        from: 1.0
        to: 0.0
        duration: 3000
        easing.type: Easing.Linear
    }

    function openMenu() {
        reposition()
        root.manualOpen = true
        root.forceActiveFocus()
    }

    function openFromHover() {
        openMenu()
    }

    function closeMenu() {
        root.cancelCountdown()
        root.manualOpen = false
    }

    function toggleMenu() {
        if (root.isExpanded) closeMenu()
        else openMenu()
    }

    function triggerAction(actionName) {
        if (actionName === "lock") {
            cancelCountdown()
            closeMenu()
            Quickshell.execDetached([root.homeDir + "/.hyprconf/hypr/scripts/sh/qs-lock.sh"])
            return
        }

        // If clicking the pending action again, execute immediately
        if (root.pendingAction === actionName) {
            executePendingAction()
            return
        }

        // Start 3-second countdown
        root.pendingAction = actionName
        root.countdownSeconds = 3
        root.countdownProgress = 1.0
        countdownSecTimer.restart()
        progressAnim.restart()
    }

    function executePendingAction() {
        countdownSecTimer.stop()
        progressAnim.stop()
        var act = root.pendingAction
        root.pendingAction = ""
        root.countdownSeconds = 3
        root.countdownProgress = 1.0

        closeMenu()

        if (act === "shutdown") {
            Quickshell.execDetached(["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/uptime-tracker.py", "--shutdown"])
        } else if (act === "reboot") {
            Quickshell.execDetached(["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/uptime-tracker.py", "--reboot"])
        } else if (act === "logout") {
            Quickshell.execDetached(["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/uptime-tracker.py", "--logout"])
        }
    }

    function cancelCountdown() {
        if (countdownSecTimer.running || root.pendingAction !== "") {
            countdownSecTimer.stop()
            progressAnim.stop()
            root.pendingAction = ""
            root.countdownSeconds = 3
            root.countdownProgress = 1.0
            return true
        }
        return false
    }

    onShownChanged: {
        if (shown) {
            reposition()
            root.forceActiveFocus()
        } else {
            cancelCountdown()
        }
    }

    // Keyboard Shortcuts when menu is open
    Shortcut {
        sequence: "1"
        enabled: root.shown
        onActivated: root.triggerAction("lock")
    }
    Shortcut {
        sequence: "l"
        enabled: root.shown
        onActivated: root.triggerAction("lock")
    }
    Shortcut {
        sequence: "2"
        enabled: root.shown
        onActivated: root.triggerAction("logout")
    }
    Shortcut {
        sequence: "e"
        enabled: root.shown
        onActivated: root.triggerAction("logout")
    }
    Shortcut {
        sequence: "3"
        enabled: root.shown
        onActivated: root.triggerAction("reboot")
    }
    Shortcut {
        sequence: "r"
        enabled: root.shown
        onActivated: root.triggerAction("reboot")
    }
    Shortcut {
        sequence: "4"
        enabled: root.shown
        onActivated: root.triggerAction("shutdown")
    }
    Shortcut {
        sequence: "s"
        enabled: root.shown
        onActivated: root.triggerAction("shutdown")
    }
    Shortcut {
        sequence: "Return"
        enabled: root.shown && root.isCountingDown
        onActivated: root.executePendingAction()
    }
    Shortcut {
        sequence: "Enter"
        enabled: root.shown && root.isCountingDown
        onActivated: root.executePendingAction()
    }
    Shortcut {
        sequence: "Escape"
        enabled: root.shown
        onActivated: {
            if (root.isCountingDown) {
                root.cancelCountdown()
            } else {
                root.closeMenu()
            }
        }
    }

    // ── ADAPTIVE TOP-BAR / RIGHT-FRAME OBSIDIAN SURFACE ───────────────────────
    Item {
        id: frameBoundaryClip
        anchors.fill: parent
        anchors.leftMargin: root.isRightAttached ? -root.leftHeadroom : (root.isRightFloating ? -32 : 0)
        anchors.rightMargin: root.isRightAttached ? -root.rightOverlap : (root.isRightFloating ? -32 : 0)
        clip: root.isRightAttached || root.isTopAttached

        Item {
            id: surfaceWrap
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.rightMargin: root.isRightFloating ? 32 : 0
            width: root.isRightAttached ? (root.menuWidth + root.rightOverlap) : root.width

            opacity: (root.isTopFloating || root.isRightFloating) ? root.fadeOpacity : 1.0
            transform: [
                Translate {
                    x: root.isRightFloating ? (24 * (1.0 - root.openFraction)) : 0
                    y: root.isTopFloating ? (-14 * (1.0 - root.openFraction)) : 0
                },
                Scale {
                    origin.x: root.isRightFloating ? surfaceWrap.width : (surfaceWrap.width / 2)
                    origin.y: root.isRightFloating ? (surfaceWrap.height / 2) : 0
                    xScale: (root.isRightFloating || root.isTopFloating) ? (0.84 + 0.16 * root.openFraction) : 1.0
                    yScale: (root.isRightFloating || root.isTopFloating) ? (0.84 + 0.16 * root.openFraction) : 1.0
                }
            ]

            // 1A. Top-Bar Attached Monolithic Glass Shape (with top concave fillets)
            Shape {
                id: topAttachedBg
                visible: root.isTopAttached && height > 1
                anchors.fill: parent
                antialiasing: true
                preferredRendererType: Shape.CurveRenderer

                readonly property int fL: root.fL
                readonly property int fR: root.fR
                readonly property int br: 20
                readonly property int w: root.menuWidth
                readonly property real h: height
                readonly property real effFL: Math.min(fL, h * 0.48)
                readonly property real effFR: Math.min(fR, h * 0.48)
                readonly property real effBr: Math.min(br, h * 0.48)

                ShapePath {
                    fillColor: root.surface
                    strokeColor: "transparent"
                    strokeWidth: 0

                    startX: 0
                    startY: 0

                    PathArc {
                        x: topAttachedBg.fL
                        y: topAttachedBg.effFL
                        radiusX: Math.max(1, topAttachedBg.effFL)
                        radiusY: Math.max(1, topAttachedBg.effFL)
                        direction: PathArc.Clockwise
                    }
                    PathLine {
                        x: topAttachedBg.fL
                        y: Math.max(topAttachedBg.effFL, topAttachedBg.h - topAttachedBg.effBr)
                    }
                    PathArc {
                        x: topAttachedBg.fL + topAttachedBg.effBr
                        y: topAttachedBg.h
                        radiusX: Math.max(1, topAttachedBg.effBr)
                        radiusY: Math.max(1, topAttachedBg.effBr)
                        direction: PathArc.Counterclockwise
                    }
                    PathLine {
                        x: topAttachedBg.fL + topAttachedBg.w - topAttachedBg.effBr
                        y: topAttachedBg.h
                    }
                    PathArc {
                        x: topAttachedBg.fL + topAttachedBg.w
                        y: Math.max(topAttachedBg.effFR, topAttachedBg.h - topAttachedBg.effBr)
                        radiusX: Math.max(1, topAttachedBg.effBr)
                        radiusY: Math.max(1, topAttachedBg.effBr)
                        direction: PathArc.Counterclockwise
                    }
                    PathLine {
                        x: topAttachedBg.fL + topAttachedBg.w
                        y: topAttachedBg.effFR
                    }
                    PathArc {
                        x: topAttachedBg.fL + topAttachedBg.w + topAttachedBg.fR
                        y: 0
                        radiusX: Math.max(1, topAttachedBg.effFR)
                        radiusY: Math.max(1, topAttachedBg.effFR)
                        direction: PathArc.Clockwise
                    }
                    PathLine { x: 0; y: 0 }
                }
            }

            // 1B. Right-Frame Attached Monolithic Glass Shape (matches BarNotificationToast)
            Shape {
                id: rightAttachedBg
                visible: root.isRightAttached && width > 2
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                width: root.revealW
                antialiasing: true
                preferredRendererType: Shape.CurveRenderer

                readonly property real w: width
                readonly property int fT: root.fT
                readonly property int bodyHeight: root.menuHeight
                readonly property real effFT: Math.min(root.fT, w * 0.45)
                readonly property real effFB: Math.min(root.fB, w * 0.45)
                readonly property real effR: Math.min(20, w * 0.48, root.menuHeight * 0.48)

                ShapePath {
                    fillColor: root.surface
                    strokeColor: "transparent"
                    strokeWidth: 0

                    startX: rightAttachedBg.w
                    startY: rightAttachedBg.fT - rightAttachedBg.effFT

                    PathArc {
                        x: rightAttachedBg.w - rightAttachedBg.effFT
                        y: rightAttachedBg.fT
                        radiusX: Math.max(1, rightAttachedBg.effFT)
                        radiusY: Math.max(1, rightAttachedBg.effFT)
                        direction: PathArc.Clockwise
                    }
                    PathLine {
                        x: rightAttachedBg.effR
                        y: rightAttachedBg.fT
                    }
                    PathArc {
                        x: 0
                        y: rightAttachedBg.fT + rightAttachedBg.effR
                        radiusX: Math.max(1, rightAttachedBg.effR)
                        radiusY: Math.max(1, rightAttachedBg.effR)
                        direction: PathArc.Counterclockwise
                    }
                    PathLine {
                        x: 0
                        y: Math.max(rightAttachedBg.fT + rightAttachedBg.effR, rightAttachedBg.fT + rightAttachedBg.bodyHeight - rightAttachedBg.effR)
                    }
                    PathArc {
                        x: rightAttachedBg.effR
                        y: rightAttachedBg.fT + rightAttachedBg.bodyHeight
                        radiusX: Math.max(1, rightAttachedBg.effR)
                        radiusY: Math.max(1, rightAttachedBg.effR)
                        direction: PathArc.Counterclockwise
                    }
                    PathLine {
                        x: rightAttachedBg.w - rightAttachedBg.effFB
                        y: rightAttachedBg.fT + rightAttachedBg.bodyHeight
                    }
                    PathArc {
                        x: rightAttachedBg.w
                        y: rightAttachedBg.fT + rightAttachedBg.bodyHeight + rightAttachedBg.effFB
                        radiusX: Math.max(1, rightAttachedBg.effFB)
                        radiusY: Math.max(1, rightAttachedBg.effFB)
                        direction: PathArc.Clockwise
                    }
                    PathLine {
                        x: rightAttachedBg.w
                        y: rightAttachedBg.fT - rightAttachedBg.effFT
                    }
                }
            }

            // 2. Floating Glass Card Background (Islands / Floating mode)
            Rectangle {
                id: cardBg
                visible: root.isTopFloating || root.isRightFloating
                anchors.fill: parent
                radius: 20
                color: root.surface
                border.width: root.isRightFloating ? 1 : 0
                border.color: root.isRightFloating
                              ? (root.isCountingDown ? Theme.alpha(root.pendingActionColor, 0.55) : Theme.alpha(Theme.accent, 0.28))
                              : "transparent"

                Rectangle {
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width * 0.78
                    height: 1
                    color: Theme.alpha(Theme.foreground, 0.12)
                }
            }

            // Clip inner content cleanly during attached emerge/retract
            Item {
                id: contentClip
                anchors.top: parent.top
                anchors.topMargin: root.isRightAttached ? root.fT : 0
                anchors.right: parent.right
                height: root.isTopAttached ? parent.height : root.menuHeight
                width: root.isRightAttached ? root.revealW : parent.width
                clip: root.isRightAttached || root.isTopAttached

                Item {
                    id: contentHolder
                    x: root.isTopAttached ? root.fL : (parent.width - root.menuWidth - (root.isRightAttached ? root.rightOverlap : 0))
                    y: root.isTopAttached ? root.topOverlap : 0
                    width: root.menuWidth
                    height: root.menuHeight

                    opacity: (root.isRightAttached || root.isTopAttached) ? root.fadeOpacity : 1.0
                    scale: root.isRightAttached
                           ? (0.88 + 0.12 * root.openFraction)
                           : (root.isTopAttached ? (0.88 + 0.12 * root.openFraction) : 1.0)
                    transformOrigin: root.isRightAttached ? Item.Right : Item.Top
                    transform: Translate {
                        x: root.isRightAttached ? (18 * (1.0 - root.openFraction)) : 0
                        y: root.isTopAttached ? (-14 * (1.0 - root.openFraction)) : 0
                    }

                    // Absorb clicks on card padding so they do not bubble to popupDismissArea
                    MouseArea {
                        anchors.fill: parent
                    }

                    // ── INNER CONTENT CONTAINER ───────────────────────────────
                    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 9

        // ── TOP HEADER: Icon, Title, Countdown Status & User Badge ────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Circular Power Icon Container
            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                color: root.isCountingDown
                       ? Theme.alpha(root.pendingActionColor, 0.22)
                       : Theme.alpha(Theme.error, 0.18)
                border.width: 1
                border.color: root.isCountingDown
                              ? root.pendingActionColor
                              : Theme.alpha(Theme.error, 0.40)
                scale: root.isExpanded ? 1.0 : 0.75
                Behavior on color { ColorAnimation { duration: 180 } }
                Behavior on border.color { ColorAnimation { duration: 180 } }
                Behavior on scale {
                    NumberAnimation {
                        duration: root.isExpanded ? 400 : 180
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root.isExpanded
                            ? [ 0.38, 1.21, 0.22, 1.0, 1, 1 ] // Caelestia expressiveDefaultSpatial
                            : [ 0.30, 0.00, 0.80, 0.15, 1, 1 ] // Caelestia emphasizedAccel
                    }
                }

                SvgIcon {
                    anchors.centerIn: parent
                    name: "power"
                    size: 15
                    color: root.isCountingDown ? root.pendingActionColor : Theme.error
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
            }

            // Title & Subtitle
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: "Power Menu"
                    font.family: "Outfit"
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    color: Theme.foreground
                }

                Text {
                    Layout.fillWidth: true
                    text: root.isCountingDown
                          ? (root.pendingActionLabel + " in " + root.countdownSeconds + "s — Enter to confirm, Esc to cancel")
                          : "Hotkeys: [1] Lock  [2] Logout  [3] Reboot  [4] Power"
                    font.family: "Outfit"
                    font.pixelSize: 10
                    font.weight: root.isCountingDown ? Font.Bold : Font.Normal
                    color: root.isCountingDown ? root.pendingActionColor : Theme.muted
                    elide: Text.ElideRight
                }
            }

            // User Session Badge
            Rectangle {
                Layout.preferredHeight: 24
                Layout.preferredWidth: userRow.implicitWidth + 14
                radius: 12
                color: Theme.alpha(Theme.surface, 0.70)
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.25)
                scale: root.isExpanded ? 1.0 : 0.82
                Behavior on scale {
                    NumberAnimation {
                        duration: root.isExpanded ? 380 : 180
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root.isExpanded
                            ? [ 0.38, 1.21, 0.22, 1.0, 1, 1 ] // Caelestia expressiveDefaultSpatial
                            : [ 0.30, 0.00, 0.80, 0.15, 1, 1 ] // Caelestia emphasizedAccel
                    }
                }

                RowLayout {
                    id: userRow
                    anchors.centerIn: parent
                    spacing: 5

                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        color: Theme.accent
                    }

                    Text {
                        text: root.userName
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        color: Theme.alpha(Theme.foreground, 0.80)
                    }
                }
            }
        }

        // Divider
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.alpha(Theme.foreground, 0.08)
        }

        // ── 2x2 ACTION TILES (Lock, Logout, Reboot, Shutdown) ─────────────────
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            rowSpacing: 8
            columnSpacing: 8

            // 1. LOCK (Instant, no delay)
            Rectangle {
                id: lockTile
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: lockTileMouse.pressed ? 10 : (lockTileMouse.containsMouse ? 16 : 13)
                color: lockTileMouse.containsMouse
                       ? Theme.alpha(Theme.surface, 0.90)
                       : Theme.alpha(Theme.surface, 0.65)
                border.width: lockTileMouse.containsMouse ? 1.5 : 1
                border.color: lockTileMouse.containsMouse
                              ? Theme.primary
                              : Theme.alpha(Theme.foreground, 0.12)
                scale: lockTileMouse.pressed ? 0.96 : (lockTileMouse.containsMouse ? 1.025 : 1.0)

                Behavior on radius {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ] // Caelestia expressiveDefaultEffects
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
                Behavior on border.color {
                    ColorAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 250
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ] // Caelestia expressiveFastSpatial
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 5

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 38
                        height: 38
                        radius: 19
                        color: Theme.alpha(Theme.primary, 0.18)
                        border.width: 1
                        border.color: Theme.alpha(Theme.primary, 0.40)

                        SvgIcon {
                            anchors.centerIn: parent
                            name: "lock"
                            size: 16
                            color: Theme.primary
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Lock Screen"
                        font.family: "Outfit"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Secure session [1 / L]"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        color: Theme.muted
                    }
                }

                MouseArea {
                    id: lockTileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.triggerAction("lock")
                }
            }

            // 2. LOGOUT (3s delay timer with progress bar)
            Rectangle {
                id: logoutTile
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: logoutTileMouse.pressed ? 10 : (logoutTileMouse.containsMouse ? 16 : 13)
                color: root.pendingAction === "logout"
                       ? Theme.alpha(Theme.secondary, 0.28)
                       : (logoutTileMouse.containsMouse
                          ? Theme.alpha(Theme.surface, 0.90)
                          : Theme.alpha(Theme.surface, 0.65))
                border.width: root.pendingAction === "logout" ? 2.0 : (logoutTileMouse.containsMouse ? 1.5 : 1)
                border.color: root.pendingAction === "logout"
                              ? Theme.secondary
                              : (logoutTileMouse.containsMouse
                                 ? Theme.alpha(Theme.secondary, 0.60)
                                 : Theme.alpha(Theme.foreground, 0.12))
                scale: logoutTileMouse.pressed ? 0.96 : (logoutTileMouse.containsMouse ? 1.025 : 1.0)

                Behavior on radius {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ] // Caelestia expressiveDefaultEffects
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
                Behavior on border.color {
                    ColorAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 250
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ] // Caelestia expressiveFastSpatial
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 5

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 38
                        height: 38
                        radius: 19
                        color: root.pendingAction === "logout"
                               ? Theme.alpha(Theme.secondary, 0.40)
                               : Theme.alpha(Theme.secondary, 0.18)
                        border.width: 1
                        border.color: root.pendingAction === "logout"
                                      ? Theme.secondary
                                      : Theme.alpha(Theme.secondary, 0.40)

                        SvgIcon {
                            anchors.centerIn: parent
                            name: "logout"
                            size: 16
                            color: Theme.secondary
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.pendingAction === "logout"
                              ? ("Logging out (" + root.countdownSeconds + "s)")
                              : "Logout"
                        font.family: "Outfit"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.pendingAction === "logout"
                              ? "Click / Enter to confirm now"
                              : "Exit session [2 / E]"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: root.pendingAction === "logout" ? Font.Bold : Font.Normal
                        color: root.pendingAction === "logout" ? Theme.secondary : Theme.muted
                    }
                }

                // Countdown Progress Bar
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 20
                    height: 3
                    radius: 1.5
                    color: Theme.alpha(Theme.surface, 0.8)
                    visible: root.pendingAction === "logout"

                    Rectangle {
                        height: parent.height
                        radius: 1.5
                        width: parent.width * root.countdownProgress
                        color: Theme.secondary
                    }
                }

                MouseArea {
                    id: logoutTileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.triggerAction("logout")
                }
            }

            // 3. REBOOT (3s delay timer with progress bar)
            Rectangle {
                id: rebootTile
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: rebootTileMouse.pressed ? 10 : (rebootTileMouse.containsMouse ? 16 : 13)
                color: root.pendingAction === "reboot"
                       ? Theme.alpha("#f59e0b", 0.28)
                       : (rebootTileMouse.containsMouse
                          ? Theme.alpha(Theme.surface, 0.90)
                          : Theme.alpha(Theme.surface, 0.65))
                border.width: root.pendingAction === "reboot" ? 2.0 : (rebootTileMouse.containsMouse ? 1.5 : 1)
                border.color: root.pendingAction === "reboot"
                              ? "#f59e0b"
                              : (rebootTileMouse.containsMouse
                                 ? Theme.alpha("#f59e0b", 0.60)
                                 : Theme.alpha(Theme.foreground, 0.12))
                scale: rebootTileMouse.pressed ? 0.96 : (rebootTileMouse.containsMouse ? 1.025 : 1.0)

                Behavior on radius {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ] // Caelestia expressiveDefaultEffects
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
                Behavior on border.color {
                    ColorAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 250
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ] // Caelestia expressiveFastSpatial
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 5

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 38
                        height: 38
                        radius: 19
                        color: root.pendingAction === "reboot"
                               ? Theme.alpha("#f59e0b", 0.40)
                               : Theme.alpha("#f59e0b", 0.18)
                        border.width: 1
                        border.color: root.pendingAction === "reboot"
                                      ? "#f59e0b"
                                      : Theme.alpha("#f59e0b", 0.40)

                        SvgIcon {
                            anchors.centerIn: parent
                            name: "reboot"
                            size: 16
                            color: "#f59e0b"
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.pendingAction === "reboot"
                              ? ("Rebooting (" + root.countdownSeconds + "s)")
                              : "Reboot"
                        font.family: "Outfit"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.pendingAction === "reboot"
                              ? "Click / Enter to confirm now"
                              : "Restart system [3 / R]"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: root.pendingAction === "reboot" ? Font.Bold : Font.Normal
                        color: root.pendingAction === "reboot" ? "#f59e0b" : Theme.muted
                    }
                }

                // Countdown Progress Bar
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 20
                    height: 3
                    radius: 1.5
                    color: Theme.alpha(Theme.surface, 0.8)
                    visible: root.pendingAction === "reboot"

                    Rectangle {
                        height: parent.height
                        radius: 1.5
                        width: parent.width * root.countdownProgress
                        color: "#f59e0b"
                    }
                }

                MouseArea {
                    id: rebootTileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.triggerAction("reboot")
                }
            }

            // 4. SHUTDOWN (3s delay timer with progress bar)
            Rectangle {
                id: shutdownTile
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: shutdownTileMouse.pressed ? 10 : (shutdownTileMouse.containsMouse ? 16 : 13)
                color: root.pendingAction === "shutdown"
                       ? Theme.alpha(Theme.error, 0.28)
                       : (shutdownTileMouse.containsMouse
                          ? Theme.alpha(Theme.surface, 0.90)
                          : Theme.alpha(Theme.surface, 0.65))
                border.width: root.pendingAction === "shutdown" ? 2.0 : (shutdownTileMouse.containsMouse ? 1.5 : 1)
                border.color: root.pendingAction === "shutdown"
                              ? Theme.error
                              : (shutdownTileMouse.containsMouse
                                 ? Theme.alpha(Theme.error, 0.60)
                                 : Theme.alpha(Theme.foreground, 0.12))
                scale: shutdownTileMouse.pressed ? 0.96 : (shutdownTileMouse.containsMouse ? 1.025 : 1.0)

                Behavior on radius {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ] // Caelestia expressiveDefaultEffects
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
                Behavior on border.color {
                    ColorAnimation {
                        duration: 200
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: 250
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ] // Caelestia expressiveFastSpatial
                    }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 5

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 38
                        height: 38
                        radius: 19
                        color: root.pendingAction === "shutdown"
                               ? Theme.alpha(Theme.error, 0.40)
                               : Theme.alpha(Theme.error, 0.18)
                        border.width: 1
                        border.color: root.pendingAction === "shutdown"
                                      ? Theme.error
                                      : Theme.alpha(Theme.error, 0.40)

                        SvgIcon {
                            anchors.centerIn: parent
                            name: "power"
                            size: 16
                            color: Theme.error
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.pendingAction === "shutdown"
                              ? ("Shutting down (" + root.countdownSeconds + "s)")
                              : "Shutdown"
                        font.family: "Outfit"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.pendingAction === "shutdown"
                              ? "Click / Enter to confirm now"
                              : "Power off [4 / S]"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: root.pendingAction === "shutdown" ? Font.Bold : Font.Normal
                        color: root.pendingAction === "shutdown" ? Theme.error : Theme.muted
                    }
                }

                // Countdown Progress Bar
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width - 20
                    height: 3
                    radius: 1.5
                    color: Theme.alpha(Theme.surface, 0.8)
                    visible: root.pendingAction === "shutdown"

                    Rectangle {
                        height: parent.height
                        radius: 1.5
                        width: parent.width * root.countdownProgress
                        color: Theme.error
                    }
                }

                MouseArea {
                    id: shutdownTileMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.triggerAction("shutdown")
                }
            }
        }

        // ── BOTTOM CANCEL / DISMISS BUTTON ────────────────────────────────────
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: root.isCountingDown ? 240 : 150
            Layout.preferredHeight: 28
            radius: cancelBtnMouse.pressed ? 10 : (cancelBtnMouse.containsMouse ? 16 : 14)
            color: root.isCountingDown
                   ? (cancelBtnMouse.containsMouse ? Theme.alpha(Theme.error, 0.30) : Theme.alpha(Theme.error, 0.18))
                   : (cancelBtnMouse.containsMouse ? Theme.alpha(Theme.surface, 0.90) : Theme.alpha(Theme.surface, 0.50))
            border.width: root.isCountingDown ? 1.5 : 1
            border.color: root.isCountingDown
                          ? Theme.error
                          : (cancelBtnMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.20) : Theme.alpha(Theme.foreground, 0.10))
            scale: cancelBtnMouse.pressed ? 0.96 : (cancelBtnMouse.containsMouse ? 1.025 : 1.0)

            Behavior on Layout.preferredWidth {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.38, 1.21, 0.22, 1.0, 1, 1 ] // Caelestia expressiveDefaultSpatial
                }
            }
            Behavior on radius {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ] // Caelestia expressiveDefaultEffects
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: 250
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ] // Caelestia expressiveFastSpatial
                }
            }
            Behavior on color {
                ColorAnimation {
                    duration: 200
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                }
            }
            Behavior on border.color {
                ColorAnimation {
                    duration: 200
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                }
            }

            Text {
                anchors.centerIn: parent
                text: root.isCountingDown
                      ? ("Cancel Countdown (" + root.countdownSeconds + "s) [Esc]")
                      : "Close [Esc]"
                font.family: "Outfit"
                font.pixelSize: 11
                font.weight: Font.Medium
                color: root.isCountingDown ? Theme.error : Theme.alpha(Theme.foreground, 0.75)
            }

            MouseArea {
                id: cancelBtnMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.isCountingDown) {
                        root.cancelCountdown()
                    } else {
                        root.closeMenu()
                    }
                }
            }
                    }
                }
            }
        }
    }
}
}
