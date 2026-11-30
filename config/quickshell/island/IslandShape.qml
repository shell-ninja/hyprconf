import QtQuick
import QtQuick.Shapes
import "."

Item {
    id: root

    property string islandStyle: "prism_blade" // "prism_blade", "orbital", "minimal_rail"
    property bool isBottom: false
    property real animProgress: 0.0
    readonly property bool isExpanded: animProgress > 0.001

    property real totalWidth: 480
    property real animatedHeight: 485
    property real cornerRadius: 26

    // Perimeter travel: true while IslandTravel is animating geometry
    property bool travelling: false
    property real travelRadius: 18

    // Velocity-coupled wake offset (px opposite velocity) & strength (0..1)
    property real trailX: 0
    property real trailY: 0
    property real trailStrength: 0

    property color fillColor: Theme.alpha(Theme.background, 0.84)
    property color strokeColor: Theme.alpha(Theme.accent, 0.45)
    property real strokeWidth: 1.5

    width: totalWidth
    height: animatedHeight
    clip: false

    // Tracks resting capsule height at moment of departure so splat flattening adapts to any style
    property real _restHeight: 36
    property real _splashElapsed: 1.0
    property real _splashCooldown: 0.0
    property bool _splashActive: false
    property bool _splashNearBottom: false

    onTravellingChanged: {
        if (travelling) {
            _restHeight = Math.max(24, height)
            _splashActive = false
            _splashCooldown = 0
        } else {
            _splashActive = false
        }
    }

    // Detect which screen half the droplet currently occupies (top ceiling vs bottom floor)
    readonly property bool _nearBottom: (parent && parent.parent)
        ? ((parent.y + parent.height * 0.5) > (parent.parent.height * 0.5))
        : root.isBottom

    // Trigger splash spray micro-beads whenever droplet flattens hard into floor or ceiling
    onHeightChanged: {
        if (!root.travelling || _splashCooldown > 0) return
        if (width < 220 && height < _restHeight * 0.72 && width > height * 2.1) {
            _splashActive = true
            _splashElapsed = 0.0
            _splashCooldown = 0.14
            _splashNearBottom = _nearBottom
        }
    }

    FrameAnimation {
        running: root.travelling && (_splashActive || _splashCooldown > 0)
        onTriggered: {
            const dt = (frameTime && frameTime > 0.0005 && frameTime < 0.08) ? frameTime : (1.0 / 60.0)
            if (root._splashCooldown > 0) root._splashCooldown = Math.max(0, root._splashCooldown - dt)
            if (root._splashActive) {
                root._splashElapsed += dt
                if (root._splashElapsed >= 0.28) root._splashActive = false
            }
        }
    }

    // ── Instantaneous Organic Liquid / Jelly Silhouette Math ───────────────────
    readonly property real _aspect: height / Math.max(1.0, width)
    // Positive = teardrop head at BOTTOM (falling down); Negative = head at TOP (flying up)
    readonly property real _verticalTear: {
        if (!root.travelling || _aspect <= 1.15) return 0.0
        const amt = Math.min(1.0, (_aspect - 1.15) / 1.55) * Math.min(1.0, root.trailStrength * 1.15 + 0.42)
        return root.trailY <= 0.0 ? amt : -amt
    }
    // Positive = horizontal nose RIGHT; Negative = horizontal nose LEFT
    readonly property real _horizTear: {
        if (!root.travelling || _aspect >= 0.75 || Math.abs(root.trailX) < 1.8) return 0.0
        const stretch = (width / Math.max(1.0, height))
        const amt = Math.min(1.0, (stretch - 1.35) / 3.2) * Math.min(1.0, root.trailStrength * 1.15)
        return root.trailX < 0.0 ? amt : -amt
    }
    // Ground / ceiling splat flattening (0..1): flat contact foot on impact & gel compression cycles
    readonly property real _groundFlatten: {
        if (!root.travelling || height >= _restHeight * 0.94 || width < height * 1.15) return 0.0
        return Math.min(1.0, (_restHeight * 0.94 - height) / Math.max(4.0, _restHeight * 0.34))
    }

    Item {
        id: shapeClipContainer
        anchors.fill: parent

        // ── Photonic Liquid Wake Echoes ─────────────────────────────────────────
        Repeater {
            model: 6

            Rectangle {
                required property int index
                readonly property real fraction: (index + 1) / 6.0
                readonly property real decay: 1.0 - (index / 6.0)

                anchors.fill: parent
                z: -2 - index
                visible: root.travelling && root.trailStrength > 0.02
                color: Theme.mix(root.fillColor, Theme.accent, 0.24 * decay)
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.40 * decay * root.trailStrength)
                opacity: root.trailStrength * (0.26 * decay * decay + 0.03)
                radius: Math.min(width, height) * 0.5
                scale: 1.0 - (0.052 * (index + 1) * root.trailStrength)
                transform: Translate {
                    x: root.trailX * fraction
                    y: root.trailY * fraction
                }
            }
        }

        // ── Falling Satellite Micro-Beads Behind Teardrop Tail ──────────────────
        Repeater {
            model: 2

            Rectangle {
                required property int index
                readonly property bool showBead: root.travelling && Math.abs(root._verticalTear) > 0.58 && root.trailStrength > 0.30
                readonly property real sz: index === 0 ? 5.5 : 3.8
                readonly property real step: index === 0 ? 0.52 : 0.94

                visible: showBead
                width: sz
                height: sz
                radius: sz * 0.5
                x: root.width * 0.5 - sz * 0.5 + root.trailX * step
                y: (root._verticalTear > 0 ? (-sz * 0.5) : (root.height - sz * 0.5)) + root.trailY * step * 0.85
                z: -1
                color: Theme.mix(root.fillColor, Theme.accent, 0.55)
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.72)
                opacity: clampOpacity(root.trailStrength * (0.85 - index * 0.28))

                function clampOpacity(v) { return Math.max(0.0, Math.min(1.0, v)) }
            }
        }

        // ── Lateral Splash Micro-Droplets on Ground/Ceiling Impact ──────────────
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
                readonly property real baseSz: 6.0 - tier * 1.6
                readonly property real curSz: Math.max(0.5, baseSz * (1.0 - tNorm * 0.78))

                visible: root.travelling && root._splashActive && tNorm < 1.0
                width: curSz
                height: curSz
                radius: curSz * 0.5
                x: (sideSign < 0 ? 0 : root.width) + sideSign * reachX - curSz * 0.5
                y: root._splashNearBottom
                    ? (root.height - curSz - hopH)
                    : hopH
                color: Theme.mix(Theme.accent, "#ffffff", 0.25)
                border.width: 0.8
                border.color: Theme.alpha("#ffffff", 0.55)
                opacity: Math.max(0.0, 1.0 - tNorm * tNorm)
            }
        }

        // ── Docked & Expanded Obsidian Pill (100% Pixel-Identical When Resting) ─
        Rectangle {
            id: bgCard
            visible: !root.travelling
            color: root.fillColor
            border.color: {
                if (root.isExpanded) return root.strokeColor
                if (root.islandStyle === "minimal_rail") return Theme.alpha(Theme.foreground, 0.16)
                if (root.islandStyle === "orbital") return Theme.alpha(Theme.accent, 0.55)
                return Theme.alpha(Theme.accent, 0.44)
            }
            border.width: {
                if (root.isExpanded) return root.strokeWidth
                if (root.islandStyle === "minimal_rail") return 1.0
                if (root.islandStyle === "orbital") return 1.2
                return 1.1
            }

            anchors.fill: parent
            clip: true

            radius: {
                if (root.isExpanded) return root.cornerRadius
                if (root.islandStyle === "minimal_rail") return 16
                if (root.islandStyle === "orbital") return 17
                return 11
            }

            Behavior on border.color { ColorAnimation { duration: 180 } }
            Behavior on color { ColorAnimation { duration: 180 } }
            Behavior on radius {
                enabled: !root.travelling
                NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
            }
        }

        // ── Organic GPU Curve-Rendered Liquid Drop / Gelatin Blob (In-Flight Only) ─
        Shape {
            id: liquidShape
            anchors.fill: parent
            visible: root.travelling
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

            readonly property real baseR: Math.max(2.0, root.travelRadius)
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

            // Ambient plasma outer rim halo around liquid body
            ShapePath {
                strokeWidth: 3.0
                strokeColor: Theme.alpha(Theme.accent, 0.20 * root.trailStrength)
                fillColor: "transparent"

                startX: liquidShape.tlx + liquidShape.rTL
                startY: liquidShape.tly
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

            // Main Obsidian Viscous Liquid / Jelly Body
            ShapePath {
                strokeWidth: 1.35 + (root.trailStrength * 0.75)
                strokeColor: Theme.mix(Theme.alpha(Theme.accent, 0.65), Theme.accent, root.trailStrength)

                fillGradient: LinearGradient {
                    x1: 0; y1: 0
                    x2: 0; y2: liquidShape.h
                    GradientStop {
                        position: 0.0
                        color: Theme.mix(root.fillColor, Theme.surface, 0.34 + 0.18 * root.trailStrength)
                    }
                    GradientStop {
                        position: 0.45
                        color: Theme.mix(root.fillColor, Theme.accent, 0.08 + 0.14 * root.trailStrength)
                    }
                    GradientStop {
                        position: 1.0
                        color: Theme.mix(root.fillColor, Theme.background, 0.25)
                    }
                }

                startX: liquidShape.tlx + liquidShape.rTL
                startY: liquidShape.tly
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

            // Internal Hydrodynamic Specular Caustic / Wet Meniscus Glint
            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"

                fillGradient: LinearGradient {
                    x1: 0; y1: 1.5
                    x2: 0; y2: Math.max(4.0, liquidShape.h * 0.56)
                    GradientStop { position: 0.0; color: Theme.alpha("#ffffff", 0.24 + 0.14 * root.trailStrength) }
                    GradientStop { position: 0.45; color: Theme.alpha(Theme.accent, 0.12 + 0.08 * root.trailStrength) }
                    GradientStop { position: 1.0; color: "transparent" }
                }

                startX: Math.min(liquidShape.w * 0.48, liquidShape.tlx + liquidShape.rTL + 2.0)
                startY: liquidShape.tly + 2.0
                PathLine {
                    x: Math.max(liquidShape.w * 0.52, liquidShape.trx - liquidShape.rTR - 2.0)
                    y: liquidShape.try_ + 2.0
                }
                PathCubic {
                    control1X: liquidShape.trx - 2.0; control1Y: liquidShape.try_ + 2.0
                    control2X: liquidShape.trx - 2.0; control2Y: Math.max(liquidShape.try_ + 3.0, liquidShape.h * 0.48)
                    x: liquidShape.trx - 3.0; y: Math.max(liquidShape.try_ + 4.0, liquidShape.h * 0.52)
                }
                PathQuad {
                    controlX: liquidShape.w * 0.5
                    controlY: Math.max(liquidShape.tly + 3.0, liquidShape.h * 0.36)
                    x: liquidShape.tlx + 3.0
                    y: Math.max(liquidShape.tly + 4.0, liquidShape.h * 0.52)
                }
                PathCubic {
                    control1X: liquidShape.tlx + 2.0; control1Y: Math.max(liquidShape.tly + 3.0, liquidShape.h * 0.48)
                    control2X: liquidShape.tlx + 2.0; control2Y: liquidShape.tly + 2.0
                    x: Math.min(liquidShape.w * 0.48, liquidShape.tlx + liquidShape.rTL + 2.0)
                    y: liquidShape.tly + 2.0
                }
            }
        }
    }
}
