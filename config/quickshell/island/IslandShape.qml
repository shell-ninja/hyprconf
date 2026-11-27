import QtQuick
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

    // Perimeter travel: while the island is morphing into the water droplet the
    // radius must follow the controller exactly, with no tween lag.
    property bool travelling: false
    property real travelRadius: 18

    // Motion blur during the trip: offset (pixels) of the ghost echoes behind
    // the body plus an overall strength (0..1) that scales their opacity.
    property real trailX: 0
    property real trailY: 0
    property real trailStrength: 0

    property color fillColor: Theme.alpha(Theme.background, 0.84)
    property color strokeColor: Theme.alpha(Theme.accent, 0.45)
    property real strokeWidth: 1.5

    width: totalWidth
    height: animatedHeight
    clip: false

    // Main Obsidian Shape with Futuristic Liquid & Photonic Travel Wake
    Item {
        id: shapeClipContainer
        anchors.fill: parent

        // Photonic Ghost Wake: tapered obsidian-accent echoes with luminous rim
        // following velocity vector behind the travelling droplet.
        Repeater {
            model: 6

            Rectangle {
                required property int index
                readonly property real fraction: (index + 1) / 6.0
                readonly property real decay: 1.0 - (index / 6.0)

                anchors.fill: parent
                z: -1 - index
                visible: root.trailStrength > 0.015
                color: Theme.mix(root.fillColor, Theme.accent, 0.24 * decay)
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.42 * decay * root.trailStrength)
                opacity: root.trailStrength * (0.28 * decay * decay + 0.04)
                radius: bgCard.radius
                scale: 1.0 - (0.045 * (index + 1) * root.trailStrength)
                transform: Translate {
                    x: root.trailX * fraction
                    y: root.trailY * fraction
                }
            }
        }

        // Subtle outer ambient plasma aura active only while kinetic travel occurs
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            z: -1
            visible: root.travelling && root.trailStrength > 0.02
            radius: bgCard.radius + 3
            color: "transparent"
            border.width: 1.5
            border.color: Theme.alpha(Theme.accent, 0.28 * root.trailStrength)
        }

        Rectangle {
            id: bgCard
            color: root.travelling
                ? Theme.mix(root.fillColor, Theme.surface, 0.18 + 0.22 * root.trailStrength)
                : root.fillColor
            border.color: {
                if (root.travelling) return Theme.mix(Theme.alpha(Theme.accent, 0.62), Theme.accent, root.trailStrength)
                if (root.isExpanded) return root.strokeColor
                if (root.islandStyle === "minimal_rail") return Theme.alpha(Theme.foreground, 0.16)
                if (root.islandStyle === "orbital") return Theme.alpha(Theme.accent, 0.55)
                return Theme.alpha(Theme.accent, 0.44)
            }
            border.width: {
                if (root.travelling) return 1.2 + (root.trailStrength * 0.9)
                if (root.isExpanded) return root.strokeWidth
                if (root.islandStyle === "minimal_rail") return 1.0
                if (root.islandStyle === "orbital") return 1.2
                return 1.1
            }

            anchors.fill: parent
            clip: true

            radius: {
                if (root.travelling) return root.travelRadius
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

            // Liquid Obsidian Internal Meniscus Specular Highlight (only in droplet flight)
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1.5
                radius: Math.max(0, bgCard.radius - 1.5)
                visible: root.travelling
                opacity: root.travelling ? (0.45 + 0.45 * root.trailStrength) : 0.0
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: Theme.alpha("#ffffff", 0.20) }
                    GradientStop { position: 0.35; color: Theme.alpha(Theme.accent, 0.10) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }
    }
}
