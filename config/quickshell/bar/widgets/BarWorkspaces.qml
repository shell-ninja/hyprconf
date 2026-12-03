import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import ".."

Pill {
    id: rootPill
    hPad: 4
    clickable: false

    readonly property int activeWs: (Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id > 0) ? Hyprland.focusedWorkspace.id : 1
    property var occupiedWorkspaces: []
    property var windowsByWs: ({})
    property int hoveredWsId: 0
    property int _lastWsId: 0
    onHoveredWsIdChanged: {
        if (hoveredWsId > 0) {
            _lastWsId = hoveredWsId
            wsTooltipCloseTimer.stop()
        }
    }

    Timer {
        id: wsTooltipCloseTimer
        interval: 90
        repeat: false
        onTriggered: {
            if (!wsTooltip.hovered) rootPill.hoveredWsId = 0
        }
    }

    function getWsWindows(wid) {
        return (rootPill.windowsByWs && rootPill.windowsByWs[wid]) ? rootPill.windowsByWs[wid] : []
    }

    readonly property var settings: (typeof bar !== "undefined" && bar && bar.widgetSettings && bar.widgetSettings.workspaces) ? bar.widgetSettings.workspaces : ({})
    readonly property string wsStyle: (settings.style !== undefined) ? settings.style : ((typeof bar !== "undefined" && bar && bar.workspaceStyle) ? bar.workspaceStyle : "kanji")
    readonly property int maxSlots: (settings.count !== undefined) ? Math.max(3, Math.min(10, parseInt(settings.count, 10))) : 5
    readonly property bool showAppIcons: (settings.show_app_icons !== undefined) ? settings.show_app_icons : true

    readonly property var wsLabels: {
        if (wsStyle === "number") return ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]
        if (wsStyle === "glyph") return ["✦", "◈", "◆", "❖", "⬡", "▲", "●", "★", "■", "⬢"]
        if (wsStyle === "dot") return ["•", "•", "•", "•", "•", "•", "•", "•", "•", "•"]
        return ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
    }

    function switchWorkspace(id) {
        Quickshell.execDetached(["hyprctl", "eval", "hl.dispatch(hl.dsp.focus({ workspace = " + id + " }))"])
    }

    function focusWindow(addr) {
        if (!addr) return
        Quickshell.execDetached(["hyprctl", "eval", "hl.dispatch(hl.dsp.focus({ window = 'address:" + addr + "' }))"])
    }

    function getAppIconSource(cls, title) {
        var c = (cls || "").toLowerCase()
        var h = (typeof bar !== "undefined" && bar && bar.homeDir) ? bar.homeDir : (Quickshell.env("HOME") || "/home")
        if (c.indexOf("brave") !== -1) {
            return "file://" + h + "/.local/share/icons/kora/apps/scalable/brave-desktop.svg"
        }
        return ""
    }

    function getAppSvgIcon(cls, title) {
        var c = (cls || "").toLowerCase()
        if (c.indexOf("kitty") !== -1 || c.indexOf("alacritty") !== -1 || c.indexOf("foot") !== -1 || c.indexOf("terminal") !== -1) return "terminal"
        if (c.indexOf("nvim") !== -1 || c.indexOf("code") !== -1 || c.indexOf("vim") !== -1 || c.indexOf("sublime") !== -1 || c.indexOf("antigravity") !== -1) return "code"
        if (c.indexOf("brave") !== -1 || c.indexOf("firefox") !== -1 || c.indexOf("zen") !== -1 || c.indexOf("chrome") !== -1 || c.indexOf("chromium") !== -1 || c.indexOf("edge") !== -1) return "globe"
        if (c.indexOf("thunar") !== -1 || c.indexOf("dolphin") !== -1 || c.indexOf("nautilus") !== -1 || c.indexOf("yazi") !== -1 || c.indexOf("files") !== -1) return "folder"
        if (c.indexOf("discord") !== -1 || c.indexOf("telegram") !== -1 || c.indexOf("slack") !== -1 || c.indexOf("signal") !== -1 || c.indexOf("wechat") !== -1) return "chat"
        if (c.indexOf("spotify") !== -1 || c.indexOf("music") !== -1 || c.indexOf("mpd") !== -1 || c.indexOf("vlc") !== -1) return "music"
        if (c.indexOf("gimp") !== -1 || c.indexOf("inkscape") !== -1 || c.indexOf("krita") !== -1 || c.indexOf("figma") !== -1 || c.indexOf("blender") !== -1) return "layout"
        if (c.indexOf("steam") !== -1 || c.indexOf("heroic") !== -1 || c.indexOf("lutris") !== -1 || c.indexOf("game") !== -1) return "gamepad"
        if (c.indexOf("settings") !== -1 || c.indexOf("control") !== -1 || c.indexOf("pavucontrol") !== -1) return "settings"
        return "window"
    }

    // Native zero-fork workspace & window aggregation via Hyprland.toplevels
    function rebuildWorkspaces() {
        var occ = []
        var byWs = {}
        var list = (Hyprland.toplevels && Hyprland.toplevels.values) ? Hyprland.toplevels.values : []
        for (var i = 0; i < list.length; i++) {
            var tl = list[i]
            if (!tl) continue
            var obj = tl.lastIpcObject || ({})
            if (obj.hidden || obj.mapped === false) continue
            var wid = (obj.workspace && obj.workspace.id) ? obj.workspace.id : (tl.workspace ? tl.workspace.id : -1)
            if (wid <= 0) continue
            if (occ.indexOf(wid) === -1) occ.push(wid)
            if (!byWs[wid]) byWs[wid] = []
            byWs[wid].push({
                title: tl.title || obj.title || obj.initialTitle || "Window",
                class: obj["class"] || obj.initialClass || "app",
                pid: obj.pid || 0,
                address: tl.address || ""
            })
        }
        rootPill.occupiedWorkspaces = occ
        rootPill.windowsByWs = byWs
    }

    Component.onCompleted: {
        rebuildWorkspaces()
        if (typeof bar !== "undefined" && bar) bar.wsTooltipItem = wsTooltip
    }
    Component.onDestruction: {
        if (typeof bar !== "undefined" && bar && bar.wsTooltipItem === wsTooltip) bar.wsTooltipItem = null
    }

    Connections {
        target: Hyprland.toplevels ? Hyprland.toplevels : null
        function onValuesChanged() { rootPill.rebuildWorkspaces() }
    }

    Connections {
        target: Hyprland

        function onFocusedWorkspaceChanged() {
            Hyprland.refreshToplevels()
            rootPill.rebuildWorkspaces()
        }

        function onRawEvent(event) {
            if (event.name === "workspace" || event.name === "workspacev2" ||
                event.name === "openwindow" || event.name === "closewindow" ||
                event.name === "movewindow" || event.name === "createworkspace" ||
                event.name === "destroyworkspace" || event.name === "windowtitlev2") {
                Hyprland.refreshToplevels()
                rootPill.rebuildWorkspaces()
            }
        }
    }

    Item {
        id: wsCluster
        implicitWidth: slotsRow.implicitWidth
        implicitHeight: rootPill.pillHeight

        // Sliding Glowing Medallion for Active Workspace
        Rectangle {
            id: activeMedallion
            readonly property Item targetItem: (rootPill.activeWs >= 1 && rootPill.activeWs <= rootPill.maxSlots && slotsRepeater.count >= rootPill.activeWs)
                ? slotsRepeater.itemAt(rootPill.activeWs - 1)
                : null

            x: targetItem ? targetItem.x : 0
            width: targetItem ? targetItem.width : 26
            height: parent.height - 4
            radius: height / 2
            color: Theme.accent
            y: 2
            z: 0
            visible: rootPill.activeWs >= 1 && rootPill.activeWs <= rootPill.maxSlots

            Behavior on x {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on width {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }

            // Outer subtle accent glow
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 4
                height: parent.height + 4
                radius: width / 2
                color: Theme.alpha(Theme.accent, 0.22)
                z: -1
            }
        }

        // Workspace Slots
        Row {
            id: slotsRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            z: 1

            Repeater {
                id: slotsRepeater
                model: rootPill.maxSlots
                delegate: Item {
                    id: slotItem
                    required property int index
                    readonly property int wsId: index + 1
                    readonly property bool isActive: (rootPill.activeWs === wsId)
                    readonly property var winList: rootPill.getWsWindows(wsId)
                    readonly property bool isOccupied: (winList && winList.length > 0)
                    readonly property string labelText: (index >= 0 && index < rootPill.wsLabels.length) ? rootPill.wsLabels[index] : wsId.toString()
                    readonly property int visibleAppCount: (rootPill.showAppIcons && winList) ? Math.min(2, winList.length) : 0

                    height: wsCluster.height
                    width: Math.max(28, 28 + visibleAppCount * 19)

                    Behavior on width {
                        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                    }

                    MouseArea {
                        id: slotMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            wsTooltipCloseTimer.stop()
                            rootPill.hoveredWsId = slotItem.wsId
                        }
                        onExited: {
                            if (rootPill.hoveredWsId === slotItem.wsId) {
                                wsTooltipCloseTimer.restart()
                            }
                        }
                        onClicked: {
                            rootPill.switchWorkspace(slotItem.wsId)
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: (slotItem.visibleAppCount > 0) ? 6 : 0
                        anchors.rightMargin: (slotItem.visibleAppCount > 0) ? 6 : 0
                        spacing: 5
                        z: 2

                        Text {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.fillWidth: (slotItem.visibleAppCount === 0)
                            horizontalAlignment: (slotItem.visibleAppCount === 0) ? Text.AlignHCenter : Text.AlignLeft
                            text: slotItem.labelText
                            font.family: "Outfit"
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: slotItem.isActive ? Theme.background : (slotItem.isOccupied ? Theme.secondary : Theme.foreground)
                            opacity: slotItem.isActive ? 1.0 : (slotMouse.containsMouse ? 1.0 : (slotItem.isOccupied ? 0.90 : 0.45))
                            scale: slotMouse.containsMouse ? 1.15 : 1.0

                            Behavior on opacity { NumberAnimation { duration: 160 } }
                            Behavior on scale {
                                NumberAnimation {
                                    duration: 280
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [ 0.42, 1.67, 0.21, 0.90, 1, 1 ]
                                }
                            }
                            Behavior on color { ColorAnimation { duration: 160 } }
                        }

                        // Mini App Icons
                        Repeater {
                            model: slotItem.visibleAppCount
                            delegate: Item {
                                required property int index
                                readonly property var appWin: slotItem.winList[index]
                                readonly property string iconPath: rootPill.getAppIconSource(appWin ? appWin.class : "", appWin ? appWin.title : "")
                                readonly property string svgName: rootPill.getAppSvgIcon(appWin ? appWin.class : "", appWin ? appWin.title : "")

                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: 15
                                implicitHeight: 15

                                Image {
                                    id: miniAppImg
                                    anchors.centerIn: parent
                                    width: 15
                                    height: 15
                                    source: parent.iconPath
                                    sourceSize: Qt.size(30, 30)
                                    fillMode: Image.PreserveAspectFit
                                    visible: parent.iconPath.length > 0 && status === Image.Ready
                                    asynchronous: true
                                    smooth: true
                                    mipmap: true
                                }

                                SvgIcon {
                                    anchors.centerIn: parent
                                    name: parent.svgName
                                    size: 13
                                    color: slotItem.isActive ? Theme.background : Theme.accent
                                    opacity: slotItem.isActive ? 0.95 : 0.88
                                    visible: miniAppImg.status !== Image.Ready
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: {
                                        wsTooltipCloseTimer.stop()
                                        rootPill.hoveredWsId = slotItem.wsId
                                    }
                                    onClicked: {
                                        if (appWin && appWin.address) {
                                            rootPill.focusWindow(appWin.address)
                                        } else {
                                            rootPill.switchWorkspace(slotItem.wsId)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Occupied multi-window micro-pill indicator (if no app icons shown)
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 1
                        width: slotItem.winList.length > 1 ? Math.min(11, 4 + slotItem.winList.length * 2) : 3
                        height: 3
                        radius: 1.5
                        color: slotItem.winList.length > 1 ? Theme.primary : Theme.secondary
                        visible: slotItem.isOccupied && !slotItem.isActive && slotItem.visibleAppCount === 0
                        opacity: visible ? 0.92 : 0.0
                        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                    }
                }
            }
        }

        // Rich Hover Tooltip displaying open windows on hovered workspace (Caelestia bouncy drop)
        BarTooltip {
            id: wsTooltip
            readonly property int displayWsId: (rootPill.hoveredWsId > 0) ? rootPill.hoveredWsId : rootPill._lastWsId
            readonly property var winList: rootPill.getWsWindows(displayWsId)
            readonly property var activeWinList: rootPill.getWsWindows(rootPill.hoveredWsId)

            anchorItem: wsCluster
            targetItem: (displayWsId >= 1 && displayWsId <= rootPill.maxSlots && slotsRepeater.count >= displayWsId)
                        ? slotsRepeater.itemAt(displayWsId - 1)
                        : wsCluster
            shown: rootPill.hoveredWsId > 0 && activeWinList.length > 0
            paddingX: 8
            paddingY: 8
            bottomRadius: 10

            onHoveredChanged: {
                if (!hovered && rootPill.hoveredWsId > 0) {
                    wsTooltipCloseTimer.restart()
                }
            }

            RowLayout {
                id: wsHeaderRow
                Layout.fillWidth: true
                spacing: 5
                Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.accent }
                Text {
                    text: "WORKSPACE " + wsTooltip.displayWsId
                    font.family: "Outfit"; font.bold: true; font.pixelSize: 9
                    color: Theme.accent; font.letterSpacing: 0.6
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    implicitWidth: openBadgeTxt.implicitWidth + 10
                    implicitHeight: 14
                    radius: 7
                    color: Theme.alpha(Theme.primary, 0.20)
                    border.width: 0
                    border.color: "transparent"
                    Text {
                        id: openBadgeTxt
                        anchors.centerIn: parent
                        text: wsTooltip.winList.length + " open"
                        font.family: "Outfit"; font.bold: true; font.pixelSize: 8
                        color: Theme.primary
                    }
                }
            }

            Repeater {
                model: wsTooltip.winList
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    height: 22
                    radius: 4
                    color: tipMouse.containsMouse ? Theme.alpha(Theme.accent, 0.20) : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6; anchors.rightMargin: 6
                        spacing: 6

                        Item {
                            Layout.alignment: Qt.AlignVCenter
                            implicitWidth: 16
                            implicitHeight: 16
                            readonly property string tipIcon: rootPill.getAppIconSource(modelData.class, modelData.title)

                            Image {
                                id: tipAppImg
                                anchors.centerIn: parent
                                width: 16
                                height: 16
                                source: parent.tipIcon
                                sourceSize: Qt.size(32, 32)
                                fillMode: Image.PreserveAspectFit
                                visible: parent.tipIcon.length > 0 && status === Image.Ready
                                asynchronous: true
                                smooth: true
                                mipmap: true
                            }

                            SvgIcon {
                                anchors.centerIn: parent
                                name: rootPill.getAppSvgIcon(modelData.class, modelData.title)
                                size: 13
                                color: Theme.accent
                                visible: tipAppImg.status !== Image.Ready
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.title || modelData.class
                            font.family: "Outfit"; font.pixelSize: 10
                            color: Theme.foreground
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: tipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.address) {
                                rootPill.focusWindow(modelData.address)
                            } else {
                                rootPill.switchWorkspace(wsTooltip.displayWsId)
                            }
                        }
                    }
                }
            }
        }
    }

    WheelHandler {
        onWheel: function(e) {
            var cur = rootPill.activeWs
            var nextWs = e.angleDelta.y < 0 ? Math.min(rootPill.maxSlots, cur + 1) : Math.max(1, cur - 1)
            if (nextWs !== cur) {
                rootPill.switchWorkspace(nextWs)
            }
        }
    }
}
