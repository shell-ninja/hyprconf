import QtQuick

Item {
    id: root

    anchors.fill: parent
    z: 50

    property real cornerRadius: 14
    property real borderWidth: 1.75
    property real spotRadius: 145
    property real innerWash: 0.055
    property real proximityMargin: 24
    property color glowColor: "#64aac4"
    property bool spotlightEnabled: true

    readonly property bool _effectiveEnabled: root.spotlightEnabled && SpotlightConfig.qsElements
    property real _strength: (root._effectiveEnabled && hoverTracker.hovered) ? 1.0 : 0.0
    Behavior on _strength {
        NumberAnimation {
            duration: hoverTracker.hovered ? 110 : 210
            easing.type: Easing.OutCubic
        }
    }

    HoverHandler {
        id: hoverTracker
        enabled: root._effectiveEnabled && root.width > 4 && root.height > 4
        margin: root.proximityMargin
    }

    ShaderEffect {
        id: shaderOverlay
        anchors.fill: parent
        visible: root._effectiveEnabled && root.width > 4 && root.height > 4 && root._strength > 0.002

        readonly property real w: width
        readonly property real h: height
        readonly property real radius: root.cornerRadius
        readonly property real borderWidth: root.borderWidth
        readonly property real spotRadius: root.spotRadius
        readonly property real strength: root._strength
        readonly property real innerWash: root.innerWash
        readonly property color glowColor: root.glowColor
        readonly property vector4d mousePx: Qt.vector4d(
            hoverTracker.point.position.x,
            hoverTracker.point.position.y,
            0.0,
            0.0
        )

        vertexShader: Qt.resolvedUrl("spotlight.vert.qsb")
        fragmentShader: Qt.resolvedUrl("spotlight.frag.qsb")
    }
}
