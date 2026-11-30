import QtQuick
import Quickshell
import Quickshell.Io
import "."

Item {
    id: root

    implicitWidth: 444
    implicitHeight: Math.max((wifiDialog.isOpen || ethernetDialog.isOpen || bluetoothDialog.isOpen || audioMixerDialog.isOpen || nightLightDialog.isOpen || caffeineDialog.isOpen) ? 496 : 160, mainCol.implicitHeight)

    property bool active: false
    signal powerClicked()
    signal navigateToWeather()
    signal navigateToPage2()

    property var notificationList: []
    property real wallpaperTimestamp: Date.now()
    signal clearAllNotifications()
    signal dismissNotification(var notifId)
    signal dismissAppNotifications(string appName)

    property bool isAudioPlaying: false
    property var cavaBars: []
    property bool visualizerEnabled: true
    property string visualizerStyle: "wave"
    property int visualizerBarCount: 8
    property bool showWeatherPage: true
    property bool showStatusPage: true
    property bool swapSidePages: false
    property real animProgress: 1.0

    property alias isWifiDialogOpen: wifiDialog.isOpen
    property alias isEthernetDialogOpen: ethernetDialog.isOpen
    property alias isBluetoothDialogOpen: bluetoothDialog.isOpen
    property alias isAudioMixerOpen: audioMixerDialog.isOpen
    property alias isNightLightDialogOpen: nightLightDialog.isOpen
    property alias isCaffeineDialogOpen: caffeineDialog.isOpen
    property var profileBanner: null
    property int btRefreshTick: 0
    property int quickStateRefreshTick: 0
    function closeOtherDialogs(except) {
        if (except !== "wifi") wifiDialog.close()
        if (except !== "ethernet") ethernetDialog.close()
        if (except !== "bluetooth") bluetoothDialog.close()
        if (except !== "audio") audioMixerDialog.close()
        if (except !== "nightlight") nightLightDialog.close()
        if (except !== "caffeine") caffeineDialog.close()
    }
    function openWifiDialog() { closeOtherDialogs("wifi"); wifiDialog.open() }
    function closeWifiDialog() { wifiDialog.close() }
    function openEthernetDialog() { closeOtherDialogs("ethernet"); ethernetDialog.open() }
    function closeEthernetDialog() { ethernetDialog.close() }
    function openBluetoothDialog() { closeOtherDialogs("bluetooth"); bluetoothDialog.open() }
    function closeBluetoothDialog() { bluetoothDialog.close() }
    function openAudioMixerDialog() { closeOtherDialogs("audio"); audioMixerDialog.open() }
    function closeAudioMixerDialog() { audioMixerDialog.close() }
    function openNightLightDialog() { closeOtherDialogs("nightlight"); nightLightDialog.open() }
    function closeNightLightDialog() { nightLightDialog.close() }
    function openCaffeineDialog() { closeOtherDialogs("caffeine"); caffeineDialog.open() }
    function closeCaffeineDialog() { caffeineDialog.close() }

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string arrowRightSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="5" y1="12" x2="19" y2="12"/><polyline points="12 5 19 12 12 19"/></svg>')
    readonly property string arrowLeftSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="19" y1="12" x2="5" y2="12"/><polyline points="12 19 5 12 12 5"/></svg>')
    readonly property string volumeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14M15.54 8.46a5 5 0 0 1 0 7.07"/></svg>')
    readonly property string muteSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.error + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line x1="23" y1="9" x2="17" y2="15"/><line x1="17" y1="9" x2="23" y2="15"/></svg>')
    readonly property string brightnessSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg>')

    // ── THEME VARIANT SWITCHER ──────────────────────────────────────────────
    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }
    property string pendingVariant: ""
    readonly property var colorVariants: [
        { key: "vibrant", label: "Vib" },
        { key: "original", label: "Orig" },
        { key: "pastel", label: "Pastel" },
        { key: "warm", label: "Warm" },
        { key: "cool", label: "Cool" },
        { key: "muted", label: "Muted" },
        { key: "expressive", label: "Expr" }
    ]

    Process {
        id: variantSwitcherProc
        onExited: root.pendingVariant = ""
    }

    function applyColorVariant(variantKey) {
        if (!variantKey || variantSwitcherProc.running) return
        root.pendingVariant = variantKey
        variantSwitcherProc.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/hypr-colors.py", "--variant", variantKey]
        variantSwitcherProc.running = true
    }

    // ── AUDIO INTEGRATION ────────────────────────────────────────────────────
    property int currentVolume: 50
    property bool isMuted: false

    Process {
        id: volReader
        command: ["bash", "-c", "echo $(pamixer --get-volume):$(pamixer --get-mute)"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (!text) return
                var parts = text.trim().split(":")
                if (parts.length >= 2) {
                    var v = parseInt(parts[0], 10)
                    if (!isNaN(v)) root.currentVolume = v
                    root.isMuted = (parts[1].trim() === "true")
                }
            }
        }
    }

    Process { id: volSetter }

    Timer {
        id: volDebounceTimer
        interval: 30
        repeat: false
        onTriggered: {
            volSetter.running = false
            volSetter.command = ["pamixer", "--set-volume", root.currentVolume.toString()]
            volSetter.running = true
        }
    }

    function setVolume(val) {
        root.currentVolume = val
        root.isMuted = false
        volDebounceTimer.restart()
    }

    function toggleMute() {
        volSetter.running = false
        volSetter.command = ["pamixer", "-t"]
        volSetter.running = true
        root.isMuted = !root.isMuted
    }

    // ── DESKTOP BRIGHTNESS (ddcutil) ─────────────────────────────────────────
    property int currentBrightness: 50
    property int externalBrightness: -1
    onExternalBrightnessChanged: {
        if (externalBrightness >= 0 && externalBrightness !== root.currentBrightness) {
            root.currentBrightness = externalBrightness
        }
    }

    property int externalVolume: -1
    onExternalVolumeChanged: {
        if (externalVolume >= 0 && externalVolume !== root.currentVolume) {
            root.currentVolume = externalVolume
        }
    }

    Process {
        id: brightReader
        command: ["bash", "-c", "$HOME/.hyprconf/hypr/scripts/sh/brightness.sh get"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (!text) return
                var val = parseInt(text.trim(), 10)
                if (!isNaN(val) && val >= 0 && val <= 100) {
                    root.currentBrightness = val
                }
            }
        }
    }

    Process { id: brightSetter }

    Timer {
        id: brightDebounceTimer
        interval: 40
        repeat: false
        onTriggered: {
            brightSetter.running = false
            brightSetter.command = ["bash", "-c", "$HOME/.hyprconf/hypr/scripts/sh/brightness.sh set " + root.currentBrightness]
            brightSetter.running = true
        }
    }

    function setBrightness(val) {
        root.currentBrightness = val
        brightDebounceTimer.restart()
    }

    // ── CONTROL CENTER SCHEMA & PERSISTENCE ───────────────────────────────────
    property var controlCenterConfig: null
    property int controlCenterRevision: 0

    readonly property var defaultSections: [
        { "id": "header", "name": "Header Bar", "enabled": true },
        { "id": "profile", "name": "User Profile Card", "enabled": true },
        { "id": "palette", "name": "Color Palette / Theme Strip", "enabled": true },
        { "id": "quick_controls", "name": "Quick Controls Grid", "enabled": true },
        { "id": "notifications", "name": "Notifications & Weather Panel", "enabled": true },
        { "id": "footer", "name": "Footer Bar", "enabled": true }
    ]

    readonly property var defaultGridItems: [
        { "id": "network", "type": "toggle", "name": "Network", "x": 0, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
        { "id": "bluetooth", "type": "toggle", "name": "Bluetooth", "x": 1, "y": 0, "colSpan": 1, "rowSpan": 1, "enabled": true },
        { "id": "caffeine", "type": "toggle", "name": "Caffeine", "x": 0, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
        { "id": "nightlight", "type": "toggle", "name": "Night Light", "x": 1, "y": 1, "colSpan": 1, "rowSpan": 1, "enabled": true },
        { "id": "dnd", "type": "toggle", "name": "DND", "x": 0, "y": 2, "colSpan": 1, "rowSpan": 1, "enabled": true },
        { "id": "performance", "type": "toggle", "name": "Performance", "x": 1, "y": 2, "colSpan": 1, "rowSpan": 1, "enabled": true },
        { "id": "brightness", "type": "slider", "name": "Brightness", "x": 2, "y": 0, "colSpan": 1, "rowSpan": 3, "orientation": "vertical", "enabled": true },
        { "id": "volume", "type": "slider", "name": "Volume", "x": 3, "y": 0, "colSpan": 1, "rowSpan": 3, "orientation": "vertical", "enabled": true }
    ]

    readonly property bool isHeaderAtTop: {
        var _rev = root.controlCenterRevision
        var list = (root.controlCenterConfig && root.controlCenterConfig.sections) ? root.controlCenterConfig.sections : root.defaultSections
        var enabledIdx = 0
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].enabled !== false) {
                if (list[i].id === "header") return enabledIdx === 0
                enabledIdx++
            }
        }
        return true
    }

    readonly property var activeSections: {
        var _rev = root.controlCenterRevision
        var list = (root.controlCenterConfig && root.controlCenterConfig.sections && root.controlCenterConfig.sections.length > 0)
            ? root.controlCenterConfig.sections
            : root.defaultSections
        var res = []
        for (var i = 0; i < list.length; i++) {
            if (list[i] && list[i].enabled !== false) {
                res.push(list[i])
            }
        }
        return res
    }

    readonly property bool hasFooterSection: {
        for (var i = 0; i < root.activeSections.length; i++) {
            if (root.activeSections[i].id === "footer") return true
        }
        return false
    }

    readonly property var gridConfigItems: {
        var _rev = root.controlCenterRevision
        if (root.controlCenterConfig && root.controlCenterConfig.grid && root.controlCenterConfig.grid.items && root.controlCenterConfig.grid.items.length > 0) {
            var raw = root.controlCenterConfig.grid.items
            var out = []
            for (var i = 0; i < raw.length; i++) {
                out.push(raw[i])
            }
            return out
        }
        return root.defaultGridItems
    }

    onActiveChanged: {
        if (active) {
            if (root.profileBanner && typeof root.profileBanner.refreshMode === "function") {
                root.profileBanner.refreshMode()
            }
            if (!brightReader.running) brightReader.running = true
            if (!volReader.running) volReader.running = true
        }
    }

    // ── MAIN CONTENT COLUMN ──────────────────────────────────────────────────
    Column {
        id: mainCol
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 8
        opacity: root.animProgress
        transform: Translate { y: (1.0 - root.animProgress) * 14 }

        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on transform { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        // Dynamic Repeater for Enabled Control Center Sections
        Repeater {
            model: root.activeSections

            delegate: Item {
                id: secItem
                width: mainCol.width
                readonly property string secId: modelData.id || ""
                implicitHeight: secLoader.item ? ((secLoader.item.implicitHeight > 0) ? secLoader.item.implicitHeight : secLoader.item.height) : 0
                height: implicitHeight
                visible: implicitHeight > 0

                Loader {
                    id: secLoader
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: parent.height

                    sourceComponent: {
                        if (secId === "header") return headerComponent
                        if (secId === "profile") return profileComponent
                        if (secId === "palette") return paletteComponent
                        if (secId === "quick_controls") return gridComponent
                        if (secId === "notifications") return notifComponent
                        if (secId === "footer") return footerComponent
                        return null
                    }
                }
            }
        }

        // Fallback Spectrum Bar (only rendered here if Footer section is disabled; otherwise sits cleanly above Footer)
        Rectangle {
            id: bottomVisualizerBar
            width: parent.width
            height: (!root.hasFooterSection && root.isAudioPlaying && root.visualizerEnabled) ? 28 : 0
            radius: 12
            color: Theme.alpha(Theme.background, 0.42)
            border.color: Theme.alpha(Theme.foreground, 0.07)
            border.width: (!root.hasFooterSection && root.isAudioPlaying && root.visualizerEnabled) ? 1 : 0
            visible: (!root.hasFooterSection && root.isAudioPlaying && root.visualizerEnabled)
            clip: true

            opacity: (!root.hasFooterSection && root.isAudioPlaying && root.visualizerEnabled) ? Math.min(1.0, Math.max(0.0, (root.animProgress - 0.25) / 0.75)) : 0.0

            Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            AudioVisualizer {
                anchors.centerIn: parent
                active: root.active && !root.hasFooterSection && root.isAudioPlaying && root.visualizerEnabled
                wingMode: "full"
                barCount: root.visualizerBarCount
                style: root.visualizerStyle
                cavaValues: root.cavaBars
                height: 18
                barW: (root.visualizerStyle === "cava" ? 4.0 : 3.2)
                gap: 3.0
            }
        }
    }

    // ── SECTION COMPONENTS ───────────────────────────────────────────────────

    // 1. Header Bar Component
    Component {
        id: headerComponent
        Item {
            width: parent.width
            implicitHeight: (!root.isHeaderAtTop && hdrLoader.item) ? hdrLoader.item.implicitHeight : 0
            height: implicitHeight
            visible: !root.isHeaderAtTop

            Loader {
                id: hdrLoader
                width: parent.width
                active: !root.isHeaderAtTop
                sourceComponent: ControlCenterHeader {
                    width: parent.width
                }
            }
        }
    }

    // 2. User Profile Card Component
    Component {
        id: profileComponent
        ProfileBanner {
            id: bannerInstance
            width: parent.width
            implicitHeight: 84
            height: 84
            wallpaperTimestamp: root.wallpaperTimestamp
            onPowerClicked: root.powerClicked()

            Component.onCompleted: {
                root.profileBanner = bannerInstance
            }
            Component.onDestruction: {
                if (root.profileBanner === bannerInstance) root.profileBanner = null
            }
        }
    }

    // 3. Spectral Color Palette / Theme Variant Rail
    Component {
        id: paletteComponent
        Rectangle {
            id: variantStrip
            width: parent.width
            implicitHeight: 28
            height: 28
            radius: 11
            color: Theme.alpha(Theme.background, 0.44)
            border.color: Theme.alpha(Theme.foreground, 0.07)
            border.width: 1
            clip: true

            Row {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 6
                spacing: 8

                // Live 4-token wallpaper palette DNA pips
                Row {
                    id: swatchRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Repeater {
                        model: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.accent]
                        delegate: Rectangle {
                            width: 8
                            height: 8
                            radius: 4
                            color: modelData
                            border.width: 1
                            border.color: Theme.alpha(Theme.foreground, 0.22)
                            Behavior on color { ColorAnimation { duration: 220 } }
                        }
                    }
                }

                // Hairline separator
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 12
                    color: Theme.alpha(Theme.foreground, 0.08)
                }

                // 7 sleek translucent HUD variant tabs
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - swatchRow.width - 17 - 8
                    spacing: 3

                    Repeater {
                        model: root.colorVariants
                        delegate: Rectangle {
                            readonly property string activeVar: root.pendingVariant !== "" ? root.pendingVariant : (Theme.variant || "vibrant")
                            readonly property bool isCurrent: activeVar === modelData.key
                            width: (parent.width - 6 * 3) / 7
                            height: 20
                            radius: 7
                            anchors.verticalCenter: parent.verticalCenter
                            color: isCurrent
                                ? Theme.alpha(Theme.accent, root.pendingVariant === modelData.key ? 0.12 : 0.16)
                                : (varMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.07) : "transparent")
                            border.width: isCurrent ? 1 : 0
                            border.color: isCurrent ? Theme.alpha(Theme.accent, 0.42) : "transparent"
                            Behavior on color { ColorAnimation { duration: 140 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.family: "Outfit"
                                font.pixelSize: 10
                                font.weight: isCurrent ? Font.DemiBold : Font.Medium
                                color: isCurrent ? Theme.accent : Theme.alpha(Theme.foreground, varMouse.containsMouse ? 0.88 : 0.56)
                                Behavior on color { ColorAnimation { duration: 140 } }
                            }

                            // Crisp bottom laser accent dash on active variant
                            Rectangle {
                                visible: isCurrent
                                width: 12
                                height: 2
                                radius: 1
                                color: Theme.accent
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: -1
                            }

                            MouseArea {
                                id: varMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.applyColorVariant(modelData.key)
                            }
                        }
                    }
                }
            }
        }
    }

    // 4. Quick Controls 4-Column Grid Component
    Component {
        id: gridComponent
        ControlCenterGrid {
            width: parent.width
            active: root.active
            gridItems: root.gridConfigItems
            configRevision: root.controlCenterRevision
            currentBrightness: root.currentBrightness
            currentVolume: root.currentVolume
            isMuted: root.isMuted
            btRefreshTick: root.btRefreshTick
            quickStateRefreshTick: root.quickStateRefreshTick
            onBrightnessChanged: function(val) { root.setBrightness(val) }
            onVolumeChanged: function(val) { root.setVolume(val) }
            onMuteToggled: root.toggleMute()
            onOpenWifiDialogRequested: root.openWifiDialog()
            onOpenEthernetDialogRequested: root.openEthernetDialog()
            onOpenBluetoothDialogRequested: root.openBluetoothDialog()
            onOpenAudioMixerRequested: root.openAudioMixerDialog()
            onOpenNightLightDialogRequested: root.openNightLightDialog()
            onOpenCaffeineDialogRequested: root.openCaffeineDialog()
            onCycleSystemModeRequested: {
                if (root.profileBanner && typeof root.profileBanner.cycleSystemMode === "function") {
                    root.profileBanner.cycleSystemMode()
                }
            }
        }
    }

    // 5. Notifications & Weather Panel Component
    Component {
        id: notifComponent
        BottomCard {
            width: parent.width
            implicitHeight: height
            height: {
                if (root.isAudioPlaying && root.visualizerEnabled) return 106
                if (root.notificationList && root.notificationList.length > 0) return 144
                return 126
            }

            Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            notificationsList: root.notificationList
            onClearAllNotifications: root.clearAllNotifications()
            onDismissNotification: function(notifId) { root.dismissNotification(notifId) }
            onDismissAppNotifications: function(appName) { root.dismissAppNotifications(appName) }
            onOpenWeatherRequested: root.navigateToWeather()
        }
    }

    // 6. Footer Navigation Bar (+ integrated Audio Spectrum strip above footer when playing)
    Component {
        id: footerComponent
        Item {
            width: parent.width
            implicitHeight: ((root.isAudioPlaying && root.visualizerEnabled) ? 36 : 0) + 22

            Column {
                id: footerCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: 8

                // Sleek Audio Spectrum Bar positioned naturally above Footer navigation
            Rectangle {
                id: footerVizBar
                width: parent.width
                height: (root.isAudioPlaying && root.visualizerEnabled) ? 28 : 0
                radius: 11
                color: Theme.alpha(Theme.background, 0.42)
                border.color: Theme.alpha(Theme.foreground, 0.07)
                border.width: (root.isAudioPlaying && root.visualizerEnabled) ? 1 : 0
                visible: (root.isAudioPlaying && root.visualizerEnabled)
                clip: true

                opacity: (root.isAudioPlaying && root.visualizerEnabled) ? Math.min(1.0, Math.max(0.0, (root.animProgress - 0.25) / 0.75)) : 0.0

                Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

                AudioVisualizer {
                    anchors.centerIn: parent
                    active: root.active && root.isAudioPlaying && root.visualizerEnabled
                    wingMode: "full"
                    barCount: root.visualizerBarCount
                    style: root.visualizerStyle
                    cavaValues: root.cavaBars
                    height: 18
                    barW: (root.visualizerStyle === "cava" ? 4.0 : 3.2)
                    gap: 3.0
                }
            }

            Item {
                id: footerNavRow
                width: parent.width
                height: 22

                readonly property bool hasLeftWing: root.swapSidePages ? root.showStatusPage : root.showWeatherPage
                readonly property bool hasRightWing: root.swapSidePages ? root.showWeatherPage : root.showStatusPage

                // Left: Ghost Prev Page Button (Weather or System depending on wing order)
                Rectangle {
                    visible: footerNavRow.hasLeftWing
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    height: 22
                    width: weatherBtnRow.width + 14
                    radius: 11
                    color: weatherBtnMouse.containsMouse ? Theme.alpha(Theme.accent, 0.14) : "transparent"
                    border.width: weatherBtnMouse.containsMouse ? 1 : 0
                    border.color: weatherBtnMouse.containsMouse ? Theme.alpha(Theme.accent, 0.40) : "transparent"
                    scale: weatherBtnMouse.pressed ? 0.94 : 1.0
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        id: weatherBtnRow
                        anchors.centerIn: parent
                        spacing: 4

                        Image {
                            width: 10; height: 10
                            source: root.arrowLeftSvg
                            opacity: weatherBtnMouse.containsMouse ? 1.0 : 0.65
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            text: root.swapSidePages ? "System" : "Weather"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: weatherBtnMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: weatherBtnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.swapSidePages ? root.navigateToPage2() : root.navigateToWeather()
                    }
                }

                // Centered Pagination Dots
                Row {
                    anchors.centerIn: parent
                    spacing: 7

                    // Dot Left
                    Rectangle {
                        visible: footerNavRow.hasLeftWing
                        width: 5; height: 4; radius: 2
                        color: dot1Mouse.containsMouse ? (root.swapSidePages ? Theme.accent : "#38bdf8") : Theme.alpha(Theme.foreground, 0.24)
                        Behavior on color { ColorAnimation { duration: 150 } }

                        MouseArea {
                            id: dot1Mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.swapSidePages ? root.navigateToPage2() : root.navigateToWeather()
                        }
                    }

                    // Dot Center: Control Center (Page 2) - ACTIVE
                    Rectangle {
                        width: 20; height: 4; radius: 2
                        color: Theme.accent
                        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }

                    // Dot Right
                    Rectangle {
                        visible: footerNavRow.hasRightWing
                        width: 5; height: 4; radius: 2
                        color: dot3Mouse.containsMouse ? (root.swapSidePages ? "#38bdf8" : Theme.foreground) : Theme.alpha(Theme.foreground, 0.24)
                        Behavior on color { ColorAnimation { duration: 150 } }

                        MouseArea {
                            id: dot3Mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.swapSidePages ? root.navigateToWeather() : root.navigateToPage2()
                        }
                    }
                }

                // Right: Ghost Next Page Button (System or Weather depending on wing order)
                Rectangle {
                    visible: footerNavRow.hasRightWing
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 22
                    width: nextRow.width + 14
                    radius: 11
                    color: nextMouse.containsMouse ? Theme.alpha(Theme.accent, 0.14) : "transparent"
                    border.width: nextMouse.containsMouse ? 1 : 0
                    border.color: nextMouse.containsMouse ? Theme.alpha(Theme.accent, 0.40) : "transparent"
                    scale: nextMouse.pressed ? 0.94 : 1.0
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        id: nextRow
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            text: root.swapSidePages ? "Weather" : "System"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: nextMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Image {
                            width: 10; height: 10
                            source: root.arrowRightSvg
                            opacity: nextMouse.containsMouse ? 1.0 : 0.65
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: nextMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.swapSidePages ? root.navigateToWeather() : root.navigateToPage2()
                    }
                }
            }
            }
        }
    }

    // ── WI-FI, ETHERNET, BLUETOOTH & AUDIO MIXER OVERLAYS ────────────────────
    WifiNetworkDialog {
        id: wifiDialog
    }

    EthernetNetworkDialog {
        id: ethernetDialog
    }

    BluetoothDialog {
        id: bluetoothDialog
        onPowerStateChanged: root.btRefreshTick++
        onClosed: root.btRefreshTick++
    }

    AudioMixerDialog {
        id: audioMixerDialog
        onMasterVolumeUpdated: function(vol, muted) {
            root.currentVolume = vol
            root.isMuted = muted
        }
    }

    NightLightDialog {
        id: nightLightDialog
        onStatusUpdated: root.quickStateRefreshTick++
        onClosed: root.quickStateRefreshTick++
    }

    CaffeineDialog {
        id: caffeineDialog
        onStatusUpdated: root.quickStateRefreshTick++
        onClosed: root.quickStateRefreshTick++
    }
}
