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

    readonly property var settings: (typeof bar !== "undefined" && bar && bar.widgetSettings && bar.widgetSettings.bluetooth) ? bar.widgetSettings.bluetooth : ({})
    readonly property bool showLabel: settings.show_label !== false
    readonly property bool showCount: settings.show_count !== false

    property bool btPowered: true
    property int connectedCount: 0
    property string activeDeviceName: ""
    property int activeBattery: -1

    readonly property bool btPopupOpen: (typeof bar !== "undefined" && bar && bar.bluetoothPopShown !== undefined) ? bar.bluetoothPopShown : false

    readonly property string _statusPy: "
import json, re, subprocess
def run(cmd):
    try:
        return subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True).stdout
    except Exception:
        return ''
show_out = run(['bluetoothctl', 'show'])
powered = 'Powered: yes' in show_out
devs_out = run(['bluetoothctl', 'devices', 'Connected']) if powered else ''
connected = []
first_name = ''
first_bat = -1
for line in devs_out.splitlines():
    m = re.match(r'^Device\\s+([0-9A-Fa-f:]{17})\\s+(.*)$', line.strip())
    if not m:
        continue
    mac, name = m.group(1), m.group(2).strip() or m.group(1)
    connected.append(name)
    if not first_name:
        first_name = name
        info = run(['bluetoothctl', 'info', mac])
        bm = re.search(r'Battery Percentage:.*?\\((\\d+)\\)', info)
        if bm:
            first_bat = int(bm.group(1))
print(json.dumps({
    'powered': powered,
    'count': len(connected),
    'name': first_name,
    'battery': first_bat
}))
"

    Process {
        id: btStatusProc
        command: ["python3", "-c", rootPill._statusPy]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || !text.trim()) return
                try {
                    var d = JSON.parse(text.trim())
                    rootPill.btPowered = !!d.powered
                    rootPill.connectedCount = parseInt(d.count, 10) || 0
                    rootPill.activeDeviceName = d.name || ""
                    rootPill.activeBattery = (d.battery !== undefined && d.battery !== null) ? parseInt(d.battery, 10) : -1
                } catch (e) {}
            }
        }
    }

    onBtPopupOpenChanged: {
        if (!btStatusProc.running) btStatusProc.running = true
    }

    Timer {
        interval: btPopupOpen ? 2500 : 12000
        running: true
        repeat: true
        onTriggered: if (!btStatusProc.running) btStatusProc.running = true
    }

    RowLayout {
        spacing: 5
        Layout.alignment: Qt.AlignVCenter

        SvgIcon {
            name: "bluetooth"
            size: 14
            color: !rootPill.btPowered
                ? Theme.muted
                : (rootPill.connectedCount > 0 || rootPill.hovered ? Theme.accent : Theme.foreground)
            opacity: rootPill.btPowered ? 1.0 : 0.6
            Behavior on color { ColorAnimation { duration: 140 } }
        }

        Text {
            visible: rootPill.showLabel || rootPill.connectedCount > 0 || !rootPill.btPowered
            text: {
                if (!rootPill.btPowered) return "Off"
                if (rootPill.connectedCount === 1 && rootPill.activeDeviceName.length > 0) {
                    var nm = rootPill.activeDeviceName
                    if (nm.length > 12) nm = nm.slice(0, 11) + "…"
                    return rootPill.activeBattery >= 0 ? (nm + " " + rootPill.activeBattery + "%") : nm
                }
                if (rootPill.connectedCount > 1) return rootPill.connectedCount + " Paired"
                return "BT"
            }
            font.family: "Outfit"
            font.pixelSize: 11
            font.weight: rootPill.connectedCount > 0 ? Font.DemiBold : Font.Medium
            color: !rootPill.btPowered ? Theme.muted : (rootPill.connectedCount > 0 ? Theme.foreground : Theme.alpha(Theme.foreground, 0.85))
        }

        Rectangle {
            visible: rootPill.showCount && rootPill.btPowered && rootPill.connectedCount > 0
            width: 6
            height: 6
            radius: 3
            color: "#10b981"
        }
    }

    onClicked: {
        if (typeof bar !== "undefined" && bar) bar.toggleBluetooth()
    }

    Component.onCompleted: {
        if (typeof bar !== "undefined" && bar) bar.bluetoothTrigger = rootPill
    }
    Component.onDestruction: {
        if (typeof bar !== "undefined" && bar && bar.bluetoothTrigger === rootPill) bar.bluetoothTrigger = null
    }
}
