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
    readonly property string backendPy: homeDir + "/.hyprconf/hypr/scripts/py/hypr-settings-backend.py"

    property var defaultApps: (typeof window !== "undefined" && window.liveDefaultApps) ? window.liveDefaultApps : []
    property var startupApps: (typeof window !== "undefined" && window.liveStartupApps) ? window.liveStartupApps : []

    Connections {
        target: typeof window !== "undefined" ? window : null
        function onLiveDefaultAppsChanged() {
            if (window && window.liveDefaultApps) root.defaultApps = window.liveDefaultApps
        }
        function onLiveStartupAppsChanged() {
            if (window && window.liveStartupApps) root.startupApps = window.liveStartupApps
        }
    }

    Process {
        id: defAppSetProc
        onExited: function() {
            if (typeof window !== "undefined" && window) {
                window.toastMessage = "Default Application Updated"
                window.showSaveToast = true
                toastTimer.restart()
            }
        }
    }

    function setDefaultApp(catId, desktopFile) {
        if (!catId || !desktopFile) return
        defAppSetProc.command = ["python3", root.backendPy, "set-default-app", catId, desktopFile]
        defAppSetProc.running = true
    }

    function queueStartupChange() {
        if (typeof window !== "undefined" && window) {
            window.liveStartupApps = root.startupApps.slice()
            window.markHypr("startup", root.startupApps)
        }
    }

    function toggleStartupItem(idx, enabled) {
        var copy = JSON.parse(JSON.stringify(root.startupApps || []))
        if (idx >= 0 && idx < copy.length) {
            copy[idx].enabled = enabled
            root.startupApps = copy
            root.queueStartupChange()
        }
    }

    function addCustomStartup(cmd) {
        var c = (cmd || "").trim()
        if (!c) return
        var copy = JSON.parse(JSON.stringify(root.startupApps || []))
        copy.push({
            "id": "custom_" + Date.now(),
            "label": c.split(" ")[0],
            "command": c,
            "enabled": true,
            "custom": true
        })
        root.startupApps = copy
        customCmdInput.text = ""
        root.queueStartupChange()
    }

    function removeStartupItem(idx) {
        var copy = JSON.parse(JSON.stringify(root.startupApps || []))
        if (idx >= 0 && idx < copy.length) {
            copy.splice(idx, 1)
            root.startupApps = copy
            root.queueStartupChange()
        }
    }

    Column {
        width: parent.width
        spacing: 16

        // ── 1. Default Applications ─────────────────────────────────────────────
        SettingCard {
            title: "Default Applications (XDG MIME)"
            description: "Choose preferred applications used across launchers, links, files, and notifications."

            Repeater {
                model: root.defaultApps
                delegate: RowLayout {
                    required property var modelData
                    width: parent.width
                    spacing: 16

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text { text: modelData.label || modelData.id; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                        Text { text: modelData.desc || modelData.current || ""; color: Theme.muted; font.family: "Outfit"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                    }

                    ModernDropdown {
                        model: modelData.options || []
                        currentValue: modelData.current || "Unassigned"
                        onSelected: function(val) {
                            modelData.current = val
                            root.setDefaultApp(modelData.id, val)
                        }
                    }
                }
            }
        }

        // ── 2. Startup Applications (exec.lua) ─────────────────────────────────
        SettingCard {
            title: "Startup & Autostart Services (exec.lua)"
            description: "Manage system services and user apps launched automatically on Hyprland login."

            // Add Custom Startup Entry Row
            RowLayout {
                width: parent.width
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: 10
                    color: Theme.alpha(Theme.background, 0.65)
                    border.width: 1
                    border.color: customCmdInput.activeFocus ? Theme.alpha(Theme.accent, 0.55) : Theme.alpha(Theme.foreground, 0.12)

                    TextInput {
                        id: customCmdInput
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.foreground
                        font.family: "JetBrainsMono Nerd Font, monospace"
                        font.pixelSize: 12
                        clip: true
                        onAccepted: root.addCustomStartup(text)

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: "Add startup command (e.g. discord --start-minimized)..."
                            color: Theme.muted
                            font.family: "Outfit"
                            font.pixelSize: 12
                            visible: customCmdInput.text.length === 0
                        }
                    }
                }

                Rectangle {
                    Layout.preferredHeight: 36
                    implicitWidth: addBtnTxt.implicitWidth + 24
                    radius: 10
                    color: addMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.accent, 0.22)
                    border.width: 1
                    border.color: Theme.alpha(Theme.accent, 0.45)

                    Text {
                        id: addBtnTxt
                        anchors.centerIn: parent
                        text: "+ Add App"
                        font.family: "Outfit"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: addMouse.containsMouse ? Theme.on_primary : Theme.accent
                    }

                    MouseArea {
                        id: addMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.addCustomStartup(customCmdInput.text)
                    }
                }
            }

            Repeater {
                model: root.startupApps
                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: parent.width
                    implicitHeight: startupRow.implicitHeight + 16
                    radius: 11
                    color: Theme.alpha(Theme.background, 0.48)
                    border.width: 1
                    border.color: modelData.enabled ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.foreground, 0.08)

                    RowLayout {
                        id: startupRow
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 12

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                text: modelData.label || "Service"
                                color: modelData.enabled ? Theme.foreground : Theme.muted
                                font.family: "Outfit"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData.command || ""
                                color: Theme.muted
                                font.family: "JetBrainsMono Nerd Font, monospace"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            visible: !!modelData.custom
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: 8
                            color: rmMouse.containsMouse ? Theme.alpha(Theme.error, 0.22) : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: "×"
                                font.pixelSize: 16
                                font.bold: true
                                color: rmMouse.containsMouse ? Theme.error : Theme.muted
                            }
                            MouseArea {
                                id: rmMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.removeStartupItem(index)
                            }
                        }

                        CapsuleSwitch {
                            checked: !!modelData.enabled
                            onToggled: function(val) { root.toggleStartupItem(index, val) }
                        }
                    }
                }
            }
        }
    }
}
