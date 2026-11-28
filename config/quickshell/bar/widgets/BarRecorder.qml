import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

Pill {
    id: rootPill
    clickable: true
    hPad: 8
    spacing: 5

    readonly property var settings: (typeof bar !== "undefined" && bar && bar.widgetSettings && bar.widgetSettings.recorder) ? bar.widgetSettings.recorder : ({})
    readonly property bool showWhenIdle: settings.show_idle !== false

    readonly property string statePath: Quickshell.env("HOME") + "/.local/share/hyprconf/.cache/recorder_state.json"
    property bool isRecording: false
    property int startedAt: 0
    property int elapsedSec: 0
    property string backendName: "none"

    readonly property bool widgetActive: rootPill.isRecording || rootPill.showWhenIdle

    function parseState(raw) {
        if (!raw || !raw.trim()) return
        try {
            var s = JSON.parse(raw.trim())
            rootPill.isRecording = !!s.recording
            rootPill.startedAt = parseInt(s.started_at || 0, 10) || 0
            rootPill.backendName = String(s.backend || "none")
            if (typeof bar !== "undefined" && bar) {
                bar.recorderActive = rootPill.isRecording
                bar.recorderBackend = rootPill.backendName
                bar.recorderFile = String(s.file || "")
            }
            if (rootPill.isRecording && rootPill.startedAt > 0) {
                rootPill.elapsedSec = Math.max(0, Math.floor(Date.now() / 1000) - rootPill.startedAt)
            } else {
                rootPill.elapsedSec = 0
            }
        } catch (e) {}
    }

    function fmtDur(sec) {
        var m = Math.floor(sec / 60)
        var s = sec % 60
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
    }

    FileView {
        id: stateView
        path: rootPill.statePath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: rootPill.parseState(text())
    }

    Process {
        id: initStatusProc
        command: ["bash", Quickshell.env("HOME") + "/.hyprconf/hypr/scripts/sh/screenrecord.sh", "--status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: rootPill.parseState(text)
        }
    }

    Timer {
        interval: 1000
        running: rootPill.isRecording
        repeat: true
        onTriggered: {
            if (rootPill.startedAt > 0) {
                rootPill.elapsedSec = Math.max(0, Math.floor(Date.now() / 1000) - rootPill.startedAt)
            } else {
                rootPill.elapsedSec++
            }
        }
    }

    RowLayout {
        spacing: 5
        Layout.alignment: Qt.AlignVCenter

        // Live crimson pulse dot when recording; clean camera icon when idle
        Rectangle {
            visible: rootPill.isRecording
            width: 8
            height: 8
            radius: 4
            color: "#ef4444"
            SequentialAnimation on opacity {
                running: rootPill.isRecording
                loops: Animation.Infinite
                NumberAnimation { to: 0.25; duration: 550; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 550; easing.type: Easing.InOutSine }
            }
        }

        SvgIcon {
            visible: !rootPill.isRecording
            name: "video"
            size: 14
            color: rootPill.hovered ? Theme.accent : Theme.foreground
        }

        Text {
            visible: rootPill.isRecording
            text: "REC " + rootPill.fmtDur(rootPill.elapsedSec)
            font.family: "JetBrainsMono Nerd Font, monospace"
            font.pixelSize: 10
            font.weight: Font.Bold
            color: "#ef4444"
        }
    }

    onClicked: {
        if (rootPill.isRecording) {
            Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.hyprconf/hypr/scripts/sh/screenrecord.sh", "--stop"])
        } else if (typeof bar !== "undefined" && bar) {
            bar.toggleRecorder()
        }
    }

    Component.onCompleted: {
        if (typeof bar !== "undefined" && bar) bar.recorderTrigger = rootPill
    }
    Component.onDestruction: {
        if (typeof bar !== "undefined" && bar && bar.recorderTrigger === rootPill) bar.recorderTrigger = null
    }
}
