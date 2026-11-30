//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "."

ShellRoot {
    id: root

    readonly property string homeDir: Quickshell.env("HOME") || ""
    readonly property string statePath: homeDir + "/.local/share/hyprconf/.cache/quickpaste_state.json"
    readonly property string quickpastePy: homeDir + "/.hyprconf/hypr/scripts/py/quickpaste.py"

    property bool openRequested: Quickshell.env("QS_QUICKPASTE_OPEN") === "1"
    property bool pendingOpen: false

    property string screenName: ""
    property real cursorLocalX: 0
    property real cursorLocalY: 0
    property real stateMonWidth: 1920
    property real stateMonHeight: 1080
    property var reservedInsets: [0, 0, 0, 0]
    property string targetClass: ""

    property var allItems: []
    property var categoryCounts: ({ all: 0, texts: 0, links: 0, numbers: 0, emojis: 0, others: 0 })
    property string activeCategory: "all"
    property string searchQuery: ""
    property bool searchActive: false
    property var filteredItems: []
    property int selectedIndex: 0

    readonly property var categoryDefs: [
        { key: "all",     label: "All" },
        { key: "texts",   label: "Texts" },
        { key: "links",   label: "Links" },
        { key: "numbers", label: "Numbers" },
        { key: "emojis",  label: "Emojis" },
        { key: "others",  label: "Others" }
    ]

    function toHexRgb(c) {
        function hexByte(v) {
            var n = Math.max(0, Math.min(255, Math.round(v * 255)))
            var s = n.toString(16)
            return s.length < 2 ? "0" + s : s
        }
        return "#" + hexByte(c.r) + hexByte(c.g) + hexByte(c.b)
    }

    function svgUri(inner, strokeColor) {
        // Qt QSvgRenderer rejects 8-digit #AARRGGBB; emit strict #RRGGBB + stroke-opacity.
        var col = toHexRgb(strokeColor)
        var op = Number(strokeColor.a).toFixed(2)
        var xml = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + col + '" stroke-opacity="' + op + '" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round">' + inner + '</svg>'
        return "data:image/svg+xml;utf8," + encodeURIComponent(xml)
    }

    function iconForKind(kind, accentColor) {
        if (kind === "url") {
            return svgUri('<path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/><path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/>', accentColor)
        }
        if (kind === "number") {
            return svgUri('<line x1="4" y1="9" x2="20" y2="9"/><line x1="4" y1="15" x2="20" y2="15"/><line x1="10" y1="3" x2="8" y2="21"/><line x1="16" y1="3" x2="14" y2="21"/>', accentColor)
        }
        if (kind === "binary") {
            return svgUri('<rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><circle cx="8.5" cy="8.5" r="1.5"/><polyline points="21 15 16 10 5 21"/>', accentColor)
        }
        if (kind === "code") {
            return svgUri('<polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/>', accentColor)
        }
        if (kind === "path") {
            return svgUri('<path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"/>', accentColor)
        }
        if (kind === "email") {
            return svgUri('<path d="M4 4h16c1.1 0 2 .9 2 2v12c0 1.1-.9 2-2 2H4c-1.1 0-2-.9-2-2V6c0-1.1.9-2 2-2z"/><polyline points="22,6 12,13 2,6"/>', accentColor)
        }
        return svgUri('<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/>', accentColor)
    }

    function labelForEntry(entry) {
        if (!entry) return ""
        var cat = entry.category || "texts"
        var kind = entry.kind || "text"
        if (cat === "links") return (entry.host && entry.host.length > 0) ? entry.host : "LINK"
        if (cat === "numbers") return "NUM"
        if (cat === "emojis") return "EMOJI"
        if (kind === "binary") return "IMAGE"
        if (kind === "color") return "COLOR"
        if (kind === "code") return "CODE"
        if (kind === "path") return "PATH"
        if (kind === "email") return "MAIL"
        return String((entry.preview || "").length) + "ch"
    }

    function categoryLabel(key) {
        for (var i = 0; i < categoryDefs.length; i++) {
            if (categoryDefs[i].key === key) return categoryDefs[i].label
        }
        return "All"
    }

    function recomputeCounts(items) {
        var c = { all: items.length, texts: 0, links: 0, numbers: 0, emojis: 0, others: 0 }
        for (var i = 0; i < items.length; i++) {
            var cat = items[i].category || "others"
            if (c[cat] !== undefined) c[cat] += 1
        }
        root.categoryCounts = c
    }

    function rebuildFiltered() {
        var q = root.searchQuery.trim().toLowerCase()
        var cat = root.activeCategory
        var items = root.allItems
        var out = []
        for (var i = 0; i < items.length; i++) {
            var item = items[i]
            if (cat !== "all" && (item.category || "others") !== cat) continue
            if (q.length > 0) {
                var prev = (item.preview || "").toLowerCase()
                var host = (item.host || "").toLowerCase()
                if (prev.indexOf(q) === -1 && host.indexOf(q) === -1) continue
            }
            out.push(item)
        }
        root.filteredItems = out
        if (out.length === 0) {
            root.selectedIndex = 0
        } else if (root.selectedIndex >= out.length) {
            root.selectedIndex = out.length - 1
        }
        if (clipList.count > 0 && root.selectedIndex === 0) {
            clipList.positionViewAtIndex(0, ListView.Beginning)
        }
    }

    function setCategory(key) {
        if (root.activeCategory === key) return
        root.activeCategory = key
        root.selectedIndex = 0
        rebuildFiltered()
    }

    function cycleCategory(delta) {
        var idx = 0
        for (var i = 0; i < categoryDefs.length; i++) {
            if (categoryDefs[i].key === root.activeCategory) {
                idx = i
                break
            }
        }
        var next = (idx + delta + categoryDefs.length) % categoryDefs.length
        setCategory(categoryDefs[next].key)
    }

    function applyStateJson(rawText) {
        if (!rawText || rawText.trim().length === 0)
            return false
        try {
            var data = JSON.parse(rawText.trim())
            if (!data || typeof data !== "object")
                return false
            root.screenName = data.screenName || ""
            root.cursorLocalX = Number(data.localX || 0)
            root.cursorLocalY = Number(data.localY || 0)
            root.stateMonWidth = Number(data.monWidth || 1920)
            root.stateMonHeight = Number(data.monHeight || 1080)
            root.reservedInsets = Array.isArray(data.reserved) ? data.reserved : [0, 0, 0, 0]
            root.targetClass = data.targetClass || ""
            var items = Array.isArray(data.items) ? data.items : []
            root.allItems = items
            if (data.counts && typeof data.counts === "object") {
                root.categoryCounts = data.counts
            } else {
                root.recomputeCounts(items)
            }
            root.activeCategory = "all"
            root.searchQuery = ""
            root.searchActive = false
            root.selectedIndex = 0
            root.rebuildFiltered()
            return true
        } catch (e) {
            return false
        }
    }

    function findTargetScreen() {
        var screens = Quickshell.screens
        if (!screens || screens.length === 0)
            return null
        if (root.screenName.length > 0) {
            for (var i = 0; i < screens.length; i++) {
                if (screens[i].name === root.screenName)
                    return screens[i]
            }
        }
        return screens[0]
    }

    function showTooltip() {
        root.pendingOpen = false
        confirmWipeTimer.stop()
        root.confirmWipe = false
        var targetScreen = root.findTargetScreen()
        if (targetScreen && overlay.screen !== targetScreen) {
            overlay.screen = targetScreen
        }
        if (clipList.count > 0) {
            clipList.positionViewAtIndex(0, ListView.Beginning)
        }
        revealAnim.stop()
        cardHost.opacity = 0.0
        cardHost.scale = 0.94
        overlay.visible = true
        revealAnim.restart()
        focusScope.forceActiveFocus()
        postMapFocusTimer.restart()
    }

    Timer {
        id: postMapFocusTimer
        interval: 45
        repeat: false
        onTriggered: if (overlay.visible) focusScope.forceActiveFocus()
    }

    function openAtCursor() {
        root.pendingOpen = true
        openFallbackTimer.restart()
        stateFile.reload()
    }

    function closeTooltip() {
        root.pendingOpen = false
        openFallbackTimer.stop()
        revealAnim.stop()
        confirmWipeTimer.stop()
        root.confirmWipe = false
        root.searchActive = false
        root.searchQuery = ""
        overlay.visible = false
    }

    function toggleAtCursor() {
        if (overlay.visible) {
            closeTooltip()
        } else {
            openAtCursor()
        }
    }

    function pasteIndex(idx) {
        if (idx < 0 || idx >= root.filteredItems.length)
            return
        var entry = root.filteredItems[idx]
        if (!entry || !entry.raw)
            return
        closeTooltip()
        Quickshell.execDetached(["python3", root.quickpastePy, "--paste", String(entry.raw)])
    }

    function deleteFilteredIndex(idx) {
        if (idx < 0 || idx >= root.filteredItems.length)
            return
        var entry = root.filteredItems[idx]
        if (!entry || !entry.raw)
            return
        var nextAll = []
        for (var i = 0; i < root.allItems.length; i++) {
            if (root.allItems[i].raw !== entry.raw) {
                nextAll.push(root.allItems[i])
            }
        }
        root.allItems = nextAll
        root.recomputeCounts(nextAll)
        root.rebuildFiltered()
        Quickshell.execDetached(["python3", root.quickpastePy, "--delete", String(entry.raw)])
    }

    property bool confirmWipe: false

    Timer {
        id: confirmWipeTimer
        interval: 2600
        repeat: false
        onTriggered: root.confirmWipe = false
    }

    function wipeAllHistory() {
        if (!root.confirmWipe) {
            root.confirmWipe = true
            confirmWipeTimer.restart()
            return
        }
        confirmWipeTimer.stop()
        root.confirmWipe = false
        root.allItems = []
        root.recomputeCounts([])
        root.activeCategory = "all"
        root.searchActive = false
        root.searchQuery = ""
        searchInput.text = ""
        root.selectedIndex = 0
        root.rebuildFiltered()
        Quickshell.execDetached(["python3", root.quickpastePy, "--wipe"])
    }

    Component.onCompleted: {
        if (root.openRequested) {
            root.openAtCursor()
        }
    }

    FileView {
        id: stateFile
        path: root.statePath
        preload: false
        watchChanges: false
        onLoaded: {
            root.applyStateJson(text())
            if (root.pendingOpen || root.openRequested) {
                root.openRequested = false
                root.pendingOpen = false
                openFallbackTimer.stop()
                root.showTooltip()
            }
        }
    }

    Timer {
        id: openFallbackTimer
        interval: 120
        repeat: false
        onTriggered: {
            if (root.pendingOpen) {
                root.pendingOpen = false
                root.applyStateJson(stateFile.text())
                root.showTooltip()
            }
        }
    }

    IpcHandler {
        target: "quickpaste"
        function ping() {
            return "pong"
        }
        function quit() {
            Qt.quit()
        }
        function openAtCursor() {
            root.openAtCursor()
        }
        function close() {
            root.closeTooltip()
        }
        function toggleAtCursor() {
            root.toggleAtCursor()
        }
    }

    PanelWindow {
        id: overlay
        visible: false
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell-quickpaste"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // Dynamic card geometry clamped cleanly within monitor + bar reserved insets
        readonly property int edgeMargin: 12
        readonly property int cursorOffsetX: 12
        readonly property int cursorOffsetY: 14
        readonly property int cardWidth: 448
        readonly property int headerHeight: 38
        readonly property int catBarHeight: 30
        readonly property int searchBarHeight: root.searchActive ? 34 : 0
        readonly property int footerHeight: 24
        readonly property int rowHeight: 44
        readonly property int rowSpacing: 4
        readonly property int maxVisibleRows: 8
        readonly property int itemCount: root.filteredItems.length
        readonly property int visibleRows: Math.min(itemCount, maxVisibleRows)
        readonly property int listHeight: itemCount > 0
            ? (visibleRows * rowHeight + Math.max(0, visibleRows - 1) * rowSpacing)
            : 108
        readonly property int cardHeight: headerHeight + catBarHeight
            + (root.searchActive ? (searchBarHeight + 6) : 0)
            + listHeight + footerHeight + 38

        readonly property real screenW: overlay.width > 0 ? overlay.width : root.stateMonWidth
        readonly property real screenH: overlay.height > 0 ? overlay.height : root.stateMonHeight
        readonly property real insLeft: root.reservedInsets.length > 0 ? Number(root.reservedInsets[0] || 0) : 0
        readonly property real insTop: root.reservedInsets.length > 1 ? Number(root.reservedInsets[1] || 0) : 0
        readonly property real insRight: root.reservedInsets.length > 2 ? Number(root.reservedInsets[2] || 0) : 0
        readonly property real insBottom: root.reservedInsets.length > 3 ? Number(root.reservedInsets[3] || 0) : 0

        readonly property real minX: insLeft + edgeMargin
        readonly property real maxX: Math.max(minX, screenW - insRight - edgeMargin - cardWidth)
        readonly property real minY: insTop + edgeMargin
        readonly property real maxY: Math.max(minY, screenH - insBottom - edgeMargin - cardHeight)

        readonly property bool flippedLeft: (root.cursorLocalX + cursorOffsetX + cardWidth > screenW - insRight - edgeMargin)
            && (root.cursorLocalX - cursorOffsetX - cardWidth >= minX)
        readonly property bool flippedUp: (root.cursorLocalY + cursorOffsetY + cardHeight > screenH - insBottom - edgeMargin)
            && (root.cursorLocalY - cursorOffsetY - cardHeight >= minY)

        readonly property real rawX: flippedLeft
            ? (root.cursorLocalX - cursorOffsetX - cardWidth)
            : (root.cursorLocalX + cursorOffsetX)
        readonly property real rawY: flippedUp
            ? (root.cursorLocalY - cursorOffsetY - cardHeight)
            : (root.cursorLocalY + cursorOffsetY)

        readonly property real cardX: Math.max(minX, Math.min(maxX, rawX))
        readonly property real cardY: Math.max(minY, Math.min(maxY, rawY))

        FocusScope {
            id: focusScope
            anchors.fill: parent
            focus: true

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    if (root.searchActive) {
                        root.searchActive = false
                        root.searchQuery = ""
                        searchInput.text = ""
                        focusScope.forceActiveFocus()
                    } else {
                        root.closeTooltip()
                    }
                    event.accepted = true
                    return
                }
                if ((event.key === Qt.Key_Slash && !root.searchActive) || (event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier))) {
                    root.searchActive = true
                    searchFocusTimer.restart()
                    event.accepted = true
                    return
                }
                if (event.key === Qt.Key_Tab) {
                    root.cycleCategory(1)
                    event.accepted = true
                    return
                }
                if (event.key === Qt.Key_Backtab) {
                    root.cycleCategory(-1)
                    event.accepted = true
                    return
                }
                if (!root.searchActive && event.key === Qt.Key_Right) {
                    root.cycleCategory(1)
                    event.accepted = true
                    return
                }
                if (!root.searchActive && event.key === Qt.Key_Left) {
                    root.cycleCategory(-1)
                    event.accepted = true
                    return
                }
                if (event.key === Qt.Key_Down || (!root.searchActive && event.key === Qt.Key_J)) {
                    if (root.filteredItems.length > 0) {
                        root.selectedIndex = (root.selectedIndex + 1) % root.filteredItems.length
                        clipList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                    }
                    event.accepted = true
                    return
                }
                if (event.key === Qt.Key_Up || (!root.searchActive && event.key === Qt.Key_K)) {
                    if (root.filteredItems.length > 0) {
                        root.selectedIndex = (root.selectedIndex - 1 + root.filteredItems.length) % root.filteredItems.length
                        clipList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                    }
                    event.accepted = true
                    return
                }
                if (event.key === Qt.Key_PageDown) {
                    if (root.filteredItems.length > 0) {
                        root.selectedIndex = Math.min(root.filteredItems.length - 1, root.selectedIndex + 6)
                        clipList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                    }
                    event.accepted = true
                    return
                }
                if (event.key === Qt.Key_PageUp) {
                    if (root.filteredItems.length > 0) {
                        root.selectedIndex = Math.max(0, root.selectedIndex - 6)
                        clipList.positionViewAtIndex(root.selectedIndex, ListView.Contain)
                    }
                    event.accepted = true
                    return
                }
                if (event.key === Qt.Key_Delete && !root.searchActive) {
                    root.deleteFilteredIndex(root.selectedIndex)
                    event.accepted = true
                    return
                }
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.pasteIndex(root.selectedIndex)
                    event.accepted = true
                    return
                }
                if (!root.searchActive && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                    var idx = event.key - Qt.Key_1
                    if (idx < root.filteredItems.length) {
                        root.pasteIndex(idx)
                    }
                    event.accepted = true
                }
            }

            Timer {
                id: searchFocusTimer
                interval: 20
                repeat: false
                onTriggered: searchInput.forceActiveFocus()
            }

            // Transparent click-outside backdrop (alpha 0.0 avoids Hyprland blur bleed)
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onPressed: root.closeTooltip()
            }

            Item {
                id: cardHost
                x: overlay.cardX
                y: overlay.cardY
                width: overlay.cardWidth
                height: overlay.cardHeight

                transformOrigin: {
                    if (overlay.flippedLeft && overlay.flippedUp) return Item.BottomRight
                    if (overlay.flippedLeft) return Item.TopRight
                    if (overlay.flippedUp) return Item.BottomLeft
                    return Item.TopLeft
                }

                ParallelAnimation {
                    id: revealAnim
                    NumberAnimation {
                        target: cardHost
                        property: "opacity"
                        from: 0.0
                        to: 1.0
                        duration: 120
                        easing.type: Easing.OutCubic
                    }
                    SpringAnimation {
                        target: cardHost
                        property: "scale"
                        from: 0.94
                        to: 1.0
                        spring: 5.2
                        damping: 0.45
                        epsilon: 0.005
                    }
                }

                // Consume pointer clicks inside tooltip card so outside-dismiss doesn't fire
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPressed: function(mouse) { mouse.accepted = true }
                }

                Rectangle {
                    id: tooltipCard
                    anchors.fill: parent
                    radius: Theme.radiusCard
                    color: Theme.glassBase
                    border.width: 1
                    border.color: Theme.glassRimMid
                    clip: true

                    // Top inner obsidian rim highlight
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: Math.max(0, tooltipCard.radius - 1)
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.glassRimTop
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 6

                        // Compact Header
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: overlay.headerHeight - 6
                            spacing: 8

                            Rectangle {
                                width: 26
                                height: 26
                                radius: 8
                                color: Theme.accentSoft
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.30)

                                Image {
                                    anchors.centerIn: parent
                                    width: 14
                                    height: 14
                                    sourceSize: Qt.size(14, 14)
                                    source: root.svgUri('<rect x="8" y="2" width="8" height="4" rx="1" ry="1"/><path d="M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2"/>', Theme.mix(Theme.accent, Theme.foreground, 0.25))
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: "Quick Paste"
                                color: Theme.foreground
                                font.family: "Inter"
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            // Toggle Search Filter Button
                            Rectangle {
                                implicitWidth: 24
                                implicitHeight: 22
                                radius: 7
                                color: root.searchActive
                                    ? Theme.accentSoft
                                    : (searchBtnHover.containsMouse ? Theme.alpha(Theme.foreground, 0.10) : Theme.glassCard)
                                border.width: 1
                                border.color: root.searchActive
                                    ? Theme.alpha(Theme.accent, 0.45)
                                    : Theme.alpha(Theme.foreground, 0.08)

                                Image {
                                    anchors.centerIn: parent
                                    width: 12
                                    height: 12
                                    sourceSize: Qt.size(12, 12)
                                    source: root.svgUri('<circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/>', root.searchActive ? Theme.accent : Theme.alpha(Theme.foreground, 0.72))
                                }

                                MouseArea {
                                    id: searchBtnHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.searchActive = !root.searchActive
                                        if (root.searchActive) {
                                            searchFocusTimer.restart()
                                        } else {
                                            root.searchQuery = ""
                                            searchInput.text = ""
                                            focusScope.forceActiveFocus()
                                        }
                                    }
                                }
                            }

                            // Clear All Clipboard History Button (2-step click confirm)
                            Rectangle {
                                visible: root.allItems.length > 0
                                implicitWidth: clearBtnRow.implicitWidth + 12
                                implicitHeight: 22
                                radius: 7
                                color: root.confirmWipe
                                    ? Theme.alpha(Theme.error, 0.24)
                                    : (clearAllMouse.containsMouse ? Theme.alpha(Theme.error, 0.16) : Theme.glassCard)
                                border.width: 1
                                border.color: root.confirmWipe
                                    ? Theme.alpha(Theme.error, 0.75)
                                    : (clearAllMouse.containsMouse ? Theme.alpha(Theme.error, 0.45) : Theme.alpha(Theme.foreground, 0.08))

                                Behavior on color { ColorAnimation { duration: 110 } }
                                Behavior on border.color { ColorAnimation { duration: 110 } }

                                Row {
                                    id: clearBtnRow
                                    anchors.centerIn: parent
                                    spacing: 4

                                    Image {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 11
                                        height: 11
                                        sourceSize: Qt.size(11, 11)
                                        source: root.svgUri('<polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/>', (root.confirmWipe || clearAllMouse.containsMouse) ? Theme.error : Theme.alpha(Theme.foreground, 0.72))
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.confirmWipe ? "Confirm?" : "Clear All"
                                        color: (root.confirmWipe || clearAllMouse.containsMouse) ? Theme.error : Theme.alpha(Theme.foreground, 0.76)
                                        font.family: "Inter"
                                        font.pixelSize: 10
                                        font.weight: root.confirmWipe ? Font.DemiBold : Font.Medium
                                    }
                                }

                                MouseArea {
                                    id: clearAllMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.wipeAllHistory()
                                }
                            }

                            // Total Item Counter Pill
                            Rectangle {
                                implicitWidth: countText.implicitWidth + 12
                                implicitHeight: 22
                                radius: Theme.radiusPill
                                color: Theme.glassCard
                                border.width: 1
                                border.color: Theme.alpha(Theme.foreground, 0.08)

                                Text {
                                    id: countText
                                    anchors.centerIn: parent
                                    text: root.filteredItems.length === root.allItems.length
                                        ? (root.allItems.length + " clips")
                                        : (root.filteredItems.length + "/" + root.allItems.length)
                                    color: Theme.alpha(Theme.foreground, 0.72)
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                }
                            }
                        }

                        // Category Pill Strip: All | Texts | Links | Numbers | Emojis | Others
                        Flickable {
                            id: catFlick
                            Layout.fillWidth: true
                            Layout.preferredHeight: overlay.catBarHeight
                            contentWidth: catRow.implicitWidth
                            contentHeight: overlay.catBarHeight
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            Row {
                                id: catRow
                                height: overlay.catBarHeight
                                spacing: 5

                                Repeater {
                                    model: root.categoryDefs

                                    Rectangle {
                                        id: catPill
                                        required property var modelData
                                        readonly property bool isActive: root.activeCategory === modelData.key
                                        readonly property int catCount: Number(root.categoryCounts[modelData.key] || 0)

                                        height: 26
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitWidth: pillInner.implicitWidth + 14
                                        radius: 8
                                        color: isActive
                                            ? Theme.accentSoft
                                            : (catMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.09) : Theme.glassWell)
                                        border.width: 1
                                        border.color: isActive
                                            ? Theme.alpha(Theme.accent, 0.55)
                                            : Theme.alpha(Theme.foreground, 0.08)
                                        opacity: (catCount === 0 && !isActive && modelData.key !== "all") ? 0.52 : 1.0

                                        Behavior on color { ColorAnimation { duration: 100 } }
                                        Behavior on border.color { ColorAnimation { duration: 100 } }

                                        Row {
                                            id: pillInner
                                            anchors.centerIn: parent
                                            spacing: 4

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: catPill.modelData.label
                                                color: catPill.isActive ? Theme.foreground : Theme.alpha(Theme.foreground, 0.78)
                                                font.family: "Inter"
                                                font.pixelSize: 11
                                                font.weight: catPill.isActive ? Font.DemiBold : Font.Medium
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: String(catPill.catCount)
                                                color: catPill.isActive ? Theme.accent : Theme.alpha(Theme.foreground, 0.45)
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: 10
                                                font.weight: Font.Medium
                                            }
                                        }

                                        MouseArea {
                                            id: catMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.setCategory(catPill.modelData.key)
                                        }
                                    }
                                }
                            }
                        }

                        // Inline Quick Filter Search (shown on '/' or search icon)
                        Rectangle {
                            visible: root.searchActive
                            Layout.fillWidth: true
                            Layout.preferredHeight: overlay.searchBarHeight
                            radius: 9
                            color: Theme.glassWell
                            border.width: 1
                            border.color: Theme.alpha(Theme.accent, 0.35)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 8
                                spacing: 6

                                Image {
                                    width: 12
                                    height: 12
                                    sourceSize: Qt.size(12, 12)
                                    source: root.svgUri('<circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/>', Theme.accent)
                                }

                                TextInput {
                                    id: searchInput
                                    Layout.fillWidth: true
                                    color: Theme.foreground
                                    font.family: "Inter"
                                    font.pixelSize: 12
                                    clip: true
                                    selectByMouse: true
                                    onTextChanged: {
                                        root.searchQuery = text
                                        root.selectedIndex = 0
                                        root.rebuildFiltered()
                                    }

                                    Text {
                                        visible: !searchInput.text
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Filter clipboard history..."
                                        color: Theme.alpha(Theme.foreground, 0.38)
                                        font: searchInput.font
                                    }
                                }

                                Text {
                                    visible: searchInput.text.length > 0
                                    text: "Clear"
                                    color: Theme.accent
                                    font.family: "Inter"
                                    font.pixelSize: 10
                                    font.weight: Font.Medium

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            searchInput.text = ""
                                            searchInput.forceActiveFocus()
                                        }
                                    }
                                }
                            }
                        }

                        // Subtle divider
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            color: Theme.alpha(Theme.foreground, 0.08)
                        }

                        // Scrollable History List (renders ALL entries cleanly)
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: root.filteredItems.length > 0

                            ListView {
                                id: clipList
                                anchors.fill: parent
                                anchors.rightMargin: needsScroll ? 7 : 0
                                model: root.filteredItems
                                spacing: overlay.rowSpacing
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds

                                readonly property bool needsScroll: contentHeight > height + 1

                                delegate: Rectangle {
                                    id: rowItem
                                    required property var modelData
                                    required property int index

                                    readonly property bool isSelected: index === root.selectedIndex
                                    readonly property string cat: modelData.category || "texts"
                                    readonly property string kind: modelData.kind || "text"
                                    readonly property bool isUrl: cat === "links"
                                    readonly property bool isNumber: cat === "numbers"
                                    readonly property bool isEmoji: cat === "emojis"
                                    readonly property bool isColor: kind === "color"
                                    readonly property bool isHovered: rowMouse.containsMouse || delMouse.containsMouse

                                    width: clipList.width
                                    height: overlay.rowHeight
                                    radius: 10
                                    color: isHovered
                                        ? Theme.alpha(Theme.accent, 0.20)
                                        : (isSelected ? Theme.glassElevated : Theme.alpha(Theme.surface, 0.36))
                                    border.width: 1
                                    border.color: (isHovered || isSelected)
                                        ? Theme.alpha(Theme.accent, isHovered ? 0.55 : 0.35)
                                        : Theme.alpha(Theme.foreground, 0.05)

                                    Behavior on color { ColorAnimation { duration: 90 } }
                                    Behavior on border.color { ColorAnimation { duration: 90 } }

                                    readonly property bool validPreviewColor: rowItem.isColor
                                        && typeof rowItem.modelData.preview === "string"
                                        && /^(#[0-9a-fA-F]{3,8}|rgb\(|hsl\(|rgba\(|hsla\()/i.test(rowItem.modelData.preview.trim())

                                    MouseArea {
                                        id: rowMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onEntered: root.selectedIndex = rowItem.index
                                        onClicked: root.pasteIndex(rowItem.index)
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 8

                                        // Category Icon / Emoji Glyph / Color Swatch
                                        Rectangle {
                                            width: 28
                                            height: 28
                                            radius: 8
                                            color: {
                                                if (rowItem.validPreviewColor) return rowItem.modelData.preview.trim()
                                                if (rowItem.isUrl || rowItem.isNumber) return Theme.accentSoft
                                                if (rowItem.isEmoji) return Theme.alpha(Theme.surface, 0.72)
                                                return Theme.alpha(Theme.foreground, 0.06)
                                            }
                                            border.width: 1
                                            border.color: {
                                                if (rowItem.validPreviewColor) return Theme.alpha(Theme.foreground, 0.30)
                                                if (rowItem.isUrl || rowItem.isNumber) return Theme.alpha(Theme.accent, 0.30)
                                                return Theme.alpha(Theme.foreground, 0.08)
                                            }

                                            // Copied emoji itself as visual preview
                                            Text {
                                                visible: rowItem.isEmoji
                                                anchors.centerIn: parent
                                                text: (rowItem.modelData.preview || "").trim()
                                                font.pixelSize: 16
                                                elide: Text.ElideNone
                                            }

                                            Image {
                                                visible: !rowItem.validPreviewColor && !rowItem.isEmoji
                                                anchors.centerIn: parent
                                                width: 14
                                                height: 14
                                                sourceSize: Qt.size(14, 14)
                                                source: root.iconForKind(
                                                    rowItem.kind,
                                                    (rowItem.isUrl || rowItem.isNumber)
                                                        ? Theme.mix(Theme.accent, Theme.foreground, 0.25)
                                                        : Theme.alpha(Theme.foreground, 0.85)
                                                )
                                            }
                                        }

                                        // Preview Content + Meta Sub-badge
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            Text {
                                                Layout.fillWidth: true
                                                text: rowItem.modelData.preview || ""
                                                color: Theme.foreground
                                                font.family: (rowItem.isUrl || rowItem.isNumber || rowItem.kind === "code" || rowItem.kind === "path")
                                                    ? "JetBrains Mono"
                                                    : "Inter"
                                                font.pixelSize: rowItem.isEmoji ? 14 : 12
                                                font.weight: (rowItem.isHovered || rowItem.isSelected) ? Font.Medium : Font.Normal
                                                elide: Text.ElideRight
                                                maximumLineCount: 1
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: root.labelForEntry(rowItem.modelData)
                                                color: rowItem.isUrl ? Theme.accent : Theme.alpha(Theme.foreground, 0.50)
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: 10
                                                elide: Text.ElideRight
                                                maximumLineCount: 1
                                            }
                                        }

                                        // Delete Entry Button (hover / selected)
                                        Rectangle {
                                            visible: rowItem.isHovered || rowItem.isSelected
                                            implicitWidth: 20
                                            implicitHeight: 20
                                            radius: 6
                                            color: delMouse.containsMouse
                                                ? Theme.alpha(Theme.error, 0.24)
                                                : Theme.alpha(Theme.foreground, 0.06)
                                            border.width: 1
                                            border.color: delMouse.containsMouse
                                                ? Theme.alpha(Theme.error, 0.55)
                                                : Theme.alpha(Theme.foreground, 0.08)

                                            Image {
                                                anchors.centerIn: parent
                                                width: 11
                                                height: 11
                                                sourceSize: Qt.size(11, 11)
                                                source: root.svgUri('<line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/>', delMouse.containsMouse ? Theme.error : Theme.alpha(Theme.foreground, 0.65))
                                            }

                                            MouseArea {
                                                id: delMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.deleteFilteredIndex(rowItem.index)
                                            }
                                        }

                                        // Quick Keycap (1..9 in active view)
                                        Rectangle {
                                            visible: rowItem.index < 9
                                            implicitWidth: 19
                                            implicitHeight: 19
                                            radius: 5
                                            color: (rowItem.isHovered || rowItem.isSelected)
                                                ? Theme.alpha(Theme.accent, 0.24)
                                                : Theme.alpha(Theme.background, 0.65)
                                            border.width: 1
                                            border.color: Theme.alpha(Theme.foreground, 0.10)

                                            Text {
                                                anchors.centerIn: parent
                                                text: String(rowItem.index + 1)
                                                color: (rowItem.isHovered || rowItem.isSelected) ? Theme.foreground : Theme.alpha(Theme.foreground, 0.62)
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: 10
                                                font.weight: Font.Medium
                                            }
                                        }
                                    }
                                }
                            }

                            // Slim Obsidian Scrollbar Track
                            Rectangle {
                                visible: clipList.needsScroll
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.right: parent.right
                                width: 3
                                radius: 1.5
                                color: Theme.alpha(Theme.foreground, 0.06)

                                Rectangle {
                                    width: parent.width
                                    radius: 1.5
                                    color: Theme.alpha(Theme.accent, 0.60)
                                    height: Math.max(18, parent.height * clipList.visibleArea.heightRatio)
                                    y: parent.height * clipList.visibleArea.yPosition
                                }
                            }
                        }

                        // Category / Search Empty State
                        ColumnLayout {
                            visible: root.filteredItems.length === 0
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 6

                            Item { Layout.fillHeight: true }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.allItems.length === 0
                                    ? "Clipboard history is empty"
                                    : (root.searchQuery.length > 0
                                        ? "No matching entries"
                                        : ("No " + root.categoryLabel(root.activeCategory).toLowerCase() + " copied yet"))
                                color: Theme.foreground
                                font.family: "Inter"
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.allItems.length === 0
                                    ? "Copy text, links, numbers, emojis or images"
                                    : "Try another category or clear filter"
                                color: Theme.muted
                                font.family: "Inter"
                                font.pixelSize: 11
                            }
                            Rectangle {
                                visible: root.activeCategory !== "all" || root.searchQuery.length > 0
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: resetLbl.implicitWidth + 16
                                implicitHeight: 22
                                radius: 7
                                color: Theme.accentSoft
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.35)

                                Text {
                                    id: resetLbl
                                    anchors.centerIn: parent
                                    text: "Show All Clips"
                                    color: Theme.foreground
                                    font.family: "Inter"
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.activeCategory = "all"
                                        root.searchActive = false
                                        root.searchQuery = ""
                                        searchInput.text = ""
                                        root.rebuildFiltered()
                                    }
                                }
                            }
                            Item { Layout.fillHeight: true }
                        }

                        // Compact Footer Hint
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: overlay.footerHeight - 4
                            spacing: 6

                            Text {
                                Layout.fillWidth: true
                                text: "Click or 1-9 paste · Tab filter · / search"
                                color: Theme.alpha(Theme.foreground, 0.62)
                                font.family: "Inter"
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: root.filteredItems.length > 0
                                text: (root.selectedIndex + 1) + "/" + root.filteredItems.length
                                color: Theme.alpha(Theme.accent, 0.85)
                                font.family: "JetBrains Mono"
                                font.pixelSize: 10
                            }

                            Text {
                                text: "Esc"
                                color: Theme.alpha(Theme.foreground, 0.68)
                                font.family: "JetBrains Mono"
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }
        }
    }
}
