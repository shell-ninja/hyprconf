import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import ".."

Pill {
    id: rootPill
    clickable: true
    hPad: 8
    spacing: 6

    readonly property var activePlayer: {
        var players = (Mpris.players && Mpris.players.values) ? Mpris.players.values : []
        for (var i = 0; i < players.length; i++) {
            var p = players[i]
            if (p && p.playbackState === MprisPlaybackState.Playing) return p
        }
        return (typeof bar !== "undefined" && bar) ? bar.player : null
    }
    readonly property bool isMediaPlaying: {
        var players = (Mpris.players && Mpris.players.values) ? Mpris.players.values : []
        for (var i = 0; i < players.length; i++) {
            var p = players[i]
            if (p && p.playbackState === MprisPlaybackState.Playing) return true
        }
        return false
    }

    property bool isSinkPlaying: false
    property bool hasRealAudio: false
    readonly property bool shouldRunCava: rootPill.isMediaPlaying || rootPill.isSinkPlaying
    readonly property bool isPlaying: rootPill.isMediaPlaying || rootPill.hasRealAudio

    readonly property var settings: (typeof bar !== "undefined" && bar && bar.widgetSettings && bar.widgetSettings.visualizer) ? bar.widgetSettings.visualizer : ({})
    readonly property int barCount: (settings.bars !== undefined) ? Math.max(4, Math.min(16, parseInt(settings.bars, 10))) : 8
    readonly property real barW: (settings.bar_width !== undefined) ? Math.max(2.0, Math.min(6.0, parseFloat(settings.bar_width))) : 3.0
    readonly property real barGap: (settings.spacing !== undefined) ? Math.max(1.5, Math.min(6.0, parseFloat(settings.spacing))) : 2.5
    readonly property string vizMode: settings.alignment || "bottom" // "bottom" (upwards), "center", "top"
    readonly property bool hideWhenIdle: !!settings.hide_when_idle
    readonly property real maxH: 18

    readonly property bool widgetActive: !hideWhenIdle || rootPill.isPlaying || rootPill.isSinkPlaying
    visible: widgetActive
    implicitWidth: widgetActive ? (vizContainer.implicitWidth + hPad * 2) : 0

    // Detect non-MPRIS audio playback (browsers without active MPRIS focus, games, voice calls, etc.)
    Timer {
        id: sinkCheckTimer
        interval: 1500
        repeat: true
        triggeredOnStart: true
        running: !rootPill.isMediaPlaying
        onTriggered: {
            if (!sinkCheckProc.running) sinkCheckProc.running = true
        }
    }

    Process {
        id: sinkCheckProc
        command: ["bash", "-c", "pactl list sinks short 2>/dev/null | grep -q RUNNING && echo 1 || echo 0"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                if (data && data.trim().length > 0) {
                    rootPill.isSinkPlaying = (data.trim() === "1")
                }
            }
        }
    }

    Timer {
        id: cavaSilenceTimer
        interval: 900
        repeat: false
        onTriggered: rootPill.hasRealAudio = false
    }

    Timer {
        id: cavaRestartTimer
        interval: 1000
        repeat: false
        onTriggered: {
            if (rootPill.shouldRunCava && !cavaProc.running) {
                cavaProc.running = true
            }
        }
    }

    Process {
        id: cavaProc
        command: [
            "sh", "-c",
            "mkdir -p \"$HOME/.local/share/hyprconf/.cache\"; " +
            "conf=\"$HOME/.local/share/hyprconf/.cache/cava-island.conf\"; " +
            "if [ ! -f \"$conf\" ]; then " +
            "  if [ -f \"$HOME/.hyprconf/hypr/.cache/cava-island.conf\" ]; then " +
            "    conf=\"$HOME/.hyprconf/hypr/.cache/cava-island.conf\"; " +
            "  else " +
            "    printf '[general]\\nbars = 16\\nframerate = 30\\nautosens = 1\\n\\n[input]\\nmethod = pulse\\nsource = auto\\n\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = 100\\nbar_delimiter = 59\\nframe_delimiter = 10\\n' > \"$conf\"; " +
            "  fi; " +
            "fi; " +
            "exec cava -p \"$conf\""
        ]
        running: rootPill.shouldRunCava
        onRunningChanged: {
            if (!running) {
                vizContainer.needsDecay = true
            }
        }
        onExited: {
            if (rootPill.shouldRunCava) {
                cavaRestartTimer.restart()
            }
        }
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                if (!data || data.length === 0) return
                var str = data.trim()
                if (str.length === 0) return
                var parts = (str.indexOf(";") !== -1) ? str.split(";") : str.split(/\s+/)
                var parsed = []
                var sum = 0
                for (var i = 0; i < parts.length && parsed.length < 16; i++) {
                    var tok = parts[i].trim()
                    if (tok.length === 0) continue
                    var raw = parseInt(tok, 10)
                    var val = isNaN(raw) ? 0.0 : Math.max(0.0, Math.min(1.0, raw / 100.0))
                    parsed.push(val)
                    sum += val
                }
                if (parsed.length < 4) return

                if (sum > 0.015) {
                    rootPill.hasRealAudio = true
                    cavaSilenceTimer.restart()
                }
                vizContainer.updateFromCava(parsed, sum > 0.015)
            }
        }
    }

    Item {
        id: vizContainer
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: barCount * barW + (barCount - 1) * barGap
        implicitHeight: rootPill.maxH
        height: rootPill.maxH
        property var barHeights: []
        property bool needsDecay: false

        function resetBars() {
            var arr = []
            for (var i = 0; i < rootPill.barCount; i++) arr.push(3.0)
            barHeights = arr
            needsDecay = false
        }

        function sampleCava(u, arr) {
            if (!arr || arr.length === 0) return 0.0
            var maxIdx = arr.length - 1
            var fIdx = Math.max(0.0, Math.min(maxIdx, u * maxIdx))
            var idx0 = Math.floor(fIdx)
            var idx1 = Math.min(maxIdx, idx0 + 1)
            var frac = fIdx - idx0
            var v0 = (arr[idx0] !== undefined) ? arr[idx0] : 0.0
            var v1 = (arr[idx1] !== undefined) ? arr[idx1] : 0.0
            return v0 * (1.0 - frac) + v1 * frac
        }

        function updateFromCava(spectrum, activeAudio) {
            var count = rootPill.barCount
            var cur = barHeights || []
            var next = []
            var moving = false

            for (var i = 0; i < count; i++) {
                var tgtH = 3.0
                if (activeAudio) {
                    var u = (count > 1) ? (i / (count - 1.0)) : 0.0
                    var rawVal = sampleCava(u, spectrum)
                    var curved = Math.pow(Math.min(1.0, rawVal * 1.25), 0.85)
                    tgtH = 3.0 + (rootPill.maxH - 3.0) * curved
                }
                var curH = (i < cur.length && !isNaN(cur[i])) ? cur[i] : 3.0
                var alpha = (tgtH > curH) ? 0.72 : 0.34
                var h = curH + (tgtH - curH) * alpha
                if (h < 3.0) h = 3.0
                if (h > rootPill.maxH) h = rootPill.maxH
                if (Math.abs(h - 3.0) > 0.08) moving = true
                next.push(h)
            }
            barHeights = next
            needsDecay = !activeAudio && moving
        }

        Component.onCompleted: resetBars()

        Connections {
            target: rootPill
            function onBarCountChanged() {
                vizContainer.resetBars()
            }
        }

        Timer {
            id: decayTimer
            interval: 33
            repeat: true
            running: !cavaProc.running && vizContainer.needsDecay
            onTriggered: vizContainer.updateFromCava([], false)
        }

        Row {
            anchors.fill: parent
            spacing: rootPill.barGap

            Repeater {
                model: rootPill.barCount
                Item {
                    required property int index
                    width: rootPill.barW
                    height: rootPill.maxH

                    Rectangle {
                        id: vizBar
                        width: parent.width
                        radius: width / 2
                        y: (rootPill.vizMode === "top") ? 0 : ((rootPill.vizMode === "center") ? (parent.height - height) / 2 : (parent.height - height))

                        color: rootPill.hovered
                            ? Theme.accent
                            : (rootPill.isPlaying ? ((index % 2 === 0) ? Theme.accent : Theme.secondary) : Theme.alpha(Theme.foreground, 0.30))

                        height: (index < vizContainer.barHeights.length) ? vizContainer.barHeights[index] : 3.0

                        Behavior on color {
                            ColorAnimation { duration: 180 }
                        }
                    }
                }
            }
        }
    }

    onClicked: {
        if (rootPill.activePlayer) {
            rootPill.activePlayer.togglePlaying()
        }
    }
}
