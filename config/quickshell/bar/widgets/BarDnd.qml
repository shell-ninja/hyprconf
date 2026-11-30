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

    readonly property var settings: (typeof bar !== "undefined" && bar && bar.widgetSettings && bar.widgetSettings.dnd) ? bar.widgetSettings.dnd : ({})
    readonly property string labelMode: settings.label_mode || "full" // "full" | "compact" | "icon_only"
    readonly property bool showIcon: settings.show_icon !== false

    readonly property string homeDir: (typeof bar !== "undefined" && bar) ? bar.homeDir : (Quickshell.env("HOME") || "/home")
    readonly property string dndPath: homeDir + "/.hyprconf/hypr/.cache/dnd_state.json"

    property bool dndActive: false

    function parseDndState(txt) {
        if (!txt || txt.trim().length === 0) return
        try {
            var d = JSON.parse(txt.trim())
            rootPill.dndActive = !!d.dnd
        } catch(e) {}
    }

    FileView {
        id: dndFile
        path: rootPill.dndPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: rootPill.parseDndState(text())
    }

    RowLayout {
        spacing: 5
        Layout.alignment: Qt.AlignVCenter

        SvgIcon {
            visible: rootPill.showIcon
            name: rootPill.dndActive ? "dnd" : "bell"
            size: 14
            color: rootPill.dndActive ? Theme.accent : (rootPill.hovered ? Theme.accent : Theme.alpha(Theme.foreground, 0.60))
            Behavior on color { ColorAnimation { duration: 140 } }
        }

        Text {
            visible: rootPill.labelMode !== "icon_only"
            text: {
                if (rootPill.labelMode === "compact") {
                    return rootPill.dndActive ? "ON" : "OFF"
                }
                return rootPill.dndActive ? "DND ON" : "DND"
            }
            color: rootPill.dndActive ? Theme.accent : (rootPill.hovered ? Theme.accent : Theme.alpha(Theme.foreground, 0.60))
            font.family: "Outfit"
            font.pixelSize: 11
            font.weight: Font.DemiBold
            Behavior on color { ColorAnimation { duration: 140 } }
        }
    }

    onClicked: {
        rootPill.dndActive = !rootPill.dndActive
        var pyCmd = "import json, os, sys; p=sys.argv[1]; os.makedirs(os.path.dirname(p), exist_ok=True); json.dump({'dnd': sys.argv[2]=='1'}, open(p, 'w'))"
        Quickshell.execDetached(["python3", "-c", pyCmd, rootPill.dndPath, rootPill.dndActive ? "1" : "0"])
        if (typeof bar !== "undefined" && bar) {
            bar.dndActive = rootPill.dndActive
            bar.showOsd("dnd", rootPill.dndActive ? "1" : "0", rootPill.dndActive ? "DND Active" : "DND Disabled", rootPill.dndActive ? "dnd" : "bell", rootPill.dndActive ? "Notification toasts silenced" : "Notifications enabled")
        }
    }
}
