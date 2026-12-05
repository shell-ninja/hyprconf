//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "."

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    onClosed: Qt.quit()

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "quickshell-ide"

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }
    readonly property string scanPyPath: homeDir + "/.hyprconf/hypr/scripts/py/ide-scan.py"
    readonly property string ideShPath: homeDir + "/.hyprconf/hypr/scripts/sh/ide.sh"

    property var allIdes: []
    property var filteredIdes: []
    property var summary: ({ installed: 0, running_ides: 0, running_windows: 0, keybind: "Super + C" })
    property string searchQuery: ""
    property int selectedIndex: 0
    property bool loadedOnce: false

    readonly property var currentIde: (filteredIdes && selectedIndex >= 0 && selectedIndex < filteredIdes.length)
                                      ? filteredIdes[selectedIndex]
                                      : null

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string codeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/></svg>')
    readonly property string searchSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="7"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>')
    readonly property string closeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>')
    readonly property string launchSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.on_primary + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/><polyline points="15 3 21 3 21 9"/><line x1="10" y1="14" x2="21" y2="3"/></svg>')
    readonly property string focusSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="16" rx="2"/><polyline points="9 12 12 15 16 10"/></svg>')
    readonly property string folderSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.secondary + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"/></svg>')

    function applyFilter() {
        var q = searchQuery.trim().toLowerCase()
        var res = []
        for (var i = 0; i < allIdes.length; i++) {
            var item = allIdes[i]
            if (q.length === 0) {
                res.push(item)
                continue
            }
            var blob = ((item.name || "") + " " + (item.tagline || "") + " " + (item.cmd || "") + " " + (item.version || "")).toLowerCase()
            var matchProj = false
            var wins = item.running_windows || []
            for (var w = 0; w < wins.length; w++) {
                if ((wins[w].title || "").toLowerCase().indexOf(q) !== -1) {
                    matchProj = true
                    break
                }
            }
            var recs = item.recent_projects || []
            for (var r = 0; r < recs.length && !matchProj; r++) {
                if (((recs[r].name || "") + " " + (recs[r].path || "")).toLowerCase().indexOf(q) !== -1) {
                    matchProj = true
                }
            }
            if (blob.indexOf(q) !== -1 || matchProj) {
                res.push(item)
            }
        }
        filteredIdes = res
        if (selectedIndex >= res.length) {
            selectedIndex = Math.max(0, res.length - 1)
        }
    }

    Process {
        id: scanProc
        command: ["python3", root.scanPyPath]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                root.loadedOnce = true
                if (!text || text.trim().length === 0) return
                try {
                    var data = JSON.parse(text.trim())
                    if (data && Array.isArray(data.ides)) {
                        root.allIdes = data.ides
                    }
                    if (data && data.summary) {
                        root.summary = data.summary
                    }
                    root.applyFilter()
                } catch(e) {}
            }
        }
    }

    function launchIde(ideObj, targetPath) {
        if (!ideObj || root.isExiting) return
        var args = [root.ideShPath, "--launch", ideObj.id || "", ideObj.name || "", ideObj.exec_cmd || ideObj.cmd || ""]
        if (targetPath && targetPath.length > 0) {
            args.push(targetPath)
        }
        Quickshell.execDetached(args)
        root.requestClose()
    }

    function focusWindow(address) {
        if (!address || root.isExiting) return
        Quickshell.execDetached(["python3", root.scanPyPath, "--focus", address])
        root.requestClose()
    }

    // ── SPRING OPEN / CLOSE ANIMATION (Caelestia Damped Spring) ───────────
    property real animScale: 0.88
    property real animOpacity: 0.0
    property bool isOpen: false
    property bool isExiting: false

    Timer {
        id: startOpenTimer
        interval: 25
        running: true
        repeat: false
        onTriggered: {
            if (!root.isExiting) root.isOpen = true
        }
    }

    Timer {
        id: closeSafetyTimer
        interval: 220
        repeat: false
        onTriggered: {
            if (root.isExiting) Qt.quit()
        }
    }

    // PanelWindow does not inherit Item; host states/transitions on non-visual Item.
    Item {
        id: animDriver
        visible: false
        width: 0
        height: 0

        states: [
            State {
                name: "open"
                when: root.isOpen && !root.isExiting
                PropertyChanges {
                    target: root
                    animScale: 1.0
                    animOpacity: 1.0
                }
            }
        ]

        transitions: [
            Transition {
                to: "open"
                ParallelAnimation {
                    SpringAnimation {
                        target: root
                        property: "animScale"
                        spring: 5.5
                        damping: 0.27
                        epsilon: 0.003
                    }
                    NumberAnimation {
                        target: root
                        property: "animOpacity"
                        duration: 160
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
            },
            Transition {
                from: "open"
                to: ""
                SequentialAnimation {
                    ParallelAnimation {
                        NumberAnimation {
                            target: root
                            property: "animScale"
                            duration: 150
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                        }
                        NumberAnimation {
                            target: root
                            property: "animOpacity"
                            duration: 135
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                        }
                    }
                    ScriptAction {
                        script: {
                            if (root.isExiting) Qt.quit()
                        }
                    }
                }
            }
        ]
    }

    function requestClose() {
        if (root.isExiting) return
        startOpenTimer.stop()
        if (!root.isOpen) {
            root.isExiting = true
            Qt.quit()
            return
        }
        root.isExiting = true
        root.isOpen = false
        closeSafetyTimer.restart()
    }

    IpcHandler {
        target: "ide"
        function close() {
            root.requestClose()
        }
        function toggle() {
            root.requestClose()
        }
    }

    Timer {
        id: focusTimer
        interval: 60
        running: true
        repeat: false
        onTriggered: searchInput.forceActiveFocus()
    }

    Shortcut {
        sequence: "Escape"
        enabled: !searchInput.activeFocus
        onActivated: root.requestClose()
    }

    MouseArea {
        anchors.fill: parent
        onPressed: root.requestClose()
    }

    // ── CENTERED OBSIDIAN GLASS CARD ──────────────────────────────────────
    Rectangle {
        id: card
        width: 732
        height: 418
        anchors.centerIn: parent
        radius: 20
        color: Theme.glassBase
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.28)
        scale: root.animScale
        opacity: root.animOpacity
        transformOrigin: Item.Center

        // Top subtle specular rim
        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.72
            height: 1
            color: Theme.glassRimTop
        }

        // Absorb inner clicks without losing keyboard navigation focus
        MouseArea {
            anchors.fill: parent
            onClicked: searchInput.forceActiveFocus()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // ── HEADER BAR ────────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    radius: 10
                    color: Theme.alpha(Theme.accent, 0.15)
                    border.width: 1
                    border.color: Theme.alpha(Theme.accent, 0.30)

                    Image {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        source: root.codeSvg
                        sourceSize: Qt.size(32, 32)
                    }
                }

                ColumnLayout {
                    spacing: 1

                    Text {
                        text: "IDE Launcher"
                        font.family: "Outfit"
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }

                    Text {
                        text: {
                            var inst = root.summary.installed || root.allIdes.length
                            var runW = root.summary.running_windows || 0
                            var base = inst + " installed"
                            return runW > 0 ? (base + "  •  " + runW + (runW === 1 ? " window active" : " windows active")) : base
                        }
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: Theme.muted
                    }
                }

                Item { Layout.fillWidth: true }

                // Compact Search Input
                Rectangle {
                    Layout.preferredWidth: 200
                    Layout.preferredHeight: 32
                    radius: 9
                    color: Theme.glassWell
                    border.width: 1
                    border.color: searchInput.activeFocus ? Theme.alpha(Theme.accent, 0.55) : Theme.alpha(Theme.foreground, 0.10)
                    Behavior on border.color { ColorAnimation { duration: 140 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 8
                        spacing: 6

                        Image {
                            width: 13
                            height: 13
                            source: root.searchSvg
                            sourceSize: Qt.size(26, 26)
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: "Outfit"
                            font.pixelSize: 12
                            color: Theme.foreground
                            selectByMouse: true
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.on_primary

                            onTextChanged: {
                                root.searchQuery = text
                                root.applyFilter()
                            }

                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Up) {
                                    if (root.filteredIdes.length > 0) {
                                        root.selectedIndex = (root.selectedIndex - 1 + root.filteredIdes.length) % root.filteredIdes.length
                                        ideList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                                    }
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Down) {
                                    if (root.filteredIdes.length > 0) {
                                        root.selectedIndex = (root.selectedIndex + 1) % root.filteredIdes.length
                                        ideList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                                    }
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    if (root.currentIde) {
                                        if ((event.modifiers & Qt.ShiftModifier) && root.currentIde.running_windows && root.currentIde.running_windows.length > 0) {
                                            root.focusWindow(root.currentIde.running_windows[0].address)
                                        } else {
                                            root.launchIde(root.currentIde, "")
                                        }
                                    }
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Escape) {
                                    if (searchInput.text.length > 0) {
                                        searchInput.text = ""
                                    } else {
                                        root.requestClose()
                                    }
                                    event.accepted = true
                                } else if (searchInput.text.length === 0 && event.key >= Qt.Key_1 && event.key <= Qt.Key_9 && event.modifiers === Qt.NoModifier) {
                                    var idx = event.key - Qt.Key_1
                                    if (idx >= 0 && idx < root.filteredIdes.length) {
                                        root.launchIde(root.filteredIdes[idx], "")
                                    }
                                    event.accepted = true
                                }
                            }

                            Text {
                                anchors.fill: parent
                                verticalAlignment: Text.AlignVCenter
                                visible: !searchInput.text
                                text: "Filter IDEs..."
                                font.family: "Outfit"
                                font.pixelSize: 12
                                color: Theme.alpha(Theme.foreground, 0.35)
                            }
                        }

                        MouseArea {
                            Layout.preferredWidth: 16
                            Layout.preferredHeight: 16
                            visible: searchInput.text.length > 0
                            cursorShape: Qt.PointingHandCursor
                            onClicked: searchInput.text = ""

                            Image {
                                anchors.centerIn: parent
                                width: 11
                                height: 11
                                opacity: 0.7
                                source: root.closeSvg
                                sourceSize: Qt.size(22, 22)
                            }
                        }
                    }
                }

                // Bound Keybind Pill
                Rectangle {
                    Layout.preferredHeight: 26
                    Layout.preferredWidth: bindText.implicitWidth + 16
                    radius: 7
                    color: Theme.alpha(Theme.surface, 0.65)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.10)

                    Text {
                        id: bindText
                        anchors.centerIn: parent
                        text: root.summary.keybind || "Super + C"
                        font.family: "JetBrainsMono Nerd Font, monospace"
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        color: Theme.muted
                    }
                }

                // Close Button
                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 14
                    color: closeBtnHover.hovered ? Theme.alpha(Theme.error, 0.22) : Theme.alpha(Theme.surface, 0.55)
                    border.width: 1
                    border.color: closeBtnHover.hovered ? Theme.alpha(Theme.error, 0.45) : Theme.alpha(Theme.foreground, 0.10)

                    HoverHandler { id: closeBtnHover }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.requestClose()
                    }

                    Image {
                        anchors.centerIn: parent
                        width: 12
                        height: 12
                        source: root.closeSvg
                        sourceSize: Qt.size(24, 24)
                    }
                }
            }

            // Divider
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.alpha(Theme.foreground, 0.08)
            }

            // ── MAIN SPLIT BODY: IDE LIST + ADDITIONAL INFO INSPECTOR ────────
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                // LEFT: INSTALLED IDES LIST
                ListView {
                    id: ideList
                    Layout.preferredWidth: 316
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: root.filteredIdes
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        id: ideRow
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: index === root.selectedIndex
                        readonly property bool isRunning: (modelData.running_count || 0) > 0

                        width: ideList.width
                        height: 60
                        radius: 12
                        color: isSelected
                               ? Theme.alpha(Theme.accent, 0.16)
                               : (rowHover.hovered ? Theme.alpha(Theme.surface, 0.65) : Theme.alpha(Theme.surface, 0.35))
                        border.width: 1
                        border.color: isSelected
                                      ? Theme.alpha(Theme.accent, 0.50)
                                      : Theme.alpha(Theme.foreground, 0.07)

                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on border.color { ColorAnimation { duration: 120 } }

                        HoverHandler {
                            id: rowHover
                            onHoveredChanged: {
                                if (hovered) root.selectedIndex = ideRow.index
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.launchIde(ideRow.modelData, "")
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 10

                            // Numeric hotkey badge
                            Rectangle {
                                visible: ideRow.index < 9
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                radius: 6
                                color: ideRow.isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.08)

                                Text {
                                    anchors.centerIn: parent
                                    text: (ideRow.index + 1).toString()
                                    font.family: "JetBrainsMono Nerd Font, monospace"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: ideRow.isSelected ? Theme.on_primary : Theme.muted
                                }
                            }

                            // IDE App Icon
                            Rectangle {
                                Layout.preferredWidth: 34
                                Layout.preferredHeight: 34
                                radius: 9
                                color: Theme.alpha(Theme.background, 0.55)
                                border.width: 1
                                border.color: Theme.alpha(Theme.foreground, 0.08)

                                Image {
                                    id: ideIconImg
                                    anchors.centerIn: parent
                                    width: 24
                                    height: 24
                                    source: ideRow.modelData.icon_path || ""
                                    sourceSize: Qt.size(48, 48)
                                    smooth: true
                                    visible: status === Image.Ready
                                }

                                Image {
                                    anchors.centerIn: parent
                                    width: 18
                                    height: 18
                                    source: root.codeSvg
                                    sourceSize: Qt.size(36, 36)
                                    visible: ideIconImg.status !== Image.Ready
                                }
                            }

                            // Title + Tagline
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        text: ideRow.modelData.name || ""
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: Theme.foreground
                                        elide: Text.ElideRight
                                        Layout.maximumWidth: 140
                                    }

                                    Rectangle {
                                        visible: Boolean(ideRow.modelData.version)
                                        Layout.preferredHeight: 16
                                        Layout.preferredWidth: Math.min(68, verRowText.implicitWidth + 8)
                                        radius: 4
                                        color: Theme.alpha(Theme.foreground, 0.08)

                                        Text {
                                            id: verRowText
                                            anchors.centerIn: parent
                                            width: parent.width - 6
                                            horizontalAlignment: Text.AlignHCenter
                                            text: ideRow.modelData.version || ""
                                            font.family: "JetBrainsMono Nerd Font, monospace"
                                            font.pixelSize: 9
                                            color: Theme.muted
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: ideRow.modelData.tagline || ideRow.modelData.cmd || ""
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    color: Theme.muted
                                    elide: Text.ElideRight
                                }
                            }

                            // Running / Last Used Badge
                            Rectangle {
                                visible: ideRow.isRunning || (ideRow.modelData.launch_count || 0) > 0
                                Layout.preferredHeight: 20
                                Layout.preferredWidth: statusRow.implicitWidth + 10
                                radius: 10
                                color: ideRow.isRunning ? Theme.alpha(Theme.accent, 0.20) : Theme.alpha(Theme.foreground, 0.07)
                                border.width: ideRow.isRunning ? 1 : 0
                                border.color: Theme.alpha(Theme.accent, 0.40)

                                RowLayout {
                                    id: statusRow
                                    anchors.centerIn: parent
                                    spacing: 4

                                    Rectangle {
                                        visible: ideRow.isRunning
                                        width: 6
                                        height: 6
                                        radius: 3
                                        color: Theme.accent
                                    }

                                    Text {
                                        text: {
                                            if (ideRow.isRunning) {
                                                var ws = ideRow.modelData.running_windows[0].workspace_id
                                                return (ideRow.modelData.running_count > 1)
                                                       ? (ideRow.modelData.running_count + " open")
                                                       : ("WS " + ws)
                                            }
                                            return ideRow.modelData.last_used_label || ""
                                        }
                                        font.family: "Outfit"
                                        font.pixelSize: 10
                                        font.weight: Font.Medium
                                        color: ideRow.isRunning ? Theme.accent : Theme.muted
                                    }
                                }
                            }
                        }
                    }

                    // Empty filtered state
                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: root.loadedOnce && root.filteredIdes.length === 0
                        spacing: 6

                        Image {
                            Layout.alignment: Qt.AlignHCenter
                            width: 24
                            height: 24
                            opacity: 0.55
                            source: root.codeSvg
                            sourceSize: Qt.size(48, 48)
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.allIdes.length === 0 ? "No supported IDEs installed" : "No matching IDE"
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.muted
                        }
                    }
                }

                // RIGHT: ADDITIONAL INFORMATION INSPECTOR
                Rectangle {
                    id: inspectorPane
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 14
                    color: Theme.alpha(Theme.surface, 0.48)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10
                        visible: root.currentIde !== null

                        // Hero Summary Row
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 42
                                Layout.preferredHeight: 42
                                radius: 11
                                color: Theme.alpha(Theme.background, 0.65)
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.25)

                                Image {
                                    id: heroIconImg
                                    anchors.centerIn: parent
                                    width: 28
                                    height: 28
                                    source: root.currentIde ? (root.currentIde.icon_path || "") : ""
                                    sourceSize: Qt.size(56, 56)
                                    smooth: true
                                    visible: status === Image.Ready
                                }

                                Image {
                                    anchors.centerIn: parent
                                    width: 20
                                    height: 20
                                    source: root.codeSvg
                                    sourceSize: Qt.size(40, 40)
                                    visible: heroIconImg.status !== Image.Ready
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        text: root.currentIde ? root.currentIde.name : ""
                                        font.family: "Outfit"
                                        font.pixelSize: 15
                                        font.weight: Font.Bold
                                        color: Theme.foreground
                                        elide: Text.ElideRight
                                    }

                                    Rectangle {
                                        visible: Boolean(root.currentIde && root.currentIde.version)
                                        Layout.preferredHeight: 18
                                        Layout.preferredWidth: Math.min(92, heroVerTxt.implicitWidth + 10)
                                        radius: 5
                                        color: Theme.alpha(Theme.accent, 0.16)
                                        border.width: 1
                                        border.color: Theme.alpha(Theme.accent, 0.30)

                                        Text {
                                            id: heroVerTxt
                                            anchors.centerIn: parent
                                            width: parent.width - 8
                                            horizontalAlignment: Text.AlignHCenter
                                            text: (root.currentIde && root.currentIde.version) ? ("v" + root.currentIde.version) : ""
                                            font.family: "JetBrainsMono Nerd Font, monospace"
                                            font.pixelSize: 9
                                            font.weight: Font.DemiBold
                                            color: Theme.accent
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: root.currentIde ? (root.currentIde.tagline || "") : ""
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    color: Theme.muted
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        // Metadata Grid
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: metaGrid.implicitHeight + 14
                            radius: 10
                            color: Theme.alpha(Theme.background, 0.45)
                            border.width: 1
                            border.color: Theme.alpha(Theme.foreground, 0.06)

                            GridLayout {
                                id: metaGrid
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.margins: 10
                                columns: 2
                                rowSpacing: 5
                                columnSpacing: 10

                                Text { text: "Binary"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.muted }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.currentIde ? (root.currentIde.bin_path || root.currentIde.cmd || "") : ""
                                    font.family: "JetBrainsMono Nerd Font, monospace"
                                    font.pixelSize: 10
                                    color: Theme.foreground
                                    elide: Text.ElideMiddle
                                    horizontalAlignment: Text.AlignRight
                                }

                                Text { text: "Config"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.muted }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.currentIde ? (root.currentIde.config_dir || "") : ""
                                    font.family: "JetBrainsMono Nerd Font, monospace"
                                    font.pixelSize: 10
                                    color: Theme.foreground
                                    elide: Text.ElideMiddle
                                    horizontalAlignment: Text.AlignRight
                                }

                                Text { text: "Window Rule"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.muted }
                                Text {
                                    Layout.fillWidth: true
                                    text: root.currentIde ? (root.currentIde.workspace_rule || "Active Workspace") : ""
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                    color: (root.currentIde && root.currentIde.workspace_rule !== "Active Workspace") ? Theme.accent : Theme.foreground
                                    horizontalAlignment: Text.AlignRight
                                }

                                Text { text: "Usage"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.muted }
                                Text {
                                    Layout.fillWidth: true
                                    text: {
                                        if (!root.currentIde) return ""
                                        var c = root.currentIde.launch_count || 0
                                        var lbl = root.currentIde.last_used_label || "Not yet tracked"
                                        return c > 0 ? (lbl + "  •  " + c + "×") : lbl
                                    }
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    color: Theme.foreground
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }

                        // Running Hyprland Windows (if any open)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            visible: Boolean(root.currentIde && root.currentIde.running_windows && root.currentIde.running_windows.length > 0)

                            Text {
                                text: "ACTIVE WINDOWS (CLICK TO FOCUS)"
                                font.family: "Outfit"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                font.letterSpacing: 0.6
                                color: Theme.accent
                            }

                            Repeater {
                                model: (root.currentIde && root.currentIde.running_windows)
                                       ? root.currentIde.running_windows.slice(0, 3)
                                       : []

                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 26
                                    radius: 7
                                    color: winHover.hovered ? Theme.alpha(Theme.accent, 0.20) : Theme.alpha(Theme.background, 0.50)
                                    border.width: 1
                                    border.color: winHover.hovered ? Theme.alpha(Theme.accent, 0.45) : Theme.alpha(Theme.foreground, 0.08)

                                    HoverHandler { id: winHover }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.focusWindow(modelData.address)
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 6

                                        Rectangle {
                                            Layout.preferredHeight: 16
                                            Layout.preferredWidth: wsTag.implicitWidth + 8
                                            radius: 4
                                            color: Theme.alpha(Theme.accent, 0.18)

                                            Text {
                                                id: wsTag
                                                anchors.centerIn: parent
                                                text: "WS " + modelData.workspace_id
                                                font.family: "JetBrainsMono Nerd Font, monospace"
                                                font.pixelSize: 9
                                                font.weight: Font.Bold
                                                color: Theme.accent
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.title || ""
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            color: Theme.foreground
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            text: winHover.hovered ? "Focus" : (modelData.focused ? "Focused" : "")
                                            font.family: "Outfit"
                                            font.pixelSize: 9
                                            font.weight: Font.DemiBold
                                            color: Theme.accent
                                        }
                                    }
                                }
                            }
                        }

                        // Recent Projects (if discovered from IDE storage)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            visible: Boolean(root.currentIde && root.currentIde.recent_projects && root.currentIde.recent_projects.length > 0 && (!root.currentIde.running_windows || root.currentIde.running_windows.length === 0))

                            Text {
                                text: "RECENT PROJECTS"
                                font.family: "Outfit"
                                font.pixelSize: 9
                                font.weight: Font.Bold
                                font.letterSpacing: 0.6
                                color: Theme.secondary
                            }

                            Repeater {
                                model: (root.currentIde && root.currentIde.recent_projects)
                                       ? root.currentIde.recent_projects.slice(0, 3)
                                       : []

                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 28
                                    radius: 7
                                    color: projHover.hovered ? Theme.alpha(Theme.secondary, 0.18) : Theme.alpha(Theme.background, 0.45)
                                    border.width: 1
                                    border.color: projHover.hovered ? Theme.alpha(Theme.secondary, 0.45) : Theme.alpha(Theme.foreground, 0.08)

                                    HoverHandler { id: projHover }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.launchIde(root.currentIde, modelData.path)
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 6

                                        Image {
                                            width: 13
                                            height: 13
                                            source: root.folderSvg
                                            sourceSize: Qt.size(26, 26)
                                        }

                                        Text {
                                            text: modelData.name || ""
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: Theme.foreground
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.short_path || ""
                                            font.family: "JetBrainsMono Nerd Font, monospace"
                                            font.pixelSize: 9
                                            color: Theme.muted
                                            elide: Text.ElideMiddle
                                            horizontalAlignment: Text.AlignRight
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // Action Buttons Row
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            // Focus active window button when running
                            Rectangle {
                                visible: Boolean(root.currentIde && root.currentIde.running_windows && root.currentIde.running_windows.length > 0)
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                radius: 10
                                color: focusBtnHover.hovered ? Theme.alpha(Theme.accent, 0.24) : Theme.alpha(Theme.accent, 0.14)
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.42)

                                HoverHandler { id: focusBtnHover }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.currentIde && root.currentIde.running_windows && root.currentIde.running_windows.length > 0) {
                                            root.focusWindow(root.currentIde.running_windows[0].address)
                                        }
                                    }
                                }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Image {
                                        width: 14
                                        height: 14
                                        source: root.focusSvg
                                        sourceSize: Qt.size(28, 28)
                                    }

                                    Text {
                                        text: "Focus Active"
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        color: Theme.accent
                                    }
                                }
                            }

                            // Primary Launch Button
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 34
                                radius: 10
                                color: launchBtnHover.hovered ? Qt.lighter(Theme.accent, 1.08) : Theme.accent

                                HoverHandler { id: launchBtnHover }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.launchIde(root.currentIde, "")
                                }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Image {
                                        width: 13
                                        height: 13
                                        source: root.launchSvg
                                        sourceSize: Qt.size(26, 26)
                                    }

                                    Text {
                                        text: (root.currentIde && root.currentIde.running_count > 0)
                                              ? "New Instance"
                                              : ("Launch " + (root.currentIde ? root.currentIde.name : "IDE"))
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                        color: Theme.on_primary
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── FOOTER KEYBIND HINTS ──────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: "1–9 Quick launch   •   ↑↓ Select   •   Enter Open   •   Shift+Enter Focus active   •   Esc Close"
                    font.family: "Outfit"
                    font.pixelSize: 10
                    color: Theme.alpha(Theme.foreground, 0.45)
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }
    }
}
