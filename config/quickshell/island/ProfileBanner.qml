import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "."
import "./effects_mod" as Effects

Rectangle {
    id: root

    implicitWidth: 444
    implicitHeight: 84
    radius: 16
    color: "transparent"

    property string uptimeString: "up 0h 00m"
    property real wallpaperTimestamp: Date.now()
    property real avatarTimestamp: Date.now()

    readonly property string userName: {
        var u = Quickshell.env("USER")
        return (u && u.length > 0) ? u : "user"
    }

    property string hostName: "archlinux"

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : ("/home/" + root.userName)
    }

    // Dynamic Hostname Reader
    Process {
        id: hostReader
        command: ["bash", "-c", "cat /etc/hostname 2>/dev/null || hostname 2>/dev/null || uname -n"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (text && text.trim().length > 0) root.hostName = text.trim()
            }
        }
    }


    signal powerClicked()

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string powerSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.error + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M18.36 6.64a9 9 0 1 1-12.73 0"/><line x1="12" y1="2" x2="12" y2="12"/></svg>')
    readonly property string desktopSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="3" width="20" height="14" rx="2"/><line x1="8" y1="21" x2="16" y2="21"/><line x1="12" y1="17" x2="12" y2="21"/></svg>')
    readonly property string gamepadSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="6" x2="10" y1="12" y2="12"/><line x1="8" x2="8" y1="10" y2="14"/><line x1="15" x2="15.01" y1="13" y2="13"/><line x1="18" x2="18.01" y1="11" y2="11"/><path d="M17.32 5H6.68a4 4 0 0 0-3.98 3.59C2.6 9.42 2 14.46 2 16a3 3 0 0 0 3 3c1 0 1.5-.5 2-1l1.41-1.41A2 2 0 0 1 9.83 16h4.34a2 2 0 0 1 1.41.59L17 18c.5.5 1 1 2 1a3 3 0 0 0 3-3c0-1.55-.6-6.58-.69-7.26A4 4 0 0 0 17.32 5z"/></svg>')
    readonly property string presentationSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.secondary + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M2 3h20"/><path d="M21 3v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V3"/><path d="m7 21 5-5 5 5"/></svg>')
    readonly property string cameraSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M23 19a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h4l2-3h6l2 3h4a2 2 0 0 1 2 2z"/><circle cx="12" cy="13" r="4"/></svg>')

    property int systemMode: 0

    Process {
        id: modeReader
        command: ["sh", "-c", "cat " + root.homeDir + "/.local/share/hyprconf/.cache/system_mode.state 2>/dev/null || cat " + root.homeDir + "/.local/share/hyprconf/.cache/gamemode.state 2>/dev/null || echo '0'"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (!text) return
                var m = parseInt(text.trim())
                if (!isNaN(m)) root.systemMode = m
            }
            onStreamFinished: {
                if (!text) return
                var m = parseInt(text.trim())
                if (!isNaN(m)) root.systemMode = m
            }
        }
    }

    Timer {
        interval: 5000
        running: root.opacity > 0.05
        repeat: true
        onTriggered: {
            if (!modeReader.running) modeReader.running = true
        }
    }

    function refreshMode() {
        modeReader.running = false
        modeReader.running = true
    }

    function cycleSystemMode() {
        var nextMode = (root.systemMode + 1) % 3
        root.systemMode = nextMode
        actionProc.command = ["bash", "-c", "$HOME/.hyprconf/hypr/scripts/sh/system-mode.sh --set " + nextMode]
        actionProc.running = true
    }

    // Live Uptime Reader (direct awk on /proc/uptime, zero-overhead)
    Process {
        id: uptimeReader
        command: ["awk", "{s=int($1); h=int(s/3600); m=int((s%3600)/60); printf \"up %dh %02dm\", h, m}", "/proc/uptime"]
        running: true
        stdout: StdioCollector {
            onTextChanged: {
                if (text && text.trim().length > 0) root.uptimeString = text.trim()
            }
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: {
            if (!uptimeReader.running) uptimeReader.running = true
        }
    }

    // Avatar Picker Process
    Process {
        id: avatarPicker
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/pick-avatar.py"]
        stdout: StdioCollector {
            onTextChanged: {
                if (!text || text.trim().length === 0) return
                try {
                    var res = JSON.parse(text.trim())
                    if (res.status === "success") {
                        root.avatarTimestamp = Date.now()
                    }
                } catch(e) {}
            }
        }
        onExited: function() {
            root.avatarTimestamp = Date.now()
        }
    }

    // Avatar Reset Process
    Process {
        id: avatarResetter
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/pick-avatar.py", "--reset"]
        onExited: function() {
            root.avatarTimestamp = Date.now()
        }
    }

    Process { id: actionProc }

    // ── WALLPAPER BACKGROUND WITH TRUE ALPHA MASK (RADIUS: 18) ───────────────
    readonly property FileView _wallWatcher: FileView {
        path: root.homeDir + "/.hyprconf/hypr/.cache/.wallpaper"
        watchChanges: true
        onFileChanged: {
            root.wallpaperTimestamp = Date.now()
        }
    }

    Item {
        id: bannerMask
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        visible: false

        Rectangle {
            anchors.fill: parent
            radius: 16
            color: "#ffffff"
            antialiasing: true
        }
    }

    Image {
        id: rawWallBg
        anchors.fill: parent
        source: "file://" + root.homeDir + "/.hyprconf/hypr/.cache/current_wallpaper.png?t=" + root.wallpaperTimestamp
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(444, 100)
        cache: false
        asynchronous: false
        smooth: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: rawWallBg
        visible: rawWallBg.status === Image.Ready
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: bannerMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    // Architectural directional obsidian HUD vignette (crisp dark left scrim blending subtly into wallpaper right)
    Rectangle {
        anchors.fill: parent
        radius: 16
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Theme.alpha(Theme.background, 0.90) }
            GradientStop { position: 0.55; color: Theme.alpha(Theme.background, 0.78) }
            GradientStop { position: 1.0; color: Theme.alpha(Theme.background, 0.64) }
        }

        GlassRim {
            horizontalInset: 16
            peakOpacity: 0.95
        }
    }

    // Minimal hairline obsidian glass frame
    Rectangle {
        anchors.fill: parent
        radius: 16
        color: "transparent"
        border.color: Theme.alpha(Theme.foreground, 0.08)
        border.width: 1
        z: 2

        Effects.SpotlightBorder {
            cornerRadius: 16
            borderWidth: 1.4
            spotRadius: 150
            proximityMargin: 16
            glowColor: Theme.foreground
        }
    }

    // ── CONTENT ROW ──────────────────────────────────────────────────────────
    Item {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.topMargin: 12
        anchors.bottomMargin: 12

        // Sleek circular user avatar with subtle luminous ring & hover camera overlay
        Item {
            id: avatarContainer
            width: 54
            height: 54
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                id: avatarFrame
                anchors.fill: parent
                radius: 27
                color: Theme.alpha(Theme.surface, 0.85)
                border.color: avatarMouse.containsMouse ? Qt.lighter(Theme.accent, 1.2) : Theme.alpha(Theme.accent, 0.72)
                border.width: avatarMouse.containsMouse ? 2 : 1.5
                scale: avatarMouse.containsMouse ? 1.04 : 1.0

                Behavior on border.color { ColorAnimation { duration: 150 } }
                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                Item {
                    id: avatarMask
                    anchors.centerIn: parent
                    width: 48
                    height: 48
                    layer.enabled: true
                    layer.smooth: true
                    visible: false

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "#ffffff"
                        antialiasing: true
                    }
                }

                Image {
                    id: rawAvatar
                    anchors.centerIn: parent
                    width: 48
                    height: 48
                    source: "file://" + root.homeDir + "/.hyprconf/hypr/.cache/.face?t=" + root.avatarTimestamp
                    fillMode: Image.PreserveAspectCrop
                    cache: false
                    asynchronous: false
                    smooth: true
                    mipmap: true
                    sourceSize: Qt.size(96, 96)
                    visible: false
                }

                MultiEffect {
                    anchors.centerIn: parent
                    width: 48
                    height: 48
                    source: rawAvatar
                    visible: rawAvatar.status === Image.Ready
                    autoPaddingEnabled: false
                    maskEnabled: true
                    maskSource: avatarMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }

                // Dark frosted glass camera overlay on hover
                Rectangle {
                    anchors.centerIn: parent
                    width: 48
                    height: 48
                    radius: 24
                    color: Theme.alpha(Theme.background, 0.70)
                    opacity: avatarMouse.containsMouse ? 1.0 : 0.0
                    clip: true

                    Behavior on opacity { NumberAnimation { duration: 150 } }

                    Image {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        source: root.cameraSvg
                    }
                }
            }

            MouseArea {
                id: avatarMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                z: 5
                onClicked: function(mouse) {
                    if (mouse.button === Qt.RightButton) {
                        avatarResetter.running = false
                        avatarResetter.running = true
                    } else {
                        avatarPicker.running = false
                        avatarPicker.running = true
                    }
                }
            }
        }

        // Clean Identity + Telemetry Block
        Column {
            anchors.left: avatarContainer.right
            anchors.leftMargin: 13
            anchors.right: actionsRow.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Row {
                spacing: 6

                Text {
                    text: root.userName
                    font.family: "Outfit"
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    color: Theme.foreground
                    elide: Text.ElideRight
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Text {
                text: root.userName + "@" + root.hostName
                font.family: "Outfit"
                font.pixelSize: 11
                font.weight: Font.Medium
                color: Theme.alpha(Theme.foreground, 0.56)
                elide: Text.ElideRight
                width: parent.width
            }

            Row {
                spacing: 5
                topPadding: 2

                Rectangle {
                    width: uptimeLbl.implicitWidth + 10
                    height: 16
                    radius: 5
                    color: Theme.alpha(Theme.foreground, 0.06)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)

                    Text {
                        id: uptimeLbl
                        anchors.centerIn: parent
                        text: root.uptimeString
                        font.family: "JetBrains Mono"
                        font.pixelSize: 9
                        font.weight: Font.Medium
                        color: Theme.alpha(Theme.accent, 0.92)
                    }
                }
            }
        }

        // Streamlined HUD Command Cluster (System Mode Pill + Power)
        Row {
            id: actionsRow
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            // System Mode Switcher Capsule (0 Normal, 1 Game, 2 Class)
            Rectangle {
                id: modeBtn
                height: 28
                width: modeRow.implicitWidth + 18
                radius: 14
                readonly property int currentMode: root.systemMode
                color: modeMouse.containsMouse
                       ? (currentMode === 1 ? Theme.alpha(Theme.accent, 0.28) : (currentMode === 2 ? Theme.alpha(Theme.secondary, 0.28) : Theme.alpha(Theme.surface, 0.78)))
                       : (currentMode === 1 ? Theme.alpha(Theme.accent, 0.16) : (currentMode === 2 ? Theme.alpha(Theme.secondary, 0.16) : Theme.alpha(Theme.background, 0.55)))
                border.color: modeMouse.containsMouse
                              ? (currentMode === 1 ? Theme.accent : (currentMode === 2 ? Theme.secondary : Theme.alpha(Theme.foreground, 0.22)))
                              : (currentMode === 1 ? Theme.alpha(Theme.accent, 0.48) : (currentMode === 2 ? Theme.alpha(Theme.secondary, 0.48) : Theme.alpha(Theme.foreground, 0.10)))
                border.width: 1
                scale: modeMouse.pressed ? 0.93 : (modeMouse.containsMouse ? 1.03 : 1.0)
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 150 } }
                Behavior on border.color { ColorAnimation { duration: 150 } }

                Row {
                    id: modeRow
                    anchors.centerIn: parent
                    spacing: 5

                    Image {
                        width: 12
                        height: 12
                        anchors.verticalCenter: parent.verticalCenter
                        source: modeBtn.currentMode === 1 ? root.gamepadSvg : (modeBtn.currentMode === 2 ? root.presentationSvg : root.desktopSvg)
                    }

                    Text {
                        text: modeBtn.currentMode === 1 ? "Game" : (modeBtn.currentMode === 2 ? "Class" : "Normal")
                        font.family: "Outfit"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: modeBtn.currentMode === 1 ? Theme.accent : (modeBtn.currentMode === 2 ? Theme.secondary : Theme.foreground)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                MouseArea {
                    id: modeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cycleSystemMode()
                }
            }

            // Power button
            Rectangle {
                width: 28
                height: 28
                radius: 14
                color: pwrMouse.containsMouse ? Theme.alpha(Theme.error, 0.22) : Theme.alpha(Theme.background, 0.55)
                border.color: pwrMouse.containsMouse ? Theme.alpha(Theme.error, 0.75) : Theme.alpha(Theme.foreground, 0.10)
                border.width: 1
                scale: pwrMouse.pressed ? 0.92 : (pwrMouse.containsMouse ? 1.05 : 1.0)
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 140 } }
                Behavior on border.color { ColorAnimation { duration: 140 } }

                Image { anchors.centerIn: parent; width: 13; height: 13; source: root.powerSvg }

                MouseArea {
                    id: pwrMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.powerClicked()
                }
            }
        }
    }
}
