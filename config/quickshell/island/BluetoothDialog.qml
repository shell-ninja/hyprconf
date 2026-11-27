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
    property var devices: []

    signal closed()
    signal powerStateChanged(bool powered)

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string arrowLeftSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="19" y1="12" x2="5" y2="12"/><polyline points="12 19 5 12 12 5"/></svg>')
    readonly property string refreshSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.5 2v6h-6M21.34 15.57a10 10 0 1 1-.57-8.38l5.67-5.67"/></svg>')
    readonly property string btSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6.5 6.5 17.5 17.5 12 23 12 1 17.5 6.5 6.5 17.5"/></svg>')
    readonly property string headphonesSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 18v-6a9 9 0 0 1 18 0v6"/><path d="M21 19a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h3zM3 19a2 2 0 0 0 2 2h1a2 2 0 0 0 2-2v-3a2 2 0 0 0-2-2H3z"/></svg>')
    readonly property string keyboardSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="4" width="20" height="16" rx="2"/><path d="M6 8h.01M10 8h.01M14 8h.01M18 8h.01M8 12h.01M12 12h.01M16 12h.01M7 16h10"/></svg>')
    readonly property string mouseDeviceSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="5" y="2" width="14" height="20" rx="7"/><path d="M12 6v4"/></svg>')
    readonly property string phoneSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="5" y="2" width="14" height="20" rx="2"/><line x1="12" y1="18" x2="12.01" y2="18"/></svg>')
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
    return subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True).stdout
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
    icon_m = re.search(r'Icon:\\s*(\\S+)', info)
    bat_m = re.search(r'Battery Percentage:.*?\\((\\d+)\\)', info)
    devs.append({
        'mac': mac,
        'name': name,
        'connected': connected,
        'paired': paired,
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
        command: ["bash", "-c", "bluetoothctl --timeout 5 scan on >/dev/null 2>&1 || true"]
        onExited: {
            root.isScanning = false
            root.refreshDevices()
        }
    }

    Process {
        id: actionProc
        onExited: {
            root.busyMac = ""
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
        root.statusMsg = "Scanning nearby Bluetooth devices..."
        scanProc.running = true
        root.refreshDevices()
    }

    function togglePower() {
        var nextState = !root.btPowered
        root.btPowered = nextState
        root.powerStateChanged(nextState)
        actionProc.running = false
        actionProc.command = ["bluetoothctl", "power", nextState ? "on" : "off"]
        actionProc.running = true
    }

    function connectOrDisconnect(dev) {
        if (!dev || actionProc.running) return
        root.busyMac = dev.mac
        root.statusMsg = dev.connected ? ("Disconnecting " + dev.name + "...") : ("Connecting to " + dev.name + "...")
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
        root.statusMsg = "Removing " + dev.name + "..."
        actionProc.command = ["bluetoothctl", "remove", dev.mac]
        actionProc.running = true
    }

    function open() {
        isOpen = true
        root.statusMsg = ""
        refreshDevices()
    }

    function close() {
        isOpen = false
        root.isScanning = false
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
                        text: "BLUETOOTH"
                        font.family: "Outfit"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        font.letterSpacing: 1.0
                        color: Theme.foreground
                    }
                    Text {
                        text: root.statusMsg.length > 0 ? root.statusMsg : (root.btPowered ? (root.devices.length + " known devices") : "Adapter powered off")
                        font.family: "Outfit"
                        font.pixelSize: 10
                        color: Theme.muted
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }

                // Scan Button
                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 14
                    color: scanMouse.containsMouse ? Theme.alpha(Theme.accent, 0.20) : Theme.alpha(Theme.foreground, 0.08)
                    border.width: 1
                    border.color: root.isScanning ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                    Image {
                        anchors.centerIn: parent
                        width: 13
                        height: 13
                        sourceSize: Qt.size(26, 26)
                        source: root.refreshSvg
                        RotationAnimation on rotation {
                            running: root.isScanning
                            loops: Animation.Infinite
                            from: 0; to: 360; duration: 850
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

                // Power Switch
                Rectangle {
                    Layout.preferredWidth: 40
                    Layout.preferredHeight: 22
                    radius: 11
                    color: root.btPowered ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.background, 0.6)
                    border.width: 1
                    border.color: root.btPowered ? Theme.accent : Theme.alpha(Theme.foreground, 0.20)

                    Rectangle {
                        width: 16; height: 16; radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.btPowered ? (parent.width - width - 3) : 3
                        color: root.btPowered ? Theme.accent : Theme.muted
                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.togglePower()
                    }
                }
            }

            // Device List
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: Theme.alpha(Theme.background, 0.48)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.07)
                clip: true

                Text {
                    anchors.centerIn: parent
                    visible: root.devices.length === 0
                    text: root.btPowered ? "No Bluetooth devices found. Click refresh to scan." : "Bluetooth is turned off."
                    font.family: "Outfit"
                    font.pixelSize: 11
                    color: Theme.muted
                }

                ListView {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.devices

                    delegate: Rectangle {
                        readonly property bool isBusy: root.busyMac === modelData.mac
                        width: ListView.view.width
                        height: 50
                        radius: 11
                        color: modelData.connected
                            ? Theme.alpha(Theme.accent, 0.14)
                            : (devMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.08) : Theme.alpha(Theme.surface, 0.45))
                        border.width: 1
                        border.color: modelData.connected ? Theme.alpha(Theme.accent, 0.45) : Theme.alpha(Theme.foreground, 0.08)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 32
                                Layout.preferredHeight: 32
                                radius: 10
                                color: modelData.connected ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.foreground, 0.06)
                                Image {
                                    anchors.centerIn: parent
                                    width: 15
                                    height: 15
                                    sourceSize: Qt.size(30, 30)
                                    source: root.getDeviceIcon(modelData.icon)
                                }
                            }

                            Column {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: modelData.name
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: Theme.foreground
                                    elide: Text.ElideRight
                                    width: parent.width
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
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 26
                                radius: 8
                                color: rmMouse.containsMouse ? Theme.alpha("#ef4444", 0.20) : "transparent"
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
                                Layout.preferredHeight: 26
                                Layout.preferredWidth: actTxt.implicitWidth + 18
                                radius: 8
                                color: modelData.connected
                                    ? Theme.alpha(Theme.foreground, 0.10)
                                    : Theme.alpha(Theme.accent, 0.18)
                                border.width: 1
                                border.color: modelData.connected ? Theme.alpha(Theme.foreground, 0.20) : Theme.accent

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
