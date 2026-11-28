import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import ".."

Pill {
    id: rootPill
    clickable: true
    hPad: 8
    spacing: 5

    readonly property var settings: (typeof bar !== "undefined" && bar && bar.widgetSettings && bar.widgetSettings.bluetooth) ? bar.widgetSettings.bluetooth : ({})
    readonly property bool showLabel: settings.show_label !== false
    readonly property bool showCount: settings.show_count !== false

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btPowered: adapter ? adapter.enabled : false
    readonly property var btDevices: (adapter && adapter.devices && adapter.devices.values) ? adapter.devices.values : []

    readonly property var connectedDevices: {
        var out = []
        for (var i = 0; i < btDevices.length; i++) {
            var d = btDevices[i]
            if (d && d.connected) out.push(d)
        }
        return out
    }
    readonly property int connectedCount: connectedDevices.length
    readonly property var primaryDevice: connectedDevices.length > 0 ? connectedDevices[0] : null
    readonly property string activeDeviceName: primaryDevice ? (primaryDevice.name || primaryDevice.deviceName || primaryDevice.address || "") : ""
    readonly property int activeBattery: (primaryDevice && primaryDevice.batteryAvailable) ? Math.round(primaryDevice.battery * 100) : -1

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
