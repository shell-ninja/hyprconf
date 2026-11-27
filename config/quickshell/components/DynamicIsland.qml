import QtQuick
import QtQuick.Shapes
import "."

// The travelling water-drop island.
//
// Geometry is driven exclusively by explicit x / y / width / height / radius
// values from IslandPerimeterAnimation. No anchors are used for the moving
// body, which keeps the journey free of layout jitter.
Item {
    id: root

    // ── External geometry ──────────────────────────────────────────────────
    property real screenWidth: 1920
    property real screenHeight: 1080

    // ── State ──────────────────────────────────────────────────────────────
    readonly property bool isBottom: Config.isBottom
    property bool traveling: false
    property real contentOpacity: 1.0
    property real radius: Config.cornerRadius
    readonly property bool hovered: hoverHandler.hovered

    // Velocity-coupled motion wake sampled every frame
    property real trailX: 0
    property real trailY: 0
    property real trailStrength: 0
    property real _velX: 0
    property real _velY: 0
    property real _lastX: 0
    property real _lastY: 0

    function sampleTrail(dtSeconds) {
        var dt = (dtSeconds && dtSeconds > 0.0005 && dtSeconds < 0.1) ? dtSeconds : (1.0 / 60.0)
        var dx = root.x - root._lastX
        var dy = root.y - root._lastY
        root._lastX = root.x
        root._lastY = root.y
        var vx = dx / dt
        var vy = dy / dt
        var b = 1.0 - Math.exp(-dt * 28.0)
        root._velX += (vx - root._velX) * b
        root._velY += (vy - root._velY) * b
        var mag = Math.sqrt(root._velX * root._velX + root._velY * root._velY)
        if (mag < 25.0) {
            root.trailStrength *= Math.exp(-dt * 18.0)
            if (root.trailStrength < 0.01) { root.trailStrength = 0; root.trailX = 0; root.trailY = 0 }
            return
        }
        var len = Math.min(40, mag * 0.018)
        root.trailX = -root._velX / mag * len
        root.trailY = -root._velY / mag * len
        root.trailStrength += (Math.min(1.0, mag / 1100.0) - root.trailStrength) * (1.0 - Math.exp(-dt * 24.0))
    }

    FrameAnimation {
        running: root.traveling
        onTriggered: root.sampleTrail(frameTime)
    }

    // Start hidden and invisible-sized until the compositor reports a screen.
    x: 0
    y: 0
    width: Config.baseWidth
    height: Config.baseHeight

    signal travelFinished(bool isBottom)

    // ── Resting placement ──────────────────────────────────────────────────
    function resetToRest() {
        width = Config.baseWidth
        height = Config.baseHeight
        radius = Config.cornerRadius
        x = Math.round((screenWidth - width) / 2)
        y = Math.round(isBottom
                       ? (screenHeight - height - Config.screenMargin)
                       : Config.screenMargin)
        contentOpacity = 1
    }

    // ── Public controls ────────────────────────────────────────────────────
    function travelTo(destinationBottom) {
        if (traveling || screenWidth <= 0 || screenHeight <= 0) return false
        if (destinationBottom === isBottom) return false

        resetToRest()
        _lastX = x; _lastY = y; _velX = 0; _velY = 0; trailX = 0; trailY = 0; trailStrength = 0
        contentOpacity = 1
        traveling = true

        if (!perimeter.start(destinationBottom)) {
            traveling = false
            trailStrength = 0
            resetToRest()
            return false
        }
        return true
    }

    function togglePosition() {
        return travelTo(!isBottom)
    }

    // Called by the controller after the content fade-in has finished.
    function finishTravel(destinationBottom) {
        Config.isBottom = destinationBottom
        traveling = false
        trailStrength = 0; trailX = 0; trailY = 0
        resetToRest()
        travelFinished(destinationBottom)
    }

    // ── React to live configuration / screen changes while docked ──────────
    onScreenWidthChanged: if (!traveling) resetToRest()
    onScreenHeightChanged: if (!traveling) resetToRest()
    onIsBottomChanged: if (!traveling) resetToRest()

    Connections {
        target: Config
        function onBaseWidthChanged() {
            if (!root.traveling) root.resetToRest()
        }
        function onBaseHeightChanged() {
            if (!root.traveling) root.resetToRest()
        }
        function onCornerRadiusChanged() {
            if (!root.traveling) root.resetToRest()
        }
        function onScreenMarginChanged() {
            if (!root.traveling) root.resetToRest()
        }
    }

    Component.onCompleted: resetToRest()

    // ── Journey controller ─────────────────────────────────────────────────
    IslandPerimeterAnimation {
        id: perimeter
        island: root
        onFinished: function(destinationBottom) {
            root.finishTravel(destinationBottom)
        }
    }

    // ── Photonic Velocity Wake Echoes ───────────────────────────────────────
    Repeater {
        model: 5
        Rectangle {
            required property int index
            readonly property real fraction: (index + 1) / 5.0
            readonly property real decay: 1.0 - (index / 5.0)
            anchors.fill: parent
            z: -1 - index
            visible: root.traveling && root.trailStrength > 0.02
            radius: Math.min(width, height) * 0.5
            color: Theme.mix(Theme.background, Theme.accent, 0.22 * decay)
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.40 * decay * root.trailStrength)
            opacity: root.trailStrength * (0.26 * decay * decay + 0.03)
            scale: 1.0 - (0.048 * (index + 1) * root.trailStrength)
            transform: Translate {
                x: root.trailX * fraction
                y: root.trailY * fraction
            }
        }
    }

    // ── Splash Micro-Beads & Falling Tail Satellites (In-Flight Only) ───────
    property real _splashElapsed: 1.0
    property real _splashCooldown: 0.0
    property bool _splashActive: false
    property bool _splashNearBottom: false
    readonly property bool _nearBottom: (root.y + root.height * 0.5) > (root.screenHeight * 0.5)

    onTravelingChanged: {
        if (!traveling) _splashActive = false
        _splashCooldown = 0
    }

    onHeightChanged: {
        if (!root.traveling || _splashCooldown > 0) return
        if (width < 220 && height < Config.baseHeight * 0.72 && width > height * 2.1) {
            _splashActive = true
            _splashElapsed = 0.0
            _splashCooldown = 0.14
            _splashNearBottom = _nearBottom
        }
    }

    FrameAnimation {
        running: root.traveling && (root._splashActive || root._splashCooldown > 0)
        onTriggered: {
            const dt = (frameTime && frameTime > 0.0005 && frameTime < 0.08) ? frameTime : (1.0 / 60.0)
            if (root._splashCooldown > 0) root._splashCooldown = Math.max(0, root._splashCooldown - dt)
            if (root._splashActive) {
                root._splashElapsed += dt
                if (root._splashElapsed >= 0.28) root._splashActive = false
            }
        }
    }

    readonly property real _aspect: root.height / Math.max(1.0, root.width)
    readonly property real _verticalTear: {
        if (!root.traveling || _aspect <= 1.15) return 0.0
        const amt = Math.min(1.0, (_aspect - 1.15) / 1.55) * Math.min(1.0, root.trailStrength * 1.15 + 0.42)
        return root.trailY <= 0.0 ? amt : -amt
    }
    readonly property real _horizTear: {
        if (!root.traveling || _aspect >= 0.75 || Math.abs(root.trailX) < 1.8) return 0.0
        const stretch = (root.width / Math.max(1.0, root.height))
        const amt = Math.min(1.0, (stretch - 1.35) / 3.2) * Math.min(1.0, root.trailStrength * 1.15)
        return root.trailX < 0.0 ? amt : -amt
    }
    readonly property real _groundFlatten: {
        if (!root.traveling || root.height >= Config.baseHeight * 0.94 || root.width < root.height * 1.15) return 0.0
        return Math.min(1.0, (Config.baseHeight * 0.94 - root.height) / Math.max(4.0, Config.baseHeight * 0.34))
    }

    Repeater {
        model: 2
        Rectangle {
            required property int index
            readonly property bool showBead: root.traveling && Math.abs(root._verticalTear) > 0.58 && root.trailStrength > 0.30
            readonly property real sz: index === 0 ? 5.5 : 3.8
            readonly property real step: index === 0 ? 0.52 : 0.94
            visible: showBead
            width: sz; height: sz; radius: sz * 0.5
            x: root.width * 0.5 - sz * 0.5 + root.trailX * step
            y: (root._verticalTear > 0 ? (-sz * 0.5) : (root.height - sz * 0.5)) + root.trailY * step * 0.85
            color: Theme.mix(Theme.background, Theme.accent, 0.55)
            border.width: 1; border.color: Theme.alpha(Theme.accent, 0.72)
            opacity: Math.max(0.0, Math.min(1.0, root.trailStrength * (0.85 - index * 0.28)))
        }
    }

    Repeater {
        model: 4
        Rectangle {
            required property int index
            readonly property real sideSign: (index % 2 === 0) ? -1.0 : 1.0
            readonly property real tier: Math.floor(index / 2)
            readonly property real tNorm: Math.min(1.0, root._splashElapsed / 0.28)
            readonly property real arc: 4.0 * tNorm * (1.0 - tNorm)
            readonly property real reachX: (20.0 + tier * 22.0) * (1.0 - Math.pow(1.0 - tNorm, 2))
            readonly property real hopH: (16.0 - tier * 5.0) * arc
            readonly property real curSz: Math.max(0.5, (6.0 - tier * 1.6) * (1.0 - tNorm * 0.78))
            visible: root.traveling && root._splashActive && tNorm < 1.0
            width: curSz; height: curSz; radius: curSz * 0.5
            x: (sideSign < 0 ? 0 : root.width) + sideSign * reachX - curSz * 0.5
            y: root._splashNearBottom ? (root.height - curSz - hopH) : hopH
            color: Theme.mix(Theme.accent, "#ffffff", 0.25)
            border.width: 0.8; border.color: Theme.alpha("#ffffff", 0.55)
            opacity: Math.max(0.0, 1.0 - tNorm * tNorm)
        }
    }

    // ── Outer glass rim (resting) ──────────────────────────────────────────
    Rectangle {
        visible: !root.traveling
        anchors.fill: parent
        anchors.margins: -1
        radius: root.radius + 1
        color: "transparent"
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.10)
    }

    // ── Resting Droplet Body ───────────────────────────────────────────────
    Rectangle {
        id: droplet
        visible: !root.traveling
        anchors.fill: parent
        radius: root.radius
        color: Theme.alpha(Theme.background, 0.94)
        border.width: 1
        border.color: Theme.alpha(Theme.accent, hoverHandler.hovered ? 0.52 : 0.30)

        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Theme.alpha(Theme.surface, 0.98) }
            GradientStop { position: 0.58; color: Theme.alpha(Theme.background, 0.96) }
            GradientStop { position: 1.0; color: Theme.alpha(Theme.background, 0.92) }
        }

        Behavior on border.color {
            ColorAnimation { duration: 180; easing.type: Easing.OutCubic }
        }
    }

    // ── Organic GPU Curve-Rendered Liquid Drop / Jelly Silhouette ──────────
    Shape {
        id: liquidShape
        anchors.fill: parent
        visible: root.traveling
        preferredRendererType: Shape.CurveRenderer
        antialiasing: true

        readonly property real w: Math.max(2.0, width)
        readonly property real h: Math.max(2.0, height)
        readonly property real posTear: Math.max(0.0, root._verticalTear)
        readonly property real negTear: Math.max(0.0, -root._verticalTear)
        readonly property real posH: Math.max(0.0, root._horizTear)
        readonly property real negH: Math.max(0.0, -root._horizTear)
        readonly property real flatAmt: root._groundFlatten

        readonly property real topSpan: w * (1.0 - 0.56 * posTear) * (1.0 - 0.10 * flatAmt * (root._nearBottom ? 1.0 : 0.0))
        readonly property real botSpan: w * (1.0 - 0.56 * negTear) * (1.0 - 0.10 * flatAmt * (root._nearBottom ? 0.0 : 1.0))
        readonly property real leftCut: h * 0.24 * posH
        readonly property real rightCut: h * 0.24 * negH

        readonly property real tlx: (w - topSpan) * 0.5
        readonly property real trx: (w + topSpan) * 0.5
        readonly property real blx: (w - botSpan) * 0.5
        readonly property real brx: (w + botSpan) * 0.5
        readonly property real tly: leftCut * 0.5
        readonly property real bly: h - leftCut * 0.5
        readonly property real try_: rightCut * 0.5
        readonly property real bry: h - rightCut * 0.5

        readonly property real baseR: Math.max(2.0, root.radius)
        readonly property real flatFootR: Math.max(2.5, Math.min(6.5, h * 0.28))
        readonly property real domeR: Math.min(w * 0.44, h * 0.86)

        readonly property real rawTopR: flatAmt > 0.02
            ? (root._nearBottom ? (baseR + (domeR - baseR) * flatAmt) : (baseR + (flatFootR - baseR) * flatAmt))
            : baseR
        readonly property real rawBotR: flatAmt > 0.02
            ? (root._nearBottom ? (baseR + (flatFootR - baseR) * flatAmt) : (baseR + (domeR - baseR) * flatAmt))
            : baseR

        readonly property real rTL: Math.min(topSpan * 0.495, Math.min(rawTopR, (bly - tly) * 0.495))
        readonly property real rTR: Math.min(topSpan * 0.495, Math.min(rawTopR, (bry - try_) * 0.495))
        readonly property real rBL: Math.min(botSpan * 0.495, Math.min(rawBotR, (bly - tly) * 0.495))
        readonly property real rBR: Math.min(botSpan * 0.495, Math.min(rawBotR, (bry - try_) * 0.495))
        readonly property real k: 0.55228475

        ShapePath {
            strokeWidth: 3.0
            strokeColor: Theme.alpha(Theme.accent, 0.22 * root.trailStrength)
            fillColor: "transparent"

            startX: liquidShape.tlx + liquidShape.rTL; startY: liquidShape.tly
            PathLine { x: liquidShape.trx - liquidShape.rTR; y: liquidShape.try_ }
            PathCubic {
                control1X: liquidShape.trx - liquidShape.rTR * (1.0 - liquidShape.k); control1Y: liquidShape.try_
                control2X: liquidShape.trx; control2Y: liquidShape.try_ + liquidShape.rTR * (1.0 - liquidShape.k)
                x: liquidShape.trx; y: liquidShape.try_ + liquidShape.rTR
            }
            PathCubic {
                control1X: liquidShape.trx
                control1Y: liquidShape.try_ + liquidShape.rTR + ((liquidShape.bry - liquidShape.rBR) - (liquidShape.try_ + liquidShape.rTR)) * 0.42
                control2X: liquidShape.brx
                control2Y: liquidShape.bry - liquidShape.rBR - ((liquidShape.bry - liquidShape.rBR) - (liquidShape.try_ + liquidShape.rTR)) * 0.42
                x: liquidShape.brx; y: liquidShape.bry - liquidShape.rBR
            }
            PathCubic {
                control1X: liquidShape.brx; control1Y: liquidShape.bry - liquidShape.rBR * (1.0 - liquidShape.k)
                control2X: liquidShape.brx - liquidShape.rBR * (1.0 - liquidShape.k); control2Y: liquidShape.bry
                x: liquidShape.brx - liquidShape.rBR; y: liquidShape.bry
            }
            PathLine { x: liquidShape.blx + liquidShape.rBL; y: liquidShape.bly }
            PathCubic {
                control1X: liquidShape.blx + liquidShape.rBL * (1.0 - liquidShape.k); control1Y: liquidShape.bly
                control2X: liquidShape.blx; control2Y: liquidShape.bly - liquidShape.rBL * (1.0 - liquidShape.k)
                x: liquidShape.blx; y: liquidShape.bly - liquidShape.rBL
            }
            PathCubic {
                control1X: liquidShape.blx
                control1Y: liquidShape.bly - liquidShape.rBL - ((liquidShape.bly - liquidShape.rBL) - (liquidShape.tly + liquidShape.rTL)) * 0.42
                control2X: liquidShape.tlx
                control2Y: liquidShape.tly + liquidShape.rTL + ((liquidShape.bly - liquidShape.rBL) - (liquidShape.tly + liquidShape.rTL)) * 0.42
                x: liquidShape.tlx; y: liquidShape.tly + liquidShape.rTL
            }
            PathCubic {
                control1X: liquidShape.tlx; control1Y: liquidShape.tly + liquidShape.rTL * (1.0 - liquidShape.k)
                control2X: liquidShape.tlx + liquidShape.rTL * (1.0 - liquidShape.k); control2Y: liquidShape.tly
                x: liquidShape.tlx + liquidShape.rTL; y: liquidShape.tly
            }
        }

        ShapePath {
            strokeWidth: 1.35 + (root.trailStrength * 0.75)
            strokeColor: Theme.mix(Theme.alpha(Theme.accent, 0.65), Theme.accent, root.trailStrength)

            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: liquidShape.h
                GradientStop { position: 0.0; color: Theme.alpha(Theme.surface, 0.98) }
                GradientStop { position: 0.52; color: Theme.mix(Theme.alpha(Theme.background, 0.96), Theme.accent, 0.10 + 0.14 * root.trailStrength) }
                GradientStop { position: 1.0; color: Theme.alpha(Theme.background, 0.92) }
            }

            startX: liquidShape.tlx + liquidShape.rTL; startY: liquidShape.tly
            PathLine { x: liquidShape.trx - liquidShape.rTR; y: liquidShape.try_ }
            PathCubic {
                control1X: liquidShape.trx - liquidShape.rTR * (1.0 - liquidShape.k); control1Y: liquidShape.try_
                control2X: liquidShape.trx; control2Y: liquidShape.try_ + liquidShape.rTR * (1.0 - liquidShape.k)
                x: liquidShape.trx; y: liquidShape.try_ + liquidShape.rTR
            }
            PathCubic {
                control1X: liquidShape.trx
                control1Y: liquidShape.try_ + liquidShape.rTR + ((liquidShape.bry - liquidShape.rBR) - (liquidShape.try_ + liquidShape.rTR)) * 0.42
                control2X: liquidShape.brx
                control2Y: liquidShape.bry - liquidShape.rBR - ((liquidShape.bry - liquidShape.rBR) - (liquidShape.try_ + liquidShape.rTR)) * 0.42
                x: liquidShape.brx; y: liquidShape.bry - liquidShape.rBR
            }
            PathCubic {
                control1X: liquidShape.brx; control1Y: liquidShape.bry - liquidShape.rBR * (1.0 - liquidShape.k)
                control2X: liquidShape.brx - liquidShape.rBR * (1.0 - liquidShape.k); control2Y: liquidShape.bry
                x: liquidShape.brx - liquidShape.rBR; y: liquidShape.bry
            }
            PathLine { x: liquidShape.blx + liquidShape.rBL; y: liquidShape.bly }
            PathCubic {
                control1X: liquidShape.blx + liquidShape.rBL * (1.0 - liquidShape.k); control1Y: liquidShape.bly
                control2X: liquidShape.blx; control2Y: liquidShape.bly - liquidShape.rBL * (1.0 - liquidShape.k)
                x: liquidShape.blx; y: liquidShape.bly - liquidShape.rBL
            }
            PathCubic {
                control1X: liquidShape.blx
                control1Y: liquidShape.bly - liquidShape.rBL - ((liquidShape.bly - liquidShape.rBL) - (liquidShape.tly + liquidShape.rTL)) * 0.42
                control2X: liquidShape.tlx
                control2Y: liquidShape.tly + liquidShape.rTL + ((liquidShape.bly - liquidShape.rBL) - (liquidShape.tly + liquidShape.rTL)) * 0.42
                x: liquidShape.tlx; y: liquidShape.tly + liquidShape.rTL
            }
            PathCubic {
                control1X: liquidShape.tlx; control1Y: liquidShape.tly + liquidShape.rTL * (1.0 - liquidShape.k)
                control2X: liquidShape.tlx + liquidShape.rTL * (1.0 - liquidShape.k); control2Y: liquidShape.tly
                x: liquidShape.tlx + liquidShape.rTL; y: liquidShape.tly
            }
        }

        ShapePath {
            strokeWidth: 0; strokeColor: "transparent"
            fillGradient: LinearGradient {
                x1: 0; y1: 1.5; x2: 0; y2: Math.max(4.0, liquidShape.h * 0.56)
                GradientStop { position: 0.0; color: Theme.alpha("#ffffff", 0.24 + 0.14 * root.trailStrength) }
                GradientStop { position: 0.45; color: Theme.alpha(Theme.accent, 0.12 + 0.08 * root.trailStrength) }
                GradientStop { position: 1.0; color: "transparent" }
            }
            startX: Math.min(liquidShape.w * 0.48, liquidShape.tlx + liquidShape.rTL + 2.0)
            startY: liquidShape.tly + 2.0
            PathLine { x: Math.max(liquidShape.w * 0.52, liquidShape.trx - liquidShape.rTR - 2.0); y: liquidShape.try_ + 2.0 }
            PathCubic {
                control1X: liquidShape.trx - 2.0; control1Y: liquidShape.try_ + 2.0
                control2X: liquidShape.trx - 2.0; control2Y: Math.max(liquidShape.try_ + 3.0, liquidShape.h * 0.48)
                x: liquidShape.trx - 3.0; y: Math.max(liquidShape.try_ + 4.0, liquidShape.h * 0.52)
            }
            PathQuad {
                controlX: liquidShape.w * 0.5; controlY: Math.max(liquidShape.tly + 3.0, liquidShape.h * 0.36)
                x: liquidShape.tlx + 3.0; y: Math.max(liquidShape.tly + 4.0, liquidShape.h * 0.52)
            }
            PathCubic {
                control1X: liquidShape.tlx + 2.0; control1Y: Math.max(liquidShape.tly + 3.0, liquidShape.h * 0.48)
                control2X: liquidShape.tlx + 2.0; control2Y: liquidShape.tly + 2.0
                x: Math.min(liquidShape.w * 0.48, liquidShape.tlx + liquidShape.rTL + 2.0)
                y: liquidShape.tly + 2.0
            }
        }
    }

    // Wet-looking top highlight (resting).
    Rectangle {
        visible: !root.traveling
        anchors.fill: droplet
        anchors.margins: 1
        radius: Math.max(0, droplet.radius - 1)
        color: "transparent"

        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Theme.alpha(Theme.foreground, 0.11) }
            GradientStop { position: 0.34; color: "transparent" }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    // Fine inner rim to keep the glass edge readable on bright wallpapers.
    Rectangle {
        visible: !root.traveling
        anchors.fill: droplet
        anchors.margins: 1
        radius: Math.max(0, droplet.radius - 1)
        color: "transparent"
        border.width: 1
        border.color: Theme.alpha(Theme.foreground, 0.045)
    }

    // ── Resting content ────────────────────────────────────────────────────
    // Hidden during the whole journey, revealed only after the elastic settle.
    Item {
        id: content
        anchors.fill: parent
        clip: true
        opacity: root.contentOpacity
        visible: root.contentOpacity > 0.001

        Row {
            anchors.centerIn: parent
            spacing: 10

            Rectangle {
                width: 7
                height: 7
                radius: 3.5
                color: Theme.accent
                anchors.verticalCenter: parent.verticalCenter

                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    running: true
                    NumberAnimation {
                        to: 0.35
                        duration: 1250
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 1.0
                        duration: 1250
                        easing.type: Easing.InOutSine
                    }
                }
            }

            Text {
                text: "Perimeter Island"
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.foreground
                font.family: "Outfit"
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.letterSpacing: 0.2
            }

            Rectangle {
                width: 1
                height: 14
                radius: 0.5
                color: Theme.alpha(Theme.foreground, 0.14)
                anchors.verticalCenter: parent.verticalCenter
            }

            Rectangle {
                width: badgeText.implicitWidth + 14
                height: 18
                radius: 9
                color: Theme.alpha(Theme.accent, 0.14)
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.22)
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: root.isBottom ? "BOTTOM" : "TOP"
                    color: Theme.accent
                    font.family: "Outfit"
                    font.pixelSize: 9
                    font.weight: Font.Bold
                    font.letterSpacing: 1.2
                }
            }
        }
    }

    // ── Input ──────────────────────────────────────────────────────────────
    HoverHandler {
        id: hoverHandler
    }

    MouseArea {
        anchors.fill: parent
        enabled: !root.traveling
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton
        onClicked: root.togglePosition()
    }
}
