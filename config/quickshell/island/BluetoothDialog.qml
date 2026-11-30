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
    property bool btPowered: true
    property bool isScanning: false
    property string busyMac: ""
    property string statusMsg: ""
    property bool statusIsError: false
    property var devices: []

    readonly property int connectedCount: {
        var c = 0
        for (var i = 0; i < devices.length; i++) {
            if (devices[i] && devices[i].connected) c++
        }
        return c
    }

    signal closed()
    signal powerStateChanged(bool powered)

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string arrowLeftSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="19" y1="12" x2="5" y2="12"/><polyline points="12 19 5 12 12 5"/></svg>')
    readonly property string refreshSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.5 2v6h-6M21.34 15.57a10 10 0 1 1-.57-8.38l5.67-5.67"/></svg>')
    readonly property string btSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6.5 6.5 17.5 17.5 12 23 12 1 17.5 6.5 6.5 17.5"/></svg>')
    readonly property string btOffSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6.5 6.5 17.5 17.5 12 23 12 1 17.5 6.5 14 10"/><line x1="2" y1="2" x2="22" y2="22"/></svg>')
    readonly property string headphonesSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 18v-6a9 9 0 0 1 18 0v6"/><path d="M21 19a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h3zM3 19a2 2 0 0 0 2 2h1a2 2 0 0 0 2-2v-3a2 2 0 0 0-2-2H3z"/></svg>')
    readonly property string keyboardSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="4" width="20" height="16" rx="2"/><path d="M6 8h.01M10 8h.01M14 8h.01M18 8h.01M8 12h.01M12 12h.01M16 12h.01M7 16h10"/></svg>')
    readonly property string mouseDeviceSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="5" y="2" width="14" height="20" rx="7"/><path d="M12 6v4"/></svg>')
    readonly property string phoneSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="5" y="2" width="14" height="20" rx="2"/><line x1="12" y1="18" x2="12.01" y2="18"/></svg>')
    readonly property string checkSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>')
    readonly property string trashSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#ef4444" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/></svg>')

    function getDeviceIcon(iconHint) {
        var s = (iconHint || "").toLowerCase()
        if (s.indexOf("audio") !== -1 || s.indexOf("headset") !== -1 || s.indexOf("headphone") !== -1) return root.headphonesSvg
        if (s.indexOf("keyboard") !== -1) return root.keyboardSvg
        if (s.indexOf("mouse") !== -1) return root.mouseDeviceSvg
        if (s.indexOf("phone") !== -1) return root.phoneSvg
        return root.btSvg
    }

    readonly property string listPyScript: "
import json, re, subprocess
def run(cmd):
    try:
        return subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True).stdout
    except Exception:
        return ''
show_out = run(['bluetoothctl', 'show'])
powered = 'Powered: yes' in show_out
discovering = 'Discovering: yes' in show_out
devs_out = run(['bluetoothctl', 'devices'])
devs = []
for line in devs_out.splitlines():
    m = re.match(r'^Device\\s+([0-9A-Fa-f:]{17})\\s+(.*)$', line.strip())
    if not m: continue
    mac, name = m.group(1), m.group(2).strip() or m.group(1)
    info = run(['bluetoothctl', 'info', mac])
    connected = 'Connected: yes' in info
    paired = 'Paired: yes' in info
    trusted = 'Trusted: yes' in info
    icon_m = re.search(r'Icon:\\s*(\\S+)', info)
    bat_m = re.search(r'Battery Percentage:.*?\\((\\d+)\\)', info)
    devs.append({
        'mac': mac,
        'name': name,
        'connected': connected,
        'paired': paired,
        'trusted': trusted,
        'icon': icon_m.group(1) if icon_m else '',
        'battery': int(bat_m.group(1)) if bat_m else -1
    })
devs.sort(key=lambda d: (0 if d['connected'] else (1 if d['paired'] else 2), d['name'].lower()))
print(json.dumps({'powered': powered, 'discovering': discovering, 'devices': devs}))
"

    Process {
        id: listProc
        command: ["python3", "-c", root.listPyScript]
        stdout: StdioCollector {
            onTextChanged: {
                if (!text || !text.trim()) return
                try {
                    var parsed = JSON.parse(text.trim())
                    if (parsed.powered !== undefined) {
                        root.btPowered = Boolean(parsed.powered)
                        root.powerStateChanged(root.btPowered)
                    }
                    if (parsed.devices) root.devices = parsed.devices
                } catch(e) {}
            }
        }
    }

    Process {
        id: scanProc
        command: ["bash", "-c", "bluetoothctl --timeout 6 scan on >/dev/null 2>&1 || true"]
        onExited: {
            root.isScanning = false
            root.statusMsg = ""
            root.refreshDevices()
        }
    }

    Process {
        id: actionProc
        property string lastLabel: ""
        stdout: StdioCollector {
            onTextChanged: {
                if (!text) return
                var lower = text.toLowerCase()
                if (lower.indexOf("failed") !== -1 || lower.indexOf("not available") !== -1 || lower.indexOf("error") !== -1) {
                    root.statusIsError = true
                    root.statusMsg = text.trim().split("\n").pop()
                }
            }
        }
        onExited: function(code) {
            root.busyMac = ""
            if (code !== 0 && !root.statusIsError) {
                root.statusIsError = true
                root.statusMsg = actionProc.lastLabel ? ("Failed: " + actionProc.lastLabel) : "Bluetooth action failed"
            } else if (code === 0) {
                root.statusIsError = false
                root.statusMsg = ""
            }
            root.refreshDevices()
        }
    }

    Timer {
        id: pollTimer
        interval: 2200
        repeat: true
        running: root.isOpen && root.isScanning
        onTriggered: root.refreshDevices()
    }

    function refreshDevices() {
        if (!listProc.running) listProc.running = true
    }

    function triggerScan() {
        if (!root.btPowered) {
            togglePower()
            return
        }
        if (root.isScanning) return
        root.isScanning = true
        root.statusIsError = false
        root.statusMsg = ""
        scanProc.running = true
        root.refreshDevices()
    }

    function togglePower() {
        var nextState = !root.btPowered
        root.btPowered = nextState
        root.statusIsError = false
        root.statusMsg = ""
        root.powerStateChanged(nextState)
        actionProc.running = false
        actionProc.lastLabel = nextState ? "Enable Bluetooth" : "Disable Bluetooth"
        actionProc.command = ["bluetoothctl", "power", nextState ? "on" : "off"]
        actionProc.running = true
    }

    function connectOrDisconnect(dev) {
        if (!dev || actionProc.running) return
        root.busyMac = dev.mac
        root.statusIsError = false
        root.statusMsg = dev.connected ? ("Disconnecting " + dev.name + "...") : ("Connecting to " + dev.name + "...")
        actionProc.lastLabel = dev.name
        if (dev.connected) {
            actionProc.command = ["bluetoothctl", "disconnect", dev.mac]
        } else if (dev.paired) {
            actionProc.command = ["bluetoothctl", "connect", dev.mac]
        } else {
            actionProc.command = ["bash", "-c", "bluetoothctl pair '" + dev.mac + "' && bluetoothctl trust '" + dev.mac + "' && bluetoothctl connect '" + dev.mac + "'"]
        }
        actionProc.running = true
    }

    function removeDevice(dev) {
        if (!dev || actionProc.running) return
        root.busyMac = dev.mac
        root.statusIsError = false
        root.statusMsg = "Removing " + dev.name + "..."
        actionProc.lastLabel = dev.name
        actionProc.command = ["bluetoothctl", "remove", dev.mac]
        actionProc.running = true
    }

    function open() {
        isOpen = true
        root.statusIsError = false
        root.statusMsg = ""
        refreshDevices()
    }

    function close() {
        isOpen = false
        root.isScanning = false
        closed()
    }

    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    // ── MAIN FULL-SIZE ISLAND PAGE (MATCHING WI-FI & ETHERNET) ───────────────
    Rectangle {
        anchors.fill: parent
        radius: 18
        color: Theme.background
        border.color: Theme.alpha(Theme.foreground, 0.12)
        border.width: 1
        clip: true

        GlassRim { horizontalInset: 18; peakOpacity: 0.90 }

        Column {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            // 1. HEADER ROW: Back button, Title, Rescan, Bluetooth Toggle
            RowLayout {
                width: parent.width
                height: 38
                spacing: 10

                // Back / Close Button
                Rectangle {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    radius: 17
                    color: backMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : Theme.alpha(Theme.surface, 0.6)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Image {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        sourceSize: Qt.size(32, 32)
                        source: root.arrowLeftSvg
                    }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }

                // Title & Status Subtitle
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: "Bluetooth Devices"
                        font.family: "Outfit"
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    Text {
                        text: !root.btPowered
                            ? "Bluetooth is turned off"
                            : (root.isScanning
                                ? "Scanning nearby devices..."
                                : (root.connectedCount > 0
                                    ? (root.connectedCount + " connected · " + root.devices.length + " known")
                                    : (root.devices.length + " known devices")))
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: Theme.muted
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                // Rescan Button
                Rectangle {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    radius: 17
                    color: scanMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : Theme.alpha(Theme.surface, 0.6)
                    border.width: 1
                    border.color: root.isScanning ? Theme.accent : Theme.alpha(Theme.foreground, 0.08)
                    visible: root.btPowered
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Image {
                        anchors.centerIn: parent
                        width: 15
                        height: 15
                        sourceSize: Qt.size(30, 30)
                        source: root.refreshSvg
                        RotationAnimation on rotation {
                            from: 0
                            to: 360
                            duration: 700
                            loops: Animation.Infinite
                            running: root.isScanning
                        }
                    }

                    MouseArea {
                        id: scanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.triggerScan()
                    }
                }

                // Bluetooth Power Capsule Toggle Switch
                Rectangle {
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 24
                    radius: 12
                    color: root.btPowered ? Theme.accent : Theme.alpha(Theme.muted, 0.35)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.15)
                    Behavior on color { ColorAnimation { duration: 180 } }

                    Rectangle {
                        width: 18
                        height: 18
                        radius: 9
                        color: Theme.foreground
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.btPowered ? (parent.width - width - 3) : 3
                        Behavior on x {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.togglePower()
                    }
                }
            }

            // Divider
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.alpha(Theme.foreground, 0.06)
            }

            // 2. BODY CONTENT
            Item {
                width: parent.width
                height: parent.height - 62

                // State A: Bluetooth Disabled
                Column {
                    anchors.centerIn: parent
                    spacing: 12
                    visible: !root.btPowered

                    Rectangle {
                        width: 60
                        height: 60
                        radius: 30
                        color: Theme.alpha(Theme.surface, 0.6)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)
                        anchors.horizontalCenter: parent.horizontalCenter

                        Image {
                            anchors.centerIn: parent
                            width: 28
                            height: 28
                            sourceSize: Qt.size(56, 56)
                            source: root.btOffSvg
                        }
                    }

                    Text {
                        text: "Bluetooth is Turned Off"
                        font.family: "Outfit"
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: Theme.foreground
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    Text {
                        text: "Turn on Bluetooth to pair and manage wireless devices"
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: Theme.muted
                        anchors.horizontalCenter: parent.horizontalCenter
                    }

                    Rectangle {
                        width: 156
                        height: 36
                        radius: 10
                        color: turnOnMouse.containsMouse ? Theme.alpha(Theme.accent, 0.28) : Theme.alpha(Theme.accent, 0.18)
                        border.width: 1
                        border.color: Theme.accent
                        anchors.horizontalCenter: parent.horizontalCenter

                        Text {
                            anchors.centerIn: parent
                            text: "Turn On Bluetooth"
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.accent
                        }

                        MouseArea {
                            id: turnOnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.togglePower()
                        }
                    }
                }

                // State B: Enabled Device List
                Column {
                    anchors.fill: parent
                    spacing: 8
                    visible: root.btPowered

                    // Optional Status / Error Feedback Pill
                    Rectangle {
                        visible: root.statusMsg.length > 0
                        width: parent.width
                        height: 30
                        radius: 8
                        color: root.statusIsError ? Theme.alpha("#ef4444", 0.16) : Theme.alpha(Theme.accent, 0.14)
                        border.width: 1
                        border.color: root.statusIsError ? Theme.alpha("#ef4444", 0.45) : Theme.alpha(Theme.accent, 0.35)

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            text: root.statusMsg
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: root.statusIsError ? "#ef4444" : Theme.accent
                            elide: Text.ElideRight
                        }
                    }

                    Item {
                        width: parent.width
                        height: root.statusMsg.length > 0 ? (parent.height - 38) : parent.height

                        Text {
                            anchors.centerIn: parent
                            visible: root.devices.length === 0
                            text: root.isScanning ? "Scanning for nearby devices..." : "No paired devices yet. Tap refresh to scan."
                            font.family: "Outfit"
                            font.pixelSize: 12
                            color: Theme.muted
                        }

                        ListView {
                            anchors.fill: parent
                            spacing: 7
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: root.devices

                            delegate: Rectangle {
                                readonly property bool isBusy: root.busyMac === modelData.mac
                                width: ListView.view.width
                                height: 54
                                radius: 13
                                color: modelData.connected
                                    ? Theme.alpha(Theme.accent, 0.14)
                                    : (devMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.08) : Theme.alpha(Theme.surface, 0.55))
                                border.width: 1
                                border.color: modelData.connected ? Theme.alpha(Theme.accent, 0.45) : Theme.alpha(Theme.foreground, 0.08)
                                Behavior on color { ColorAnimation { duration: 120 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 10

                                    Rectangle {
                                        Layout.preferredWidth: 34
                                        Layout.preferredHeight: 34
                                        radius: 10
                                        color: modelData.connected ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.foreground, 0.06)
                                        border.width: 1
                                        border.color: modelData.connected ? Theme.alpha(Theme.accent, 0.35) : Theme.alpha(Theme.foreground, 0.08)

                                        Image {
                                            anchors.centerIn: parent
                                            width: 16
                                            height: 16
                                            sourceSize: Qt.size(32, 32)
                                            source: root.getDeviceIcon(modelData.icon)
                                        }
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        RowLayout {
                                            width: parent.width
                                            spacing: 6

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.name
                                                font.family: "Outfit"
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                color: Theme.foreground
                                                elide: Text.ElideRight
                                            }

                                            Image {
                                                visible: Boolean(modelData.connected)
                                                Layout.preferredWidth: 12
                                                Layout.preferredHeight: 12
                                                sourceSize: Qt.size(24, 24)
                                                source: root.checkSvg
                                            }
                                        }

                                        Text {
                                            text: (modelData.connected ? "Connected" : (modelData.paired ? "Paired" : "Available"))
                                                + (modelData.battery >= 0 ? (" · " + modelData.battery + "%") : "")
                                                + " · " + modelData.mac
                                            font.family: "JetBrains Mono"
                                            font.pixelSize: 9
                                            color: modelData.connected ? Theme.accent : Theme.muted
                                            elide: Text.ElideRight
                                            width: parent.width
                                        }
                                    }

                                    Rectangle {
                                        visible: Boolean(modelData.paired)
                                        Layout.preferredWidth: 28
                                        Layout.preferredHeight: 28
                                        radius: 9
                                        color: rmMouse.containsMouse ? Theme.alpha("#ef4444", 0.20) : Theme.alpha(Theme.background, 0.45)
                                        border.width: 1
                                        border.color: rmMouse.containsMouse ? Theme.alpha("#ef4444", 0.45) : Theme.alpha(Theme.foreground, 0.08)
                                        Image { anchors.centerIn: parent; width: 12; height: 12; sourceSize: Qt.size(24, 24); source: root.trashSvg }
                                        MouseArea {
                                            id: rmMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.removeDevice(modelData)
                                        }
                                    }

                                    Rectangle {
                                        Layout.preferredHeight: 28
                                        Layout.preferredWidth: actTxt.implicitWidth + 18
                                        radius: 9
                                        color: modelData.connected
                                            ? Theme.alpha(Theme.surface, 0.85)
                                            : Theme.alpha(Theme.accent, 0.18)
                                        border.width: 1
                                        border.color: modelData.connected ? Theme.alpha(Theme.foreground, 0.18) : Theme.accent

                                        Text {
                                            id: actTxt
                                            anchors.centerIn: parent
                                            text: isBusy ? "..." : (modelData.connected ? "Disconnect" : (modelData.paired ? "Connect" : "Pair"))
                                            font.family: "Outfit"
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                            color: modelData.connected ? Theme.foreground : Theme.accent
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.connectOrDisconnect(modelData)
                                        }
                                    }
                                }

                                MouseArea {
                                    id: devMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    z: -1
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
