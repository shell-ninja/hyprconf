import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "."

ScrollView {
    id: root
    anchors.fill: parent
    anchors.margins: 18
    contentWidth: availableWidth
    clip: true

    readonly property string homeDir: (typeof window !== "undefined" && window.homeDir) ? window.homeDir : (Quickshell.env("HOME") || "/home")
    readonly property string barCfgPath: homeDir + "/.local/share/hyprconf/bar.json"

    property bool autoDndFullscreen: true
    property var idleState: (typeof window !== "undefined" && window.liveIdle) ? window.liveIdle : ({
        "lock_timeout": 0,
        "dpms_timeout": 300,
        "suspend_timeout": 1800,
        "ignore_dbus_inhibit": false
    })

    readonly property var timeoutChoices: [
        "Never (Disabled)",
        "1 Minute (60s)",
        "2 Minutes (120s)",
        "5 Minutes (300s)",
        "10 Minutes (600s)",
        "15 Minutes (900s)",
        "20 Minutes (1200s)",
        "30 Minutes (1800s)",
        "45 Minutes (2700s)",
        "60 Minutes (3600s)"
    ]

    function secToLabel(sec) {
        var s = parseInt(sec, 10) || 0
        if (s <= 0) return "Never (Disabled)"
        if (s === 60) return "1 Minute (60s)"
        if (s === 120) return "2 Minutes (120s)"
        if (s === 300) return "5 Minutes (300s)"
        if (s === 600) return "10 Minutes (600s)"
        if (s === 900) return "15 Minutes (900s)"
        if (s === 1200) return "20 Minutes (1200s)"
        if (s === 1800) return "30 Minutes (1800s)"
        if (s === 2700) return "45 Minutes (2700s)"
        if (s === 3600) return "60 Minutes (3600s)"
        return Math.round(s / 60) + " Minutes (" + s + "s)"
    }

    function labelToSec(lbl) {
        var m = String(lbl || "").match(/\((\d+)s\)/)
        return m ? parseInt(m[1], 10) : 0
    }

    function queueIdleChange(key, val) {
        var copy = JSON.parse(JSON.stringify(root.idleState || ({})))
        copy[key] = val
        root.idleState = copy
        if (typeof window !== "undefined" && window) {
            window.liveIdle = copy
            window.markHypr("idle", copy)
        }
    }

    Connections {
        target: typeof window !== "undefined" ? window : null
        function onLiveIdleChanged() {
            if (window && window.liveIdle) root.idleState = window.liveIdle
        }
    }

    FileView {
        id: barCfgReader
        path: root.barCfgPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                var parsed = JSON.parse(text().trim())
                if (parsed.auto_dnd_fullscreen !== undefined) {
                    root.autoDndFullscreen = !!parsed.auto_dnd_fullscreen
                }
            } catch (e) {}
        }
    }

    function setAutoDndFullscreen(enabled) {
        root.autoDndFullscreen = enabled
        var py = "import json, os, sys\np = os.path.expanduser('~/.local/share/hyprconf/bar.json')\nos.makedirs(os.path.dirname(p), exist_ok=True)\ntry: d = json.load(open(p))\nexcept Exception: d = {}\nd['auto_dnd_fullscreen'] = (sys.argv[1] == 'true')\njson.dump(d, open(p, 'w'), indent=2)\n"
        Quickshell.execDetached(["sh", "-c", "python3 -c \"$1\" \"$2\" && qs ipc -c bar call bar reloadConfig >/dev/null 2>&1 || true", "_", py, enabled ? "true" : "false"])
    }

    Column {
        width: parent.width
        spacing: 16

        SettingCard {
            title: "Power & Idle Automation (Hypridle)"
            description: "Configure inactivity timers for locking the screen, turning off displays (DPMS), and suspending your machine."

            RowLayout {
                width: parent.width
                spacing: 16
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text { text: "Auto-Lock Screen"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                    Text { text: "Lock desktop automatically after keyboard/mouse inactivity"; color: Theme.muted; font.family: "Outfit"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                }
                ModernDropdown {
                    model: root.timeoutChoices
                    currentValue: root.secToLabel(root.idleState.lock_timeout || 0)
                    onSelected: function(val) {
                        root.queueIdleChange("lock_timeout", root.labelToSec(val))
                    }
                }
            }

            RowLayout {
                width: parent.width
                spacing: 16
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text { text: "Turn Off Displays (DPMS)"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                    Text { text: "Put monitors into low-power sleep when idle"; color: Theme.muted; font.family: "Outfit"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                }
                ModernDropdown {
                    model: root.timeoutChoices
                    currentValue: root.secToLabel(root.idleState.dpms_timeout !== undefined ? root.idleState.dpms_timeout : 300)
                    onSelected: function(val) {
                        root.queueIdleChange("dpms_timeout", root.labelToSec(val))
                    }
                }
            }

            RowLayout {
                width: parent.width
                spacing: 16
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text { text: "Suspend Session"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                    Text { text: "Put the computer to sleep after extended inactivity"; color: Theme.muted; font.family: "Outfit"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                }
                ModernDropdown {
                    model: root.timeoutChoices
                    currentValue: root.secToLabel(root.idleState.suspend_timeout !== undefined ? root.idleState.suspend_timeout : 1800)
                    onSelected: function(val) {
                        root.queueIdleChange("suspend_timeout", root.labelToSec(val))
                    }
                }
            }

            RowLayout {
                width: parent.width
                spacing: 16
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text { text: "Allow App Idle Inhibitors"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                    Text { text: "Let video players and browsers prevent sleep automatically via DBus"; color: Theme.muted; font.family: "Outfit"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                }
                CapsuleSwitch {
                    checked: !(root.idleState && root.idleState.ignore_dbus_inhibit === true)
                    onToggled: function(val) {
                        root.queueIdleChange("ignore_dbus_inhibit", !val)
                    }
                }
            }
        }

        SettingCard {
            title: "Smart Notification Rules"
            description: "Keep distractions out of full-screen games, videos, and screen recordings while preserving notification history."

            RowLayout {
                width: parent.width
                spacing: 16
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text { text: "Auto-DND in Fullscreen / Recording"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                    Text { text: "Silence floating notification toasts when a fullscreen app, Game Mode, or screen recording is active"; color: Theme.muted; font.family: "Outfit"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                }
                CapsuleSwitch {
                    checked: root.autoDndFullscreen
                    onToggled: function(val) { root.setAutoDndFullscreen(val) }
                }
            }
        }
    }
}
