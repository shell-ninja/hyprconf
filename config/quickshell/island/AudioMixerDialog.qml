import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "."

Item {
    id: root

    anchors.fill: parent
    z: 100
    visible: opacity > 0.001
    opacity: isOpen ? 1.0 : 0.0
    enabled: isOpen

    property bool isOpen: false
    property var sinks: []
    property var sources: []
    property var appStreams: []

    signal closed()
    signal masterVolumeUpdated(int vol, bool muted)

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string arrowLeftSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="19" y1="12" x2="5" y2="12"/><polyline points="12 19 5 12 12 5"/></svg>')
    readonly property string refreshSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.5 2v6h-6M21.34 15.57a10 10 0 1 1-.57-8.38l5.67-5.67"/></svg>')
    readonly property string speakerSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14M15.54 8.46a5 5 0 0 1 0 7.07"/></svg>')
    readonly property string muteSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#ef4444" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line x1="23" y1="9" x2="17" y2="15"/><line x1="17" y1="9" x2="23" y2="15"/></svg>')
    readonly property string micSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.primary + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 1a3 3 0 0 0-3 3v8a3 3 0 0 0 6 0V4a3 3 0 0 0-3-3z"/><path d="M19 10v2a7 7 0 0 1-14 0v-2"/><line x1="12" y1="19" x2="12" y2="23"/><line x1="8" y1="23" x2="16" y2="23"/></svg>')
    readonly property string checkSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>')
    readonly property string appAudioSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#06b6d4" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/></svg>')

    readonly property string pollPyScript: "
import json, re, subprocess
def run(cmd):
    try:
        return subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True).stdout
    except Exception:
        return ''
def vol_pct(vobj):
    if not isinstance(vobj, dict): return 50
    vals = []
    for ch in vobj.values():
        m = re.search(r'(\\d+)%', str(ch.get('value_percent', '')))
        if m: vals.append(int(m.group(1)))
    return round(sum(vals)/len(vals)) if vals else 50
def jload(args):
    raw = run(args)
    try: return json.loads(raw) if raw.strip() else []
    except Exception: return []
def_sink = run(['pactl', 'get-default-sink']).strip()
def_src = run(['pactl', 'get-default-source']).strip()
sinks = []
for s in jload(['pactl', '-f', 'json', 'list', 'sinks']):
    sinks.append({
        'index': s.get('index', 0),
        'name': s.get('name', ''),
        'desc': s.get('description') or s.get('name', 'Output'),
        'volume': vol_pct(s.get('volume', {})),
        'muted': bool(s.get('mute', False)),
        'isDefault': (s.get('name', '') == def_sink)
    })
sources = []
for src in jload(['pactl', '-f', 'json', 'list', 'sources']):
    if '.monitor' in src.get('name', ''): continue
    sources.append({
        'index': src.get('index', 0),
        'name': src.get('name', ''),
        'desc': src.get('description') or src.get('name', 'Microphone'),
        'volume': vol_pct(src.get('volume', {})),
        'muted': bool(src.get('mute', False)),
        'isDefault': (src.get('name', '') == def_src)
    })
streams = []
for si in jload(['pactl', '-f', 'json', 'list', 'sink-inputs']):
    props = si.get('properties', {})
    app = props.get('application.name') or props.get('media.name') or 'Audio Stream'
    media = props.get('media.name') or ''
    streams.append({
        'index': si.get('index', 0),
        'app': app,
        'media': media if media != app else '',
        'volume': vol_pct(si.get('volume', {})),
        'muted': bool(si.get('mute', False))
    })
print(json.dumps({'sinks': sinks, 'sources': sources, 'streams': streams}))
"

    Process {
        id: pollProc
        command: ["python3", "-c", root.pollPyScript]
        stdout: StdioCollector {
            onTextChanged: {
                if (!text || !text.trim()) return
                try {
                    var parsed = JSON.parse(text.trim())
                    root.sinks = parsed.sinks || []
                    root.sources = parsed.sources || []
                    root.appStreams = parsed.streams || []
                    for (var i = 0; i < root.sinks.length; i++) {
                        if (root.sinks[i].isDefault) {
                            root.masterVolumeUpdated(root.sinks[i].volume, root.sinks[i].muted)
                            break
                        }
                    }
                } catch(e) {}
            }
        }
    }

    Process {
        id: cmdProc
        onExited: root.refreshAudio()
    }

    function refreshAudio() {
        if (!pollProc.running) pollProc.running = true
    }

    function runPactl(args) {
        Quickshell.execDetached(args)
        delayRefresh.restart()
    }

    Timer {
        id: delayRefresh
        interval: 120
        repeat: false
        onTriggered: root.refreshAudio()
    }

    function open() {
        isOpen = true
        refreshAudio()
    }

    function close() {
        isOpen = false
        closed()
    }

    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Theme.alpha(Theme.surface, 0.96)
        border.color: Theme.alpha(Theme.accent, 0.35)
        border.width: 1
        clip: true

        GlassRim { horizontalInset: 18; peakOpacity: 0.75 }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 14
                    color: backMouse.containsMouse ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.foreground, 0.08)
                    border.width: 1
                    border.color: backMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)
                    Image { anchors.centerIn: parent; width: 14; height: 14; sourceSize: Qt.size(28, 28); source: root.arrowLeftSvg }
                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: "AUDIO MIXER"
                        font.family: "Outfit"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        font.letterSpacing: 1.0
                        color: Theme.foreground
                    }
                    Text {
                        text: root.sinks.length + " outputs · " + root.appStreams.length + " active streams"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 9
                        color: Theme.muted
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 14
                    color: refMouse.containsMouse ? Theme.alpha(Theme.accent, 0.20) : Theme.alpha(Theme.foreground, 0.08)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.12)
                    Image { anchors.centerIn: parent; width: 13; height: 13; sourceSize: Qt.size(26, 26); source: root.refreshSvg }
                    MouseArea {
                        id: refMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refreshAudio()
                    }
                }
            }

            // Scrollable Mixer Content
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: mixerCol.height
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                Column {
                    id: mixerCol
                    width: parent.width
                    spacing: 10

                    // ── OUTPUT DEVICES (SINKS) ─────────────────────────────
                    Text {
                        text: "OUTPUT DEVICES"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                        color: Theme.muted
                    }

                    Repeater {
                        model: root.sinks
                        delegate: Rectangle {
                            width: mixerCol.width
                            height: 58
                            radius: 11
                            color: modelData.isDefault ? Theme.alpha(Theme.accent, 0.14) : Theme.alpha(Theme.background, 0.50)
                            border.width: 1
                            border.color: modelData.isDefault ? Theme.alpha(Theme.accent, 0.45) : Theme.alpha(Theme.foreground, 0.08)

                            Column {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 5

                                RowLayout {
                                    width: parent.width
                                    spacing: 6

                                    Image {
                                        Layout.preferredWidth: 13
                                        Layout.preferredHeight: 13
                                        sourceSize: Qt.size(26, 26)
                                        source: modelData.muted ? root.muteSvg : root.speakerSvg
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.runPactl(["pactl", "set-sink-mute", modelData.name, "toggle"])
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.desc
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        font.weight: modelData.isDefault ? Font.DemiBold : Font.Medium
                                        color: Theme.foreground
                                        elide: Text.ElideRight
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.runPactl(["pactl", "set-default-sink", modelData.name])
                                        }
                                    }

                                    Image {
                                        visible: Boolean(modelData.isDefault)
                                        Layout.preferredWidth: 12
                                        Layout.preferredHeight: 12
                                        sourceSize: Qt.size(24, 24)
                                        source: root.checkSvg
                                    }

                                    Text {
                                        text: modelData.muted ? "MUTE" : (modelData.volume + "%")
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: modelData.muted ? "#ef4444" : Theme.accent
                                    }
                                }

                                // Slim horizontal track bar
                                Rectangle {
                                    width: parent.width
                                    height: 8
                                    radius: 4
                                    color: Theme.alpha(Theme.foreground, 0.12)
                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        radius: 4
                                        width: parent.width * Math.max(0.0, Math.min(1.0, modelData.volume / 100.0))
                                        color: modelData.muted ? Theme.muted : Theme.accent
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onPressed: function(m) {
                                            var pct = Math.round(Math.max(0, Math.min(100, (m.x / width) * 100)))
                                            root.runPactl(["pactl", "set-sink-volume", modelData.name, pct + "%"])
                                        }
                                        onPositionChanged: function(m) {
                                            if (pressed) {
                                                var pct = Math.round(Math.max(0, Math.min(100, (m.x / width) * 100)))
                                                root.runPactl(["pactl", "set-sink-volume", modelData.name, pct + "%"])
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── MICROPHONE INPUTS (SOURCES) ─────────────────────────
                    Text {
                        visible: root.sources.length > 0
                        text: "MICROPHONE INPUT"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                        color: Theme.muted
                    }

                    Repeater {
                        model: root.sources
                        delegate: Rectangle {
                            width: mixerCol.width
                            height: 54
                            radius: 11
                            color: Theme.alpha(Theme.background, 0.50)
                            border.width: 1
                            border.color: modelData.isDefault ? Theme.alpha(Theme.primary, 0.35) : Theme.alpha(Theme.foreground, 0.08)

                            Column {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 5

                                RowLayout {
                                    width: parent.width
                                    spacing: 6
                                    Image {
                                        Layout.preferredWidth: 13
                                        Layout.preferredHeight: 13
                                        sourceSize: Qt.size(26, 26)
                                        source: root.micSvg
                                        opacity: modelData.muted ? 0.45 : 1.0
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.runPactl(["pactl", "set-source-mute", modelData.name, "toggle"])
                                        }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.desc
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        color: Theme.foreground
                                        elide: Text.ElideRight
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.runPactl(["pactl", "set-default-source", modelData.name])
                                        }
                                    }
                                    Text {
                                        text: modelData.muted ? "MUTE" : (modelData.volume + "%")
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: modelData.muted ? "#ef4444" : Theme.primary
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 7
                                    radius: 3.5
                                    color: Theme.alpha(Theme.foreground, 0.12)
                                    Rectangle {
                                        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; radius: 3.5
                                        width: parent.width * Math.max(0.0, Math.min(1.0, modelData.volume / 100.0))
                                        color: modelData.muted ? Theme.muted : Theme.primary
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onPressed: function(m) {
                                            var pct = Math.round(Math.max(0, Math.min(100, (m.x / width) * 100)))
                                            root.runPactl(["pactl", "set-source-volume", modelData.name, pct + "%"])
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── APPLICATION STREAMS ────────────────────────────────
                    Text {
                        text: "APPLICATION STREAMS"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                        color: Theme.muted
                    }

                    Text {
                        visible: root.appStreams.length === 0
                        text: "No active audio playback streams."
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: Theme.alpha(Theme.foreground, 0.50)
                    }

                    Repeater {
                        model: root.appStreams
                        delegate: Rectangle {
                            width: mixerCol.width
                            height: 54
                            radius: 11
                            color: Theme.alpha(Theme.background, 0.50)
                            border.width: 1
                            border.color: Theme.alpha("#06b6d4", 0.25)

                            Column {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 5

                                RowLayout {
                                    width: parent.width
                                    spacing: 6
                                    Image {
                                        Layout.preferredWidth: 13
                                        Layout.preferredHeight: 13
                                        sourceSize: Qt.size(26, 26)
                                        source: modelData.muted ? root.muteSvg : root.appAudioSvg
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.runPactl(["pactl", "set-sink-input-mute", String(modelData.index), "toggle"])
                                        }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.app + (modelData.media ? (" · " + modelData.media) : "")
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        color: Theme.foreground
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: modelData.muted ? "MUTE" : (modelData.volume + "%")
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: modelData.muted ? "#ef4444" : "#06b6d4"
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 7
                                    radius: 3.5
                                    color: Theme.alpha(Theme.foreground, 0.12)
                                    Rectangle {
                                        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; radius: 3.5
                                        width: parent.width * Math.max(0.0, Math.min(1.0, modelData.volume / 100.0))
                                        color: modelData.muted ? Theme.muted : "#06b6d4"
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onPressed: function(m) {
                                            var pct = Math.round(Math.max(0, Math.min(100, (m.x / width) * 100)))
                                            root.runPactl(["pactl", "set-sink-input-volume", String(modelData.index), pct + "%"])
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
}
