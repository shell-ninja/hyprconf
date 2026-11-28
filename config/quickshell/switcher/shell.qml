//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "."
import "./effects_mod" as Effects

ShellRoot {
    id: root

    readonly property string homeDir: Quickshell.env("HOME") || "/home"
    readonly property string appsCachePath: root.homeDir + "/.hyprconf/hypr/.cache/apps.json"

    property bool shown: (Quickshell.env("QS_SWITCHER_OPEN") || "") === "1"
    property string mode: (Quickshell.env("QS_SWITCHER_MODE") || "") === "overview" ? "overview" : "alttab"
    property string searchQuery: ""
    property int selectedIndex: 0
    property var cachedApps: []
    property var filteredWindows: []

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string searchSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="7"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>')
    readonly property string closeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>')
    readonly property string windowFallbackSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="16" rx="2"/><line x1="3" y1="9" x2="21" y2="9"/><circle cx="6.5" cy="6.5" r="0.8"/><circle cx="9.5" cy="6.5" r="0.8"/></svg>')

    FileView {
        id: appsView
        path: root.appsCachePath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                var parsed = JSON.parse(text())
                if (Array.isArray(parsed)) root.cachedApps = parsed
            } catch (e) {}
        }
    }

    function resolveIcon(cls) {
        if (!cls) return ""
        var low = String(cls).toLowerCase()
        for (var i = 0; i < root.cachedApps.length; i++) {
            var a = root.cachedApps[i]
            var ic = String(a.icon || "").toLowerCase()
            var ex = String(a.exec || "").toLowerCase()
            var nm = String(a.name || "").toLowerCase()
            if (ic === low || nm === low || ex.indexOf(low) !== -1) {
                return a.icon_path || ""
            }
        }
        return ""
    }

    function rebuildList() {
        var vals = (Hyprland.toplevels && Hyprland.toplevels.values) ? Hyprland.toplevels.values : []
        var activeTl = Hyprland.activeToplevel
        var activeAddr = (activeTl && activeTl.address) ? String(activeTl.address).replace(/^0x/, "") : ""
        var q = root.searchQuery.trim().toLowerCase()
        var out = []
        for (var i = 0; i < vals.length; i++) {
            var tl = vals[i]
            if (!tl) continue
            var ipc = tl.lastIpcObject || ({})
            var cls = String(ipc["class"] || ipc.initialClass || "")
            var title = String(tl.title || ipc.title || cls || "Window")
            var addr = String(tl.address || ipc.address || "")
            var normAddr = addr.replace(/^0x/, "")
            var wsId = (tl.workspace && tl.workspace.id !== undefined) ? tl.workspace.id : (ipc.workspace && ipc.workspace.id !== undefined ? ipc.workspace.id : "?")
            var fhid = (ipc.focusHistoryID !== undefined && ipc.focusHistoryID !== null) ? parseInt(ipc.focusHistoryID, 10) : 999
            var focused = Boolean(tl.activated) || fhid === 0 || (activeAddr !== "" && normAddr === activeAddr)
            if (q.length > 0 && title.toLowerCase().indexOf(q) === -1 && cls.toLowerCase().indexOf(q) === -1) {
                continue
            }
            out.push({
                wayland: tl.wayland || null,
                title: title,
                appClass: cls || "Application",
                address: addr,
                workspaceId: wsId,
                focusHistoryID: isNaN(fhid) ? 999 : fhid,
                focused: focused,
                iconPath: root.resolveIcon(cls)
            })
        }
        // Sort focused first, then most recently used (focusHistoryID ascending)
        out.sort(function(a, b) {
            if (a.focused !== b.focused) return a.focused ? -1 : 1
            if (a.focusHistoryID !== b.focusHistoryID) return a.focusHistoryID - b.focusHistoryID
            var wa = parseInt(a.workspaceId, 10)
            var wb = parseInt(b.workspaceId, 10)
            if (!isNaN(wa) && !isNaN(wb) && wa !== wb) return wa - wb
            return a.title.localeCompare(b.title)
        })
        root.filteredWindows = out
        if (root.selectedIndex >= out.length) {
            root.selectedIndex = Math.max(0, out.length - 1)
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (root.shown) rebuildTimer.restart()
        }
    }

    Timer {
        id: rebuildTimer
        interval: 60
        repeat: false
        onTriggered: root.rebuildList()
    }

    function focusWindow(addr) {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.submap(\"reset\")"])
        if (!addr || addr.length === 0) {
            root.close()
            return
        }
        var normAddr = addr.indexOf("0x") === 0 ? addr : ("0x" + addr)
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"address:" + normAddr + "\" })"])
        root.close()
    }

    function closeTargetWindow(addr) {
        if (!addr || addr.length === 0) return
        var normAddr = addr.indexOf("0x") === 0 ? addr : ("0x" + addr)
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.close({ window = \"address:" + normAddr + "\" })"])
        rebuildTimer.restart()
    }

    function openMode(targetMode, advanceOne) {
        root.mode = targetMode
        root.searchQuery = ""
        root.rebuildList()
        if (root.filteredWindows.length > 1 && advanceOne) {
            root.selectedIndex = 1
        } else {
            root.selectedIndex = 0
        }
        if (targetMode === "alttab") {
            Quickshell.execDetached(["sh", "-c", "printf 1 > /tmp/hyprconf_switcher_alttab"])
        }
        root.shown = true
        focusTimer.restart()
    }

    function commitSelection() {
        if (!root.shown) return
        if (root.filteredWindows && root.filteredWindows[root.selectedIndex]) {
            root.focusWindow(root.filteredWindows[root.selectedIndex].address)
        } else {
            root.close()
        }
    }

    function stepNext() {
        if (!root.shown) {
            openMode("alttab", true)
            return
        }
        if (root.filteredWindows.length > 0) {
            root.selectedIndex = (root.selectedIndex + 1) % root.filteredWindows.length
        }
    }

    function stepPrev() {
        if (!root.shown) {
            openMode("alttab", false)
            return
        }
        if (root.filteredWindows.length > 0) {
            root.selectedIndex = (root.selectedIndex - 1 + root.filteredWindows.length) % root.filteredWindows.length
        }
    }

    function close() {
        root.shown = false
        root.searchQuery = ""
        root.filteredWindows = []
        Quickshell.execDetached(["sh", "-c", "rm -f /tmp/hyprconf_switcher_alttab; hyprctl dispatch 'hl.dsp.submap(\"reset\")' >/dev/null 2>&1 || true"])
    }

    Timer {
        id: focusTimer
        interval: 25
        repeat: false
        onTriggered: {
            if (!root.shown) return
            if (root.mode === "overview") searchInput.forceActiveFocus()
            else keyScope.forceActiveFocus()
        }
    }

    IpcHandler {
        target: "switcher"
        function openAltTab() { root.openMode("alttab", true) }
        function openOverview() { root.openMode("overview", false) }
        function next() { root.stepNext() }
        function prev() { root.stepPrev() }
        function commit() { root.commitSelection() }
        function commitIfAltTab() {
            if (root.shown && root.mode === "alttab") root.commitSelection()
        }
        function close() { root.close() }
        function toggleOverview() {
            if (root.shown && root.mode === "overview") root.close()
            else root.openMode("overview", false)
        }
    }

    Component.onCompleted: {
        if (root.shown) root.rebuildList()
    }

    PanelWindow {
        id: switcherWin
        visible: root.shown
        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "hyprconf-switcher"
        WlrLayershell.keyboardFocus: (root.shown && root.mode === "overview") ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        onVisibleChanged: {
            if (visible && root.mode === "overview") {
                searchInput.forceActiveFocus()
            }
        }

        // Scrim Backdrop
        Rectangle {
            anchors.fill: parent
            color: Theme.alpha("#050508", 0.56)

            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }
        }

        FocusScope {
            id: keyScope
            anchors.fill: parent
            focus: root.shown

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    event.accepted = true
                    root.close()
                } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right) {
                    event.accepted = true
                    root.stepNext()
                } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Left) {
                    event.accepted = true
                    root.stepPrev()
                } else if (event.key === Qt.Key_Down && root.filteredWindows.length > 0) {
                    event.accepted = true
                    var cols = Math.min(4, Math.max(1, root.filteredWindows.length))
                    root.selectedIndex = Math.min(root.filteredWindows.length - 1, root.selectedIndex + cols)
                } else if (event.key === Qt.Key_Up && root.filteredWindows.length > 0) {
                    event.accepted = true
                    var colsUp = Math.min(4, Math.max(1, root.filteredWindows.length))
                    root.selectedIndex = Math.max(0, root.selectedIndex - colsUp)
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    event.accepted = true
                    if (root.filteredWindows[root.selectedIndex]) {
                        root.focusWindow(root.filteredWindows[root.selectedIndex].address)
                    } else {
                        root.close()
                    }
                } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9 && root.mode === "alttab") {
                    var idx = event.key - Qt.Key_1
                    if (idx < root.filteredWindows.length) {
                        event.accepted = true
                        root.focusWindow(root.filteredWindows[idx].address)
                    }
                }
            }

            Keys.onReleased: function(event) {
                if (root.shown && root.mode === "alttab") {
                    if (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr || !(event.modifiers & Qt.AltModifier)) {
                        event.accepted = true
                        root.commitSelection()
                    }
                }
            }

            readonly property int colCount: Math.min(4, Math.max(1, root.filteredWindows.length))
            readonly property int cardW: root.mode === "overview" ? 270 : 252
            readonly property int cardH: root.mode === "overview" ? 196 : 182
            readonly property int cellW: cardW + 14
            readonly property int cellH: cardH + 14
            readonly property int panelW: Math.min(parent.width - 80, Math.max(460, colCount * cellW + 42))
            readonly property int rowCount: Math.max(1, Math.ceil(root.filteredWindows.length / Math.max(1, colCount)))
            readonly property int panelH: Math.min(parent.height - 96, (root.mode === "overview" ? 124 : 80) + Math.min(3, rowCount) * cellH + 42)

            Rectangle {
                id: cardFrame
                anchors.centerIn: parent
                width: keyScope.panelW
                height: keyScope.panelH
                radius: 22
                color: Theme.alpha(Theme.background, 0.90)
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.28)
                clip: true

                Effects.SpotlightBorder {
                    cornerRadius: 22
                    borderWidth: 1.6
                    spotRadius: 210
                    proximityMargin: 16
                    glowColor: Theme.foreground
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: function(mouse) { mouse.accepted = true }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 14

                    // Header Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: root.mode === "overview" ? "WORKSPACE OVERVIEW" : "WINDOW SWITCHER"
                            font.family: "Outfit"
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            font.letterSpacing: 1.0
                            color: Theme.foreground
                        }

                        Rectangle {
                            height: 22
                            implicitWidth: countLbl.implicitWidth + 14
                            radius: 7
                            color: Theme.alpha(Theme.accent, 0.14)
                            border.width: 1
                            border.color: Theme.alpha(Theme.accent, 0.30)
                            Text {
                                id: countLbl
                                anchors.centerIn: parent
                                text: root.filteredWindows.length + " WINDOWS"
                                font.family: "JetBrainsMono Nerd Font, monospace"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: Theme.accent
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.mode === "alttab"
                                ? "Release Alt to Switch  •  Tab Cycle  •  Esc Cancel"
                                : "Type to Filter  •  Enter Focus  •  Esc Close"
                            font.family: "Outfit"
                            font.pixelSize: 11
                            color: Theme.muted
                        }
                    }

                    // Overview Filter Bar
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 38
                        visible: root.mode === "overview"
                        radius: 11
                        color: Theme.alpha(Theme.surface, 0.72)
                        border.width: 1
                        border.color: searchInput.activeFocus ? Theme.alpha(Theme.accent, 0.55) : Theme.alpha(Theme.foreground, 0.10)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8

                            Image {
                                Layout.preferredWidth: 15
                                Layout.preferredHeight: 15
                                source: root.searchSvg
                            }

                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 13
                                clip: true
                                text: root.searchQuery
                                onTextChanged: {
                                    root.searchQuery = text
                                    root.rebuildList()
                                    root.selectedIndex = 0
                                }

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    text: "Filter open windows by title or application..."
                                    color: Theme.muted
                                    font.family: "Outfit"
                                    font.pixelSize: 13
                                    visible: searchInput.text.length === 0
                                }
                            }
                        }
                    }

                    // Empty State
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: root.filteredWindows.length === 0

                        Text {
                            anchors.centerIn: parent
                            text: root.searchQuery.length > 0 ? "No matching windows found" : "No open windows across workspaces"
                            font.family: "Outfit"
                            font.pixelSize: 14
                            color: Theme.muted
                        }
                    }

                    // Window Preview Grid
                    GridView {
                        id: winGrid
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        visible: root.filteredWindows.length > 0
                        clip: true
                        cellWidth: keyScope.cardW + 14
                        cellHeight: keyScope.cardH + 14
                        currentIndex: root.selectedIndex
                        model: root.filteredWindows

                        delegate: Item {
                            id: cardSlot
                            required property var modelData
                            required property int index
                            width: keyScope.cardW
                            height: keyScope.cardH

                            readonly property bool isSelected: index === root.selectedIndex

                            Rectangle {
                                id: winCard
                                anchors.fill: parent
                                radius: 14
                                color: isSelected ? Theme.alpha(Theme.accent, 0.16) : (cardMouse.containsMouse ? Theme.alpha(Theme.surface, 0.90) : Theme.alpha(Theme.surface, 0.65))
                                border.width: isSelected ? 1.8 : 1
                                border.color: isSelected ? Theme.accent : (cardMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.22) : Theme.alpha(Theme.foreground, 0.10))
                                scale: isSelected ? 1.015 : 1.0
                                Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

                                Effects.SpotlightBorder {
                                    cornerRadius: 14
                                    borderWidth: 1.5
                                    spotRadius: 145
                                    proximityMargin: 16
                                    glowColor: Theme.foreground
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 8

                                    // Live Preview Area
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: 10
                                        color: Theme.alpha("#090a0e", 0.88)
                                        clip: true

                                        // Fallback icon centered
                                        Image {
                                            anchors.centerIn: parent
                                            width: 40
                                            height: 40
                                            source: (cardSlot.modelData.iconPath && cardSlot.modelData.iconPath.length > 0)
                                                ? cardSlot.modelData.iconPath
                                                : root.windowFallbackSvg
                                            fillMode: Image.PreserveAspectFit
                                            opacity: 0.72
                                        }

                                        ScreencopyView {
                                            id: previewShot
                                            anchors.fill: parent
                                            captureSource: root.shown ? cardSlot.modelData.wayland : null
                                            live: false
                                            paintCursor: false
                                            Component.onCompleted: {
                                                if (root.shown && captureSource) captureFrame()
                                            }
                                            onCaptureSourceChanged: {
                                                if (root.shown && captureSource) captureFrame()
                                            }
                                            Connections {
                                                target: root
                                                function onShownChanged() {
                                                    if (root.shown && previewShot.captureSource) {
                                                        previewShot.captureFrame()
                                                    }
                                                }
                                            }
                                        }

                                        // Workspace badge top-left
                                        Rectangle {
                                            anchors.top: parent.top
                                            anchors.left: parent.left
                                            anchors.margins: 7
                                            height: 20
                                            implicitWidth: wsLbl.implicitWidth + 12
                                            radius: 6
                                            color: Theme.alpha("#090a0e", 0.80)
                                            border.width: 1
                                            border.color: cardSlot.modelData.focused ? Theme.alpha(Theme.accent, 0.55) : Theme.alpha(Theme.foreground, 0.16)
                                            Text {
                                                id: wsLbl
                                                anchors.centerIn: parent
                                                text: "WS " + cardSlot.modelData.workspaceId
                                                font.family: "JetBrainsMono Nerd Font, monospace"
                                                font.pixelSize: 9
                                                font.weight: Font.Bold
                                                color: cardSlot.modelData.focused ? Theme.accent : Theme.foreground
                                            }
                                        }

                                        // Close button top-right
                                        Rectangle {
                                            visible: root.mode === "overview" || cardMouse.containsMouse || cardCloseMouse.containsMouse
                                            anchors.top: parent.top
                                            anchors.right: parent.right
                                            anchors.margins: 7
                                            width: 22
                                            height: 22
                                            radius: 11
                                            color: cardCloseMouse.containsMouse ? Theme.error : Theme.alpha("#090a0e", 0.78)
                                            Image {
                                                anchors.centerIn: parent
                                                width: 11
                                                height: 11
                                                source: root.closeSvg
                                            }
                                            MouseArea {
                                                id: cardCloseMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: function(m) {
                                                    m.accepted = true
                                                    root.closeTargetWindow(cardSlot.modelData.address)
                                                }
                                            }
                                        }
                                    }

                                    // Title & App Footer
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Image {
                                            Layout.preferredWidth: 18
                                            Layout.preferredHeight: 18
                                            source: (cardSlot.modelData.iconPath && cardSlot.modelData.iconPath.length > 0)
                                                ? cardSlot.modelData.iconPath
                                                : root.windowFallbackSvg
                                            fillMode: Image.PreserveAspectFit
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text {
                                                Layout.fillWidth: true
                                                text: cardSlot.modelData.title
                                                font.family: "Outfit"
                                                font.pixelSize: 12
                                                font.weight: cardSlot.isSelected ? Font.Bold : Font.Medium
                                                color: cardSlot.isSelected ? Theme.accent : Theme.foreground
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: cardSlot.modelData.appClass
                                                font.family: "Outfit"
                                                font.pixelSize: 10
                                                color: Theme.muted
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: cardMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    z: -1
                                    onEntered: root.selectedIndex = cardSlot.index
                                    onClicked: root.focusWindow(cardSlot.modelData.address)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
