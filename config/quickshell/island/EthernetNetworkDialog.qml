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
    property var devices: []
    property var profiles: []
    property string activeDevice: ""
    property string activeProfileUuid: ""
    property string selectedDeviceName: ""
    property bool isLoading: false
    property bool isBusy: false
    property string statusBanner: ""
    property bool statusIsError: false

    // Profile config modal state
    property bool configModalOpen: false
    property string editUuid: ""
    property string editName: ""
    property string editMethod: "auto"
    property string editAddresses: ""
    property string editGateway: ""
    property string editDns: ""
    property bool editIgnoreAutoDns: false
    property bool editAutoconnect: true
    property string editMtu: "auto"
    property string modalError: ""

    // New profile modal state
    property bool createModalOpen: false
    property string newProfileName: ""
    property string createError: ""

    // Derived current device object
    readonly property var currentDevice: {
        if (!devices || devices.length === 0) return null
        if (selectedDeviceName) {
            for (var i = 0; i < devices.length; i++) {
                if (devices[i].device === selectedDeviceName) return devices[i]
            }
        }
        return devices[0]
    }
    readonly property bool isDeviceConnected: currentDevice ? !!currentDevice.connected : false
    readonly property bool hasCarrier: currentDevice ? !!currentDevice.carrier : false

    signal closed()

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    // ── SVG VECTOR ICONS ─────────────────────────────────────────────────────
    readonly property string arrowLeftSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="19" y1="12" x2="5" y2="12"/><polyline points="12 19 5 12 12 5"/></svg>')
    readonly property string refreshSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.5 2v6h-6M21.34 15.57a10 10 0 1 1-.57-8.38l5.67-5.67"/></svg>')
    readonly property string ethernetAccentSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 4h16c1.1 0 2 .9 2 2v10c0 1.1-.9 2-2 2h-4v2h2v2H6v-2h2v-2H4c-1.1 0-2-.9-2-2V6c0-1.1.9-2 2-2z"/><path d="M7 9h2v4H7zM11 9h2v4h-2zM15 9h2v4h-2z"/></svg>')
    readonly property string ethernetMutedSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 4h16c1.1 0 2 .9 2 2v10c0 1.1-.9 2-2 2h-4v2h2v2H6v-2h2v-2H4c-1.1 0-2-.9-2-2V6c0-1.1.9-2 2-2z"/><path d="M7 9h2v4H7zM11 9h2v4h-2zM15 9h2v4h-2z"/></svg>')
    readonly property string slidersSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="4" y1="21" x2="4" y2="14"/><line x1="4" y1="10" x2="4" y2="3"/><line x1="12" y1="21" x2="12" y2="12"/><line x1="12" y1="8" x2="12" y2="3"/><line x1="20" y1="21" x2="20" y2="16"/><line x1="20" y1="12" x2="20" y2="3"/><line x1="1" y1="14" x2="7" y2="14"/><line x1="9" y1="8" x2="15" y2="8"/><line x1="17" y1="16" x2="23" y2="16"/></svg>')
    readonly property string plusSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>')
    readonly property string trashSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#ef4444" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/></svg>')
    readonly property string copySvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="9" width="13" height="13" rx="2" ry="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/></svg>')
    readonly property string alertSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#ef4444" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg>')

    // ── PROCESSES ────────────────────────────────────────────────────────────
    Process {
        id: infoProcess
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "eth-info"]
        stdout: StdioCollector {
            onTextChanged: {
                root.isLoading = false
                if (!text || text.trim().length === 0) return
                try {
                    var parsed = JSON.parse(text.trim())
                    root.devices = parsed.devices || []
                    root.profiles = parsed.profiles || []
                    root.activeDevice = parsed.active_device || ""
                    root.activeProfileUuid = parsed.active_profile_uuid || ""
                    if (!root.selectedDeviceName && root.activeDevice) {
                        root.selectedDeviceName = root.activeDevice
                    }
                } catch (e) {
                    console.error("[EthernetDialog] Failed to parse eth-info:", e)
                }
            }
        }
        onExited: function() {
            root.isLoading = false
        }
    }

    Process {
        id: actionProcess
        property string pendingMode: ""
        stdout: StdioCollector {
            onTextChanged: {
                root.isBusy = false
                if (!text || text.trim().length === 0) return
                try {
                    var parsed = JSON.parse(text.trim())
                    if (parsed.success) {
                        if (actionProcess.pendingMode === "config") {
                            root.configModalOpen = false
                            root.modalError = ""
                        } else if (actionProcess.pendingMode === "create") {
                            root.createModalOpen = false
                            root.createError = ""
                        }
                        root.showBanner(parsed.message || "Done", false)
                        root.refresh()
                    } else {
                        var errMsg = parsed.message || "Operation failed"
                        if (actionProcess.pendingMode === "config") {
                            root.modalError = errMsg
                            configShakeAnim.restart()
                        } else if (actionProcess.pendingMode === "create") {
                            root.createError = errMsg
                        } else {
                            root.showBanner(errMsg, true)
                        }
                    }
                } catch (e) {
                    if (actionProcess.pendingMode === "config") {
                        root.modalError = "Unexpected backend error"
                        configShakeAnim.restart()
                    } else {
                        root.showBanner("Command error occurred", true)
                    }
                }
            }
        }
        onExited: function() {
            root.isBusy = false
        }
    }

    Timer {
        id: bannerClearTimer
        interval: 3200
        repeat: false
        onTriggered: root.statusBanner = ""
    }

    function showBanner(msg, isErr) {
        root.statusBanner = msg
        root.statusIsError = !!isErr
        bannerClearTimer.restart()
    }

    // ── METHODS ──────────────────────────────────────────────────────────────
    function open() {
        root.isOpen = true
        root.configModalOpen = false
        root.createModalOpen = false
        root.modalError = ""
        root.createError = ""
        root.statusBanner = ""
        root.refresh()
    }

    function close() {
        root.isOpen = false
        root.configModalOpen = false
        root.createModalOpen = false
        root.closed()
    }

    function refresh() {
        if (!infoProcess.running) {
            root.isLoading = true
            infoProcess.running = true
        }
    }

    function toggleConnection() {
        if (root.isBusy) return
        root.isBusy = true
        actionProcess.pendingMode = "toggle"
        var dev = root.currentDevice ? root.currentDevice.device : root.activeDevice
        if (root.isDeviceConnected) {
            actionProcess.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "eth-disconnect", dev]
        } else {
            var uuid = ""
            if (root.profiles && root.profiles.length > 0) {
                uuid = root.profiles[0].uuid
            }
            actionProcess.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "eth-connect", uuid, dev]
        }
        actionProcess.running = true
    }

    function activateProfile(prof) {
        if (!prof || !prof.uuid || root.isBusy || prof.active) return
        root.isBusy = true
        actionProcess.pendingMode = "connect"
        var dev = root.currentDevice ? root.currentDevice.device : ""
        actionProcess.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "eth-connect", prof.uuid, dev]
        actionProcess.running = true
    }

    function disconnectProfile(prof) {
        if (!prof || !prof.uuid || root.isBusy) return
        root.isBusy = true
        actionProcess.pendingMode = "disconnect"
        actionProcess.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "eth-disconnect", "", prof.uuid]
        actionProcess.running = true
    }

    function renewDhcp() {
        if (root.isBusy) return
        root.isBusy = true
        actionProcess.pendingMode = "renew"
        var dev = root.currentDevice ? root.currentDevice.device : ""
        actionProcess.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "eth-renew", root.activeProfileUuid, dev]
        actionProcess.running = true
    }

    function openConfigModal(prof) {
        if (!prof) return
        root.editUuid = prof.uuid || ""
        root.editName = prof.name || "Wired connection"
        root.editMethod = (prof.ip4_method === "manual") ? "manual" : "auto"
        root.editAddresses = prof.ip4_addresses || (root.currentDevice && root.currentDevice.ip4_address ? root.currentDevice.ip4_address : "")
        root.editGateway = prof.ip4_gateway || (root.currentDevice && root.currentDevice.ip4_gateway ? root.currentDevice.ip4_gateway : "")
        root.editDns = prof.ip4_dns || ""
        root.editIgnoreAutoDns = !!prof.ignore_auto_dns
        root.editAutoconnect = prof.autoconnect !== false
        root.editMtu = prof.mtu || "auto"
        root.modalError = ""
        root.configModalOpen = true
    }

    function saveConfigModal() {
        if (root.isBusy || !root.editUuid) return
        root.isBusy = true
        root.modalError = ""
        actionProcess.pendingMode = "config"
        var payload = JSON.stringify({
            uuid: root.editUuid,
            name: root.editName.trim(),
            method: root.editMethod,
            addresses: root.editAddresses.trim(),
            gateway: root.editGateway.trim(),
            dns: root.editDns.trim(),
            ignore_auto_dns: root.editIgnoreAutoDns,
            autoconnect: root.editAutoconnect,
            mtu: root.editMtu.trim() || "auto",
            apply: true
        })
        actionProcess.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "eth-config", payload]
        actionProcess.running = true
    }

    function deleteEditingProfile() {
        if (root.isBusy || !root.editUuid) return
        root.isBusy = true
        root.modalError = ""
        actionProcess.pendingMode = "config"
        actionProcess.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "eth-delete", root.editUuid]
        actionProcess.running = true
    }

    function openCreateModal() {
        root.newProfileName = "Wired profile " + (root.profiles.length + 1)
        root.createError = ""
        root.createModalOpen = true
        createFocusTimer.restart()
    }

    function submitCreateProfile() {
        if (root.isBusy) return
        var nm = root.newProfileName.trim()
        if (!nm) {
            root.createError = "Profile name cannot be empty"
            return
        }
        root.isBusy = true
        root.createError = ""
        actionProcess.pendingMode = "create"
        var dev = root.currentDevice ? root.currentDevice.device : root.activeDevice
        actionProcess.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/island-network.py", "eth-create", nm, dev]
        actionProcess.running = true
    }

    Timer {
        id: createFocusTimer
        interval: 100
        repeat: false
        onTriggered: {
            if (newProfInput) {
                newProfInput.forceActiveFocus()
                newProfInput.selectAll()
            }
        }
    }

    // ── ANIMATIONS ───────────────────────────────────────────────────────────
    Behavior on opacity {
        NumberAnimation { duration: root.isOpen ? 220 : 150; easing.type: Easing.OutCubic }
    }

    transform: Translate {
        y: root.isOpen ? 0 : 20
        Behavior on y {
            NumberAnimation { duration: root.isOpen ? 240 : 150; easing.type: Easing.OutCubic }
        }
    }

    SequentialAnimation {
        id: configShakeAnim
        NumberAnimation { target: configShake; property: "x"; to: -10; duration: 40; easing.type: Easing.OutQuad }
        NumberAnimation { target: configShake; property: "x"; to: 10; duration: 40; easing.type: Easing.OutQuad }
        NumberAnimation { target: configShake; property: "x"; to: -6; duration: 40; easing.type: Easing.OutQuad }
        NumberAnimation { target: configShake; property: "x"; to: 6; duration: 40; easing.type: Easing.OutQuad }
        NumberAnimation { target: configShake; property: "x"; to: 0; duration: 40; easing.type: Easing.OutQuad }
    }

    // ── MAIN CONTAINER ───────────────────────────────────────────────────────
    Rectangle {
        id: mainPanel
        anchors.fill: parent
        radius: 20
        color: Theme.background
        border.width: 1
        border.color: Theme.alpha(Theme.foreground, 0.12)
        clip: true

        GlassRim {
            horizontalInset: 24
            peakOpacity: 0.9
        }

        Column {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            // 1. HEADER ROW
            RowLayout {
                width: parent.width
                height: 38
                spacing: 10

                // Back button
                Rectangle {
                    width: 34
                    height: 34
                    radius: 17
                    color: backMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : Theme.alpha(Theme.surface, 0.6)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Image {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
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

                // Title & Adapter Subtitle
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: "Ethernet Network"
                        font.family: "Outfit"
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    Text {
                        text: {
                            if (!root.currentDevice) return root.isLoading ? "Inspecting adapters..." : "No Ethernet adapter found"
                            var dev = root.currentDevice.device
                            if (root.currentDevice.connected) {
                                return dev + " • " + root.currentDevice.speed_label + (root.currentDevice.duplex ? (" (" + root.currentDevice.duplex + ")") : "")
                            }
                            return root.currentDevice.carrier ? (dev + " • Disconnected") : (dev + " • Cable Unplugged")
                        }
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: root.isDeviceConnected ? Theme.accent : Theme.muted
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                // Refresh button
                Rectangle {
                    width: 34
                    height: 34
                    radius: 17
                    color: refreshMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : Theme.alpha(Theme.surface, 0.6)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)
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
                            duration: 750
                            loops: Animation.Infinite
                            running: root.isLoading || root.isBusy
                        }
                    }

                    MouseArea {
                        id: refreshMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refresh()
                    }
                }

                // Interface Connect/Disconnect Toggle Switch
                Rectangle {
                    width: 44
                    height: 24
                    radius: 12
                    visible: root.devices.length > 0
                    color: root.isDeviceConnected ? Theme.accent : Theme.alpha(Theme.muted, 0.35)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.15)
                    Behavior on color { ColorAnimation { duration: 180 } }

                    Rectangle {
                        width: 18
                        height: 18
                        radius: 9
                        color: Theme.foreground
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.isDeviceConnected ? (parent.width - width - 3) : 3
                        Behavior on x {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        enabled: !root.isBusy
                        onClicked: root.toggleConnection()
                    }
                }
            }

            // Divider
            Rectangle {
                width: parent.width
                height: 1
                color: Theme.alpha(Theme.foreground, 0.06)
            }

            // Optional NIC selector pills if >1 adapter exists
            Row {
                visible: root.devices.length > 1
                spacing: 6
                width: parent.width

                Repeater {
                    model: root.devices
                    delegate: Rectangle {
                        readonly property bool isSel: modelData.device === (root.currentDevice ? root.currentDevice.device : "")
                        height: 24
                        width: nicLbl.implicitWidth + 18
                        radius: 12
                        color: isSel ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.surface, 0.5)
                        border.width: 1
                        border.color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.1)

                        Text {
                            id: nicLbl
                            anchors.centerIn: parent
                            text: modelData.device + (modelData.connected ? " (Up)" : "")
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: isSel ? Font.Bold : Font.Medium
                            color: isSel ? Theme.accent : Theme.foreground
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectedDeviceName = modelData.device
                        }
                    }
                }
            }

            // 2. ACTIVE LINK TELEMETRY CARD
            Rectangle {
                id: telemetryCard
                width: parent.width
                height: root.currentDevice ? 132 : 96
                radius: 16
                color: Theme.alpha(Theme.surface, 0.52)
                border.width: 1
                border.color: root.isDeviceConnected ? Theme.alpha(Theme.accent, 0.28) : Theme.alpha(Theme.foreground, 0.08)
                clip: true

                GlassRim {
                    horizontalInset: 16
                    peakOpacity: 0.75
                }

                // Empty adapter state
                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    visible: !root.currentDevice

                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 24
                        height: 24
                        source: root.ethernetMutedSvg
                    }

                    Text {
                        text: root.isLoading ? "Detecting Ethernet interfaces..." : "No wired Ethernet adapter available"
                        font.family: "Outfit"
                        font.pixelSize: 12
                        color: Theme.muted
                    }
                }

                Column {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 8
                    visible: !!root.currentDevice

                    // Top bar inside card: Icon + Status Pill + Quick Actions
                    RowLayout {
                        width: parent.width
                        spacing: 8

                        Rectangle {
                            width: 30
                            height: 30
                            radius: 15
                            color: root.isDeviceConnected ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.surface, 0.7)
                            border.width: 1
                            border.color: root.isDeviceConnected ? Theme.alpha(Theme.accent, 0.35) : Theme.alpha(Theme.foreground, 0.08)

                            Image {
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                source: root.isDeviceConnected ? root.ethernetAccentSvg : root.ethernetMutedSvg
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            RowLayout {
                                spacing: 6

                                Text {
                                    text: root.currentDevice && root.currentDevice.connection ? root.currentDevice.connection : (root.currentDevice ? root.currentDevice.device : "Ethernet")
                                    font.family: "Outfit"
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: Theme.foreground
                                    elide: Text.ElideRight
                                    Layout.maximumWidth: 160
                                }

                                Rectangle {
                                    height: 18
                                    width: stRow.implicitWidth + 12
                                    radius: 9
                                    color: root.isDeviceConnected ? Theme.alpha("#10b981", 0.16) : (root.hasCarrier ? Theme.alpha(Theme.muted, 0.18) : Theme.alpha("#f59e0b", 0.16))
                                    border.width: 1
                                    border.color: root.isDeviceConnected ? Theme.alpha("#10b981", 0.4) : (root.hasCarrier ? Theme.alpha(Theme.muted, 0.35) : Theme.alpha("#f59e0b", 0.4))

                                    Row {
                                        id: stRow
                                        anchors.centerIn: parent
                                        spacing: 4

                                        Rectangle {
                                            width: 6
                                            height: 6
                                            radius: 3
                                            anchors.verticalCenter: parent.verticalCenter
                                            color: root.isDeviceConnected ? "#10b981" : (root.hasCarrier ? Theme.muted : "#f59e0b")
                                        }

                                        Text {
                                            text: root.isDeviceConnected ? "Online" : (root.hasCarrier ? "Disconnected" : "Unplugged")
                                            font.family: "Outfit"
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                            color: root.isDeviceConnected ? "#10b981" : (root.hasCarrier ? Theme.muted : "#f59e0b")
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                }
                            }

                            Text {
                                text: root.currentDevice ? ("MAC: " + (root.currentDevice.mac || "N/A") + "  •  MTU: " + (root.currentDevice.mtu || "1500")) : ""
                                font.family: "Outfit"
                                font.pixelSize: 10
                                color: Theme.muted
                            }
                        }

                        // Renew Lease Button
                        Rectangle {
                            height: 26
                            width: renewTxt.implicitWidth + 16
                            radius: 13
                            visible: root.hasCarrier
                            color: renewMouse.containsMouse ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.surface, 0.7)
                            border.width: 1
                            border.color: renewMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                id: renewTxt
                                anchors.centerIn: parent
                                text: root.isDeviceConnected ? "Renew" : "Connect"
                                font.family: "Outfit"
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                color: renewMouse.containsMouse ? Theme.accent : Theme.foreground
                            }

                            MouseArea {
                                id: renewMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                enabled: !root.isBusy
                                onClicked: root.renewDhcp()
                            }
                        }
                    }

                    // 2x2 Network Telemetry Details Grid
                    GridLayout {
                        width: parent.width
                        columns: 2
                        rowSpacing: 6
                        columnSpacing: 10

                        // IPv4 Address (click to copy)
                        Rectangle {
                            Layout.fillWidth: true
                            height: 32
                            radius: 9
                            color: ipCopyMouse.containsMouse ? Theme.alpha(Theme.surface, 0.8) : Theme.alpha(Theme.background, 0.45)
                            border.width: 1
                            border.color: Theme.alpha(Theme.foreground, 0.06)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 8
                                spacing: 4

                                Text {
                                    text: "IPv4"
                                    font.family: "Outfit"
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    color: Theme.muted
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: (root.currentDevice && root.currentDevice.ip4_address) ? root.currentDevice.ip4_address : "—"
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: Theme.foreground
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignRight
                                }

                                Image {
                                    Layout.preferredWidth: 11
                                    Layout.preferredHeight: 11
                                    sourceSize: Qt.size(22, 22)
                                    source: root.copySvg
                                    visible: !!(root.currentDevice && root.currentDevice.ip4_address)
                                    opacity: ipCopyMouse.containsMouse ? 1.0 : 0.45
                                }
                            }

                            MouseArea {
                                id: ipCopyMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.currentDevice && root.currentDevice.ip4_address) {
                                        var ipOnly = root.currentDevice.ip4_address.split("/")[0]
                                        Quickshell.execDetached(["wl-copy", ipOnly])
                                        root.showBanner("Copied IP " + ipOnly, false)
                                    }
                                }
                            }
                        }

                        // Gateway
                        Rectangle {
                            Layout.fillWidth: true
                            height: 32
                            radius: 9
                            color: Theme.alpha(Theme.background, 0.45)
                            border.width: 1
                            border.color: Theme.alpha(Theme.foreground, 0.06)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 9
                                spacing: 4

                                Text {
                                    text: "GW"
                                    font.family: "Outfit"
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    color: Theme.muted
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: (root.currentDevice && root.currentDevice.ip4_gateway) ? root.currentDevice.ip4_gateway : "—"
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: Theme.foreground
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }

                        // DNS Servers (spans full width)
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.columnSpan: 2
                            height: 28
                            radius: 8
                            color: Theme.alpha(Theme.background, 0.45)
                            border.width: 1
                            border.color: Theme.alpha(Theme.foreground, 0.06)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 9
                                spacing: 6

                                Text {
                                    text: "DNS"
                                    font.family: "Outfit"
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    color: Theme.muted
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: (root.currentDevice && root.currentDevice.ip4_dns && root.currentDevice.ip4_dns.length > 0)
                                          ? root.currentDevice.ip4_dns.join(", ")
                                          : "—"
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: Theme.alpha(Theme.foreground, 0.85)
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }
                    }
                }
            }

            // Status toast / error banner (compact)
            Rectangle {
                width: parent.width
                height: root.statusBanner.length > 0 ? 26 : 0
                visible: root.statusBanner.length > 0
                radius: 8
                color: root.statusIsError ? Theme.alpha("#ef4444", 0.16) : Theme.alpha(Theme.accent, 0.16)
                border.width: 1
                border.color: root.statusIsError ? Theme.alpha("#ef4444", 0.45) : Theme.alpha(Theme.accent, 0.4)

                Text {
                    anchors.centerIn: parent
                    text: root.statusBanner
                    font.family: "Outfit"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: root.statusIsError ? "#ef4444" : Theme.accent
                    elide: Text.ElideRight
                    width: parent.width - 16
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            // 3. PROFILES SECTION HEADER
            RowLayout {
                width: parent.width
                height: 24

                Text {
                    text: "WIRED PROFILES"
                    font.family: "Outfit"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    font.letterSpacing: 1.1
                    color: Theme.muted
                }

                Rectangle {
                    width: 20
                    height: 16
                    radius: 8
                    color: Theme.alpha(Theme.surface, 0.7)

                    Text {
                        anchors.centerIn: parent
                        text: root.profiles.length.toString()
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }
                }

                Item { Layout.fillWidth: true }

                // + New Profile Button
                Rectangle {
                    height: 24
                    width: newProfRow.implicitWidth + 14
                    radius: 12
                    color: newProfMouse.containsMouse ? Theme.alpha(Theme.accent, 0.2) : Theme.alpha(Theme.surface, 0.6)
                    border.width: 1
                    border.color: newProfMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.1)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        id: newProfRow
                        anchors.centerIn: parent
                        spacing: 4

                        Image {
                            width: 10
                            height: 10
                            source: root.plusSvg
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: "New Profile"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: newProfMouse.containsMouse ? Theme.accent : Theme.foreground
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: newProfMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openCreateModal()
                    }
                }
            }

            // 4. SCROLLABLE CONNECTION PROFILES LIST
            ListView {
                id: profileListView
                width: parent.width
                height: parent.height - (telemetryCard.height + 38 + 24 + (root.devices.length > 1 ? 34 : 0) + (root.statusBanner.length > 0 ? 36 : 0) + 52)
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: root.profiles

                delegate: Rectangle {
                    id: profRow
                    width: profileListView.width
                    height: 56
                    radius: 12
                    color: modelData.active
                        ? Theme.alpha(Theme.accent, 0.16)
                        : (profMouse.containsMouse ? Theme.alpha(Theme.surface, 0.75) : Theme.alpha(Theme.surface, 0.35))
                    border.width: 1
                    border.color: modelData.active
                        ? Theme.alpha(Theme.accent, 0.45)
                        : (profMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : Theme.alpha(Theme.foreground, 0.06))

                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on border.color { ColorAnimation { duration: 120 } }

                    MouseArea {
                        id: profMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activateProfile(modelData)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 10

                        Image {
                            width: 18
                            height: 18
                            source: modelData.active ? root.ethernetAccentSvg : root.ethernetMutedSvg
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                spacing: 6

                                Text {
                                    text: modelData.name
                                    font.family: "Outfit"
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    color: modelData.active ? Theme.accent : Theme.foreground
                                    elide: Text.ElideRight
                                    Layout.maximumWidth: 165
                                }

                                Rectangle {
                                    visible: modelData.active
                                    width: 58
                                    height: 17
                                    radius: 8.5
                                    color: Theme.alpha(Theme.accent, 0.2)
                                    border.width: 1
                                    border.color: Theme.alpha(Theme.accent, 0.4)

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 4

                                        Rectangle {
                                            width: 5
                                            height: 5
                                            radius: 2.5
                                            color: "#10b981"
                                            anchors.verticalCenter: parent.verticalCenter
                                        }

                                        Text {
                                            text: "Active"
                                            font.family: "Outfit"
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                            color: Theme.accent
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }
                                }

                                Rectangle {
                                    width: modeBadgeTxt.implicitWidth + 10
                                    height: 16
                                    radius: 8
                                    color: Theme.alpha(Theme.foreground, 0.08)

                                    Text {
                                        id: modeBadgeTxt
                                        anchors.centerIn: parent
                                        text: modelData.ip4_method === "manual" ? "Static" : "DHCP"
                                        font.family: "Outfit"
                                        font.pixelSize: 9
                                        font.weight: Font.DemiBold
                                        color: Theme.muted
                                    }
                                }
                            }

                            Text {
                                text: {
                                    var parts = []
                                    if (modelData.ip4_method === "manual" && modelData.ip4_addresses) {
                                        parts.push(modelData.ip4_addresses)
                                    } else {
                                        parts.push("Automatic IPv4")
                                    }
                                    if (modelData.ip4_dns) {
                                        parts.push("DNS " + modelData.ip4_dns)
                                    }
                                    if (modelData.mtu && modelData.mtu !== "auto") {
                                        parts.push("MTU " + modelData.mtu)
                                    }
                                    return parts.join(" • ")
                                }
                                font.family: "Outfit"
                                font.pixelSize: 10
                                color: Theme.muted
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        // Configure Profile Button (replaces nmtui)
                        Rectangle {
                            width: 28
                            height: 28
                            radius: 14
                            color: editMouse.containsMouse ? Theme.alpha(Theme.accent, 0.2) : Theme.alpha(Theme.surface, 0.65)
                            border.width: 1
                            border.color: editMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.1)

                            Image {
                                anchors.centerIn: parent
                                width: 13
                                height: 13
                                source: root.slidersSvg
                            }

                            MouseArea {
                                id: editMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openConfigModal(modelData)
                            }
                        }

                        // Disconnect Button when Active
                        Rectangle {
                            width: 26
                            height: 26
                            radius: 13
                            visible: modelData.active
                            color: disProfMouse.containsMouse ? Theme.alpha("#ef4444", 0.25) : Theme.alpha("#ef4444", 0.12)
                            border.width: 1
                            border.color: Theme.alpha("#ef4444", 0.35)

                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                font.pixelSize: 10
                                color: "#ef4444"
                                font.weight: Font.Bold
                            }

                            MouseArea {
                                id: disProfMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.disconnectProfile(modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    // ── PROFILE CONFIGURATION MODAL (REPLACES NMTUI) ─────────────────────────
    Rectangle {
        id: configOverlay
        anchors.fill: parent
        radius: 20
        color: Theme.alpha(Theme.background, 0.82)
        visible: root.configModalOpen
        opacity: root.configModalOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 160 } }

        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (!root.isBusy) root.configModalOpen = false
            }
        }

        Rectangle {
            id: configCard
            width: parent.width - 32
            height: configMainCol.implicitHeight + 30
            radius: 18
            color: Theme.alpha(Theme.background, 0.96)
            border.width: 1
            border.color: root.modalError ? Theme.alpha("#ef4444", 0.65) : Theme.alpha(Theme.accent, 0.42)
            anchors.centerIn: parent
            clip: true
            transform: Translate { id: configShake; x: 0 }

            MouseArea {
                anchors.fill: parent
            }

            Column {
                id: configMainCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 15
                spacing: 10

                // Header
                RowLayout {
                    width: parent.width
                    spacing: 8

                    Image {
                        width: 16
                        height: 16
                        source: root.ethernetAccentSvg
                    }

                    Text {
                        Layout.fillWidth: true
                        text: "Configure Ethernet Profile"
                        font.family: "Outfit"
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    // Delete button (only if > 1 profile exists)
                    Rectangle {
                        width: 28
                        height: 28
                        radius: 14
                        visible: root.profiles.length > 1
                        color: delMouse.containsMouse ? Theme.alpha("#ef4444", 0.22) : Theme.alpha("#ef4444", 0.1)
                        border.width: 1
                        border.color: Theme.alpha("#ef4444", 0.35)

                        Image {
                            anchors.centerIn: parent
                            width: 13
                            height: 13
                            source: root.trashSvg
                        }

                        MouseArea {
                            id: delMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !root.isBusy
                            onClicked: root.deleteEditingProfile()
                        }
                    }
                }

                // Profile Name Input
                Column {
                    width: parent.width
                    spacing: 4

                    Text {
                        text: "PROFILE NAME"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                        color: Theme.muted
                    }

                    Rectangle {
                        width: parent.width
                        height: 34
                        radius: 9
                        color: Theme.alpha(Theme.surface, 0.6)
                        border.width: 1
                        border.color: profNameInput.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                        TextInput {
                            id: profNameInput
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            text: root.editName
                            font.family: "Outfit"
                            font.pixelSize: 12
                            color: Theme.foreground
                            selectByMouse: true
                            clip: true
                            onTextChanged: root.editName = text
                        }
                    }
                }

                // IPv4 Method Segmented Toggle (DHCP vs Static)
                Column {
                    width: parent.width
                    spacing: 4

                    Text {
                        text: "IPV4 CONFIGURATION"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        font.letterSpacing: 0.8
                        color: Theme.muted
                    }

                    Rectangle {
                        width: parent.width
                        height: 32
                        radius: 10
                        color: Theme.alpha(Theme.surface, 0.5)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)

                        Row {
                            anchors.fill: parent
                            anchors.margins: 3
                            spacing: 4

                            Rectangle {
                                width: (parent.width - 4) / 2
                                height: parent.height
                                radius: 7
                                color: root.editMethod === "auto" ? Theme.accent : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "Automatic (DHCP)"
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: root.editMethod === "auto" ? Font.Bold : Font.Medium
                                    color: root.editMethod === "auto" ? Theme.background : Theme.foreground
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.editMethod = "auto"
                                }
                            }

                            Rectangle {
                                width: (parent.width - 4) / 2
                                height: parent.height
                                radius: 7
                                color: root.editMethod === "manual" ? Theme.accent : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "Manual (Static)"
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: root.editMethod === "manual" ? Font.Bold : Font.Medium
                                    color: root.editMethod === "manual" ? Theme.background : Theme.foreground
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.editMethod = "manual"
                                }
                            }
                        }
                    }
                }

                // Static IP & Gateway Inputs (when Manual)
                RowLayout {
                    width: parent.width
                    spacing: 8
                    visible: root.editMethod === "manual"

                    Column {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            text: "IP / CIDR"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: Theme.muted
                        }

                        Rectangle {
                            width: parent.width
                            height: 34
                            radius: 9
                            color: Theme.alpha(Theme.surface, 0.6)
                            border.width: 1
                            border.color: ipInput.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                            TextInput {
                                id: ipInput
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.editAddresses
                                font.family: "Outfit"
                                font.pixelSize: 12
                                color: Theme.foreground
                                selectByMouse: true
                                clip: true
                                onTextChanged: root.editAddresses = text

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: "192.168.10.50/24"
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    color: Theme.alpha(Theme.foreground, 0.32)
                                    visible: !ipInput.text && !ipInput.activeFocus
                                }
                            }
                        }
                    }

                    Column {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            text: "GATEWAY"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: Theme.muted
                        }

                        Rectangle {
                            width: parent.width
                            height: 34
                            radius: 9
                            color: Theme.alpha(Theme.surface, 0.6)
                            border.width: 1
                            border.color: gwInput.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                            TextInput {
                                id: gwInput
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.editGateway
                                font.family: "Outfit"
                                font.pixelSize: 12
                                color: Theme.foreground
                                selectByMouse: true
                                clip: true
                                onTextChanged: root.editGateway = text

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: "192.168.10.1"
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    color: Theme.alpha(Theme.foreground, 0.32)
                                    visible: !gwInput.text && !gwInput.activeFocus
                                }
                            }
                        }
                    }
                }

                // DNS + MTU Row
                RowLayout {
                    width: parent.width
                    spacing: 8

                    Column {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 2
                        spacing: 4

                        Text {
                            text: "DNS SERVERS"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: Theme.muted
                        }

                        Rectangle {
                            width: parent.width
                            height: 34
                            radius: 9
                            color: Theme.alpha(Theme.surface, 0.6)
                            border.width: 1
                            border.color: dnsInput.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                            TextInput {
                                id: dnsInput
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.editDns
                                font.family: "Outfit"
                                font.pixelSize: 12
                                color: Theme.foreground
                                selectByMouse: true
                                clip: true
                                onTextChanged: root.editDns = text

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: "1.1.1.1, 1.0.0.1"
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    color: Theme.alpha(Theme.foreground, 0.32)
                                    visible: !dnsInput.text && !dnsInput.activeFocus
                                }
                            }
                        }
                    }

                    Column {
                        Layout.preferredWidth: 86
                        spacing: 4

                        Text {
                            text: "MTU"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: Theme.muted
                        }

                        Rectangle {
                            width: parent.width
                            height: 34
                            radius: 9
                            color: Theme.alpha(Theme.surface, 0.6)
                            border.width: 1
                            border.color: mtuInput.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                            TextInput {
                                id: mtuInput
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.editMtu
                                font.family: "Outfit"
                                font.pixelSize: 12
                                color: Theme.foreground
                                selectByMouse: true
                                clip: true
                                onTextChanged: root.editMtu = text
                            }
                        }
                    }
                }

                // Option Pills: Auto-connect & Ignore Auto DNS
                RowLayout {
                    width: parent.width
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        height: 30
                        radius: 8
                        color: root.editAutoconnect ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.surface, 0.45)
                        border.width: 1
                        border.color: root.editAutoconnect ? Theme.alpha(Theme.accent, 0.45) : Theme.alpha(Theme.foreground, 0.08)

                        Text {
                            anchors.centerIn: parent
                            text: root.editAutoconnect ? "Auto-connect: On" : "Auto-connect: Off"
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: root.editAutoconnect ? Theme.accent : Theme.muted
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.editAutoconnect = !root.editAutoconnect
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 30
                        radius: 8
                        visible: root.editMethod === "auto"
                        color: root.editIgnoreAutoDns ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.surface, 0.45)
                        border.width: 1
                        border.color: root.editIgnoreAutoDns ? Theme.alpha(Theme.accent, 0.45) : Theme.alpha(Theme.foreground, 0.08)

                        Text {
                            anchors.centerIn: parent
                            text: root.editIgnoreAutoDns ? "Custom DNS Only" : "Merge DHCP DNS"
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: root.editIgnoreAutoDns ? Theme.accent : Theme.muted
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.editIgnoreAutoDns = !root.editIgnoreAutoDns
                        }
                    }
                }

                // Error line
                Row {
                    width: parent.width
                    spacing: 6
                    visible: root.modalError.length > 0

                    Image {
                        width: 13
                        height: 13
                        source: root.alertSvg
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: root.modalError
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: "#ef4444"
                        wrapMode: Text.WordWrap
                        width: parent.width - 20
                    }
                }

                // Footer buttons
                RowLayout {
                    width: parent.width
                    height: 36
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 10
                        color: cancelCfgMouse.containsMouse ? Theme.alpha(Theme.surface, 0.8) : Theme.alpha(Theme.surface, 0.45)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.1)

                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.foreground
                        }

                        MouseArea {
                            id: cancelCfgMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (!root.isBusy) root.configModalOpen = false
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 10
                        color: root.isBusy ? Theme.alpha(Theme.accent, 0.5) : (saveCfgMouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
                        border.width: 1
                        border.color: Theme.accent

                        Text {
                            anchors.centerIn: parent
                            text: root.isBusy ? "Applying..." : "Save & Apply"
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.background
                        }

                        MouseArea {
                            id: saveCfgMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !root.isBusy
                            onClicked: root.saveConfigModal()
                        }
                    }
                }
            }
        }
    }

    // ── CREATE NEW PROFILE MODAL ─────────────────────────────────────────────
    Rectangle {
        id: createOverlay
        anchors.fill: parent
        radius: 20
        color: Theme.alpha(Theme.background, 0.82)
        visible: root.createModalOpen
        opacity: root.createModalOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 160 } }

        MouseArea {
            anchors.fill: parent
            onClicked: if (!root.isBusy) root.createModalOpen = false
        }

        Rectangle {
            width: parent.width - 56
            height: createCol.implicitHeight + 32
            radius: 18
            color: Theme.alpha(Theme.background, 0.96)
            border.width: 1
            border.color: root.createError ? Theme.alpha("#ef4444", 0.65) : Theme.alpha(Theme.accent, 0.42)
            anchors.centerIn: parent

            MouseArea { anchors.fill: parent }

            Column {
                id: createCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 16
                spacing: 12

                Text {
                    text: "New Wired Profile"
                    font.family: "Outfit"
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    color: Theme.foreground
                }

                Rectangle {
                    width: parent.width
                    height: 38
                    radius: 10
                    color: Theme.alpha(Theme.surface, 0.6)
                    border.width: 1
                    border.color: newProfInput.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                    TextInput {
                        id: newProfInput
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.newProfileName
                        font.family: "Outfit"
                        font.pixelSize: 12
                        color: Theme.foreground
                        selectByMouse: true
                        clip: true
                        onTextChanged: root.newProfileName = text
                        onAccepted: root.submitCreateProfile()
                    }
                }

                Text {
                    visible: root.createError.length > 0
                    text: root.createError
                    font.family: "Outfit"
                    font.pixelSize: 11
                    color: "#ef4444"
                }

                RowLayout {
                    width: parent.width
                    height: 36
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 10
                        color: Theme.alpha(Theme.surface, 0.5)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.1)

                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            font.family: "Outfit"
                            font.pixelSize: 12
                            color: Theme.foreground
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (!root.isBusy) root.createModalOpen = false
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 10
                        color: Theme.accent

                        Text {
                            anchors.centerIn: parent
                            text: root.isBusy ? "Creating..." : "Create"
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.background
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            enabled: !root.isBusy
                            onClicked: root.submitCreateProfile()
                        }
                    }
                }
            }
        }
    }
}
