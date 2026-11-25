//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets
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
    onClosed: Qt.quit()

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "quickshell-emoji"

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    readonly property string emojisJsonPath: homeDir + "/.hyprconf/quickshell/emoji/emojis.json"
    readonly property string recentJsonPath: homeDir + "/.hyprconf/hypr/.cache/recent_emojis.json"

    property var allEmojis: []
    property var recentEmojiChars: []
    property var filteredEmojis: []
    property string currentCategory: "all" // "recent", "all", "people", "nature", "food", "activity", "travel", "objects", "symbols", "flags"
    property string searchQuery: ""
    property int selectedIndex: 0
    property var hoveredEmojiData: null

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string searchSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>')
    readonly property string searchAccentSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>')
    readonly property string closeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>')
    readonly property string sparkleSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2l3.09 6.26L22 9.27l-5 4.87 1.18 6.88L12 17.77l-6.18 3.25L7 14.14 2 9.27l6.91-1.01L12 2z"/></svg>')
    readonly property string bulbSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18h6"/><path d="M10 22h4"/><path d="M15.09 14c.18-.98.65-1.74 1.41-2.5A4.65 4.65 0 0 0 18 8 6 6 0 0 0 6 8c0 1 .23 2.23 1.5 3.5A4.61 4.61 0 0 1 8.91 14"/></svg>')

    function getCatSvg(catId, active) {
        var col = active ? Theme.accent : Theme.alpha(Theme.foreground, 0.72)
        var inner = ""
        switch (catId) {
            case "recent": inner = '<polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"/>'; break
            case "all": inner = '<circle cx="12" cy="12" r="10"/><line x1="2" y1="12" x2="22" y2="12"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/>'; break
            case "people": inner = '<circle cx="12" cy="12" r="10"/><path d="M8 14s1.5 2 4 2 4-2 4-2"/><line x1="9" y1="9" x2="9.01" y2="9"/><line x1="15" y1="9" x2="15.01" y2="9"/>'; break
            case "nature": inner = '<path d="M11 20A7 7 0 0 1 9.8 6.1C15.5 5 17 4.48 19 2c1 2 2 4.18 2 8 0 5.5-4.78 10-10 10Z"/><path d="M2 21c0-3 1.85-5.36 5.08-6C9.5 14.52 12 13 13 12"/>'; break
            case "food": inner = '<path d="M18 8h1a4 4 0 0 1 0 8h-1"/><path d="M2 8h16v9a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4V8z"/><line x1="6" y1="1" x2="6" y2="4"/><line x1="10" y1="1" x2="10" y2="4"/><line x1="14" y1="1" x2="14" y2="4"/>'; break
            case "activity": inner = '<circle cx="12" cy="12" r="10"/><path d="M12 2a14.5 14.5 0 0 0 0 20 14.5 14.5 0 0 0 0-20"/><path d="M2 12h20"/>'; break
            case "travel": inner = '<path d="M21 16v-2l-8-5V3.5a1.5 1.5 0 0 0-3 0V9l-8 5v2l8-2.5V19l-2 1.5V22l3.5-1 3.5 1v-1.5L13 19v-5.5l8 2.5z"/>'; break
            case "objects": inner = '<path d="M9 18h6"/><path d="M10 22h4"/><path d="M15.09 14c.18-.98.65-1.74 1.41-2.5A4.65 4.65 0 0 0 18 8 6 6 0 0 0 6 8c0 1 .23 2.23 1.5 3.5A4.61 4.61 0 0 1 8.91 14"/>'; break
            case "symbols": inner = '<path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78l1.06 1.06L12 21.23l7.78-7.78 1.06-1.06a5.5 5.5 0 0 0 0-7.78z"/>'; break
            case "flags": inner = '<path d="M4 15s1-1 4-1 5 2 8 2 4-1 4-1V3s-1 1-4 1-5-2-8-2-4 1-4 1z"/><line x1="4" y1="22" x2="4" y2="15"/>'; break
            default: inner = '<circle cx="12" cy="12" r="9"/>'
        }
        return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + col + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' + inner + '</svg>')
    }

    Timer {
        id: focusTimer
        interval: 80
        running: true
        repeat: false
        onTriggered: {
            searchInput.forceActiveFocus()
            searchInput.selectAll()
        }
    }

    // ── DATA LOADERS ─────────────────────────────────────────────────────────
    Process {
        id: recentLoader
        command: ["python3", "-c", "import json, os; p=os.path.expanduser('~/.hyprconf/hypr/.cache/recent_emojis.json'); print(open(p, encoding='utf-8').read() if os.path.exists(p) else '[]')"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return
                try {
                    var parsed = JSON.parse(text.trim())
                    if (Array.isArray(parsed)) {
                        root.recentEmojiChars = parsed
                        root.updateFilter()
                    }
                } catch(e) {}
            }
        }
    }

    Process {
        id: emojiLoader
        command: ["cat", root.emojisJsonPath]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text) return
                try {
                    var parsed = JSON.parse(text.trim())
                    if (Array.isArray(parsed)) {
                        root.allEmojis = parsed
                        root.updateFilter()
                    }
                } catch(e) {}
            }
        }
    }

    // ── FILTERING ENGINE ─────────────────────────────────────────────────────
    function updateFilter() {
        if (!root.allEmojis || root.allEmojis.length === 0) {
            root.filteredEmojis = []
            return
        }

        var q = root.searchQuery.trim().toLowerCase()
        var cat = root.currentCategory
        var results = []

        if (cat === "recent") {
            // Build recent list in order of recentEmojiChars
            var charMap = {}
            for (var r = 0; r < root.allEmojis.length; r++) {
                charMap[root.allEmojis[r].emoji] = root.allEmojis[r]
            }
            for (var i = 0; i < root.recentEmojiChars.length; i++) {
                var c = root.recentEmojiChars[i]
                if (charMap[c]) {
                    if (q.length === 0 || matchesQuery(charMap[c], q)) {
                        results.push(charMap[c])
                    }
                }
            }
            root.filteredEmojis = results
            return
        }

        for (var idx = 0; idx < root.allEmojis.length; idx++) {
            var item = root.allEmojis[idx]

            // Category match
            if (cat !== "all") {
                if (cat === "nature") {
                    if (item.category !== "nature" && item.category !== "animals") continue
                } else if (item.category !== cat) {
                    continue
                }
            }

            // Search query match
            if (q.length > 0) {
                if (!matchesQuery(item, q)) continue
            }

            results.push(item)
        }

        root.filteredEmojis = results
        root.selectedIndex = 0
    }

    function matchesQuery(item, q) {
        if (item.emoji === q) return true
        if (item.name && item.name.toLowerCase().indexOf(q) !== -1) return true
        if (item.keywords && Array.isArray(item.keywords)) {
            for (var k = 0; k < item.keywords.length; k++) {
                if (item.keywords[k].toLowerCase().indexOf(q) !== -1) return true
            }
        }
        return false
    }

    // ── PICK & PASTE DISPATCHER ──────────────────────────────────────────────
    function chooseEmoji(emojiChar) {
        if (!emojiChar || emojiChar.length === 0) return
        Quickshell.execDetached(["wl-copy", "--", emojiChar])
        Quickshell.execDetached(["wl-copy", "--primary", "--", emojiChar])
        Quickshell.execDetached(["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/paste-emoji.py", emojiChar])
        root.visible = false
        closeTimer.restart()
    }

    Timer {
        id: closeTimer
        interval: 120
        repeat: false
        onTriggered: Qt.quit()
    }

    // ── OUTSIDE DISMISS ──────────────────────────────────────────────────────
    MouseArea {
        anchors.fill: parent
        onClicked: Qt.quit()
    }

    Shortcut {
        sequence: "Escape"
        onActivated: Qt.quit()
    }

    // ── MAIN MODAL OBSIDIAN CARD ─────────────────────────────────────────────
    Rectangle {
        id: mainCard
        width: 620
        height: 520
        anchors.centerIn: parent
        radius: 24
        color: Theme.alpha(Theme.background, 0.84)
        border.color: Theme.alpha(Theme.foreground, 0.16)
        border.width: 1
        clip: true

        // Inner soft radial ambient accent glow at top
        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.7
            height: 120
            radius: 60
            color: Theme.alpha(Theme.accent, 0.08)
            opacity: 0.7
        }

        // Prevent outside clicks through card
        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        Column {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // ── 1. HEADER ROW: TITLE & BADGES & CLOSE ────────────────────────
            RowLayout {
                width: parent.width

                Row {
                    spacing: 8
                    Layout.alignment: Qt.AlignVCenter

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 8
                        color: Theme.alpha(Theme.accent, 0.18)
                        border.color: Theme.alpha(Theme.accent, 0.35)
                        border.width: 1
                        anchors.verticalCenter: parent.verticalCenter

                        Image {
                            anchors.centerIn: parent
                            width: 14
                            height: 14
                            source: root.sparkleSvg
                            sourceSize: Qt.size(28, 28)
                        }
                    }

                    Text {
                        text: "EMOJI STUDIO"
                        font.family: "Outfit"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        font.letterSpacing: 1.2
                        color: Theme.foreground
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Rectangle {
                        width: countText.implicitWidth + 12
                        height: 20
                        radius: 10
                        color: Theme.alpha(Theme.foreground, 0.08)
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            id: countText
                            anchors.centerIn: parent
                            text: root.filteredEmojis.length + " emojis"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: Theme.alpha(Theme.foreground, 0.60)
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Quick Close Button (✕)
                Rectangle {
                    width: 26
                    height: 26
                    radius: 13
                    color: closeMouse.containsMouse ? Theme.alpha("#ef4444", 0.20) : Theme.alpha(Theme.foreground, 0.08)
                    border.color: closeMouse.containsMouse ? Theme.alpha("#ef4444", 0.40) : "transparent"
                    border.width: 1

                    Image {
                        anchors.centerIn: parent
                        width: 11
                        height: 11
                        source: root.closeSvg
                        sourceSize: Qt.size(22, 22)
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Qt.quit()
                    }
                }
            }

            // ── 2. SEARCH INPUT BAR ──────────────────────────────────────────
            Rectangle {
                id: searchBar
                width: parent.width
                height: 42
                radius: 21
                color: Theme.alpha(Theme.surface, 0.75)
                border.color: searchInput.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.14)
                border.width: searchInput.activeFocus ? 1.5 : 1

                Behavior on border.color { ColorAnimation { duration: 150 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 12
                    spacing: 8

                    Image {
                        width: 16
                        height: 16
                        source: root.searchSvg
                        sourceSize: Qt.size(32, 32)
                        opacity: searchInput.activeFocus ? 0.9 : 0.5
                    }

                    TextField {
                        id: searchInput
                        Layout.fillWidth: true
                        font.family: "Outfit"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: Theme.foreground
                        placeholderText: "Search emojis by name or keyword (e.g. fire, laugh, rocket)..."
                        placeholderTextColor: Theme.alpha(Theme.foreground, 0.40)
                        background: null
                        selectByMouse: true
                        focus: true

                        onTextChanged: {
                            root.searchQuery = text
                            root.updateFilter()
                        }

                        Keys.onDownPressed: {
                            var cols = Math.max(1, Math.floor(grid.width / grid.cellWidth))
                            if (root.filteredEmojis.length > 0) {
                                root.selectedIndex = Math.min(root.filteredEmojis.length - 1, root.selectedIndex + cols)
                                root.hoveredEmojiData = root.filteredEmojis[root.selectedIndex]
                                grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
                            }
                        }
                        Keys.onUpPressed: {
                            var cols = Math.max(1, Math.floor(grid.width / grid.cellWidth))
                            if (root.filteredEmojis.length > 0) {
                                root.selectedIndex = Math.max(0, root.selectedIndex - cols)
                                root.hoveredEmojiData = root.filteredEmojis[root.selectedIndex]
                                grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
                            }
                        }
                        Keys.onRightPressed: function(event) {
                            if (searchInput.text.length > 0 && searchInput.cursorPosition < searchInput.text.length) return
                            event.accepted = true
                            if (root.filteredEmojis.length > 0) {
                                root.selectedIndex = Math.min(root.filteredEmojis.length - 1, root.selectedIndex + 1)
                                root.hoveredEmojiData = root.filteredEmojis[root.selectedIndex]
                                grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
                            }
                        }
                        Keys.onLeftPressed: function(event) {
                            if (searchInput.text.length > 0 && searchInput.cursorPosition > 0) return
                            event.accepted = true
                            if (root.filteredEmojis.length > 0) {
                                root.selectedIndex = Math.max(0, root.selectedIndex - 1)
                                root.hoveredEmojiData = root.filteredEmojis[root.selectedIndex]
                                grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
                            }
                        }
                        Keys.onReturnPressed: {
                            if (root.filteredEmojis.length > 0 && root.selectedIndex >= 0 && root.selectedIndex < root.filteredEmojis.length) {
                                root.chooseEmoji(root.filteredEmojis[root.selectedIndex].emoji)
                            }
                        }
                        Keys.onEnterPressed: {
                            if (root.filteredEmojis.length > 0 && root.selectedIndex >= 0 && root.selectedIndex < root.filteredEmojis.length) {
                                root.chooseEmoji(root.filteredEmojis[root.selectedIndex].emoji)
                            }
                        }
                    }

                    // Clear search button
                    Rectangle {
                        width: 20
                        height: 20
                        radius: 10
                        visible: searchInput.text.length > 0
                        color: clearMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.20) : Theme.alpha(Theme.foreground, 0.10)

                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            font.pixelSize: 10
                            color: Theme.alpha(Theme.foreground, 0.70)
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                searchInput.text = ""
                                searchInput.forceActiveFocus()
                            }
                        }
                    }
                }
            }

            // ── 3. HORIZONTAL CATEGORY PILLS BAR ─────────────────────────────
            Flickable {
                id: catFlickable
                width: parent.width
                height: 32
                contentWidth: catRow.width
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Row {
                    id: catRow
                    spacing: 6

                    readonly property var categories: [
                        { id: "recent", label: "Recent" },
                        { id: "all", label: "All" },
                        { id: "people", label: "Smileys" },
                        { id: "nature", label: "Nature" },
                        { id: "food", label: "Food" },
                        { id: "activity", label: "Activity" },
                        { id: "travel", label: "Travel" },
                        { id: "objects", label: "Objects" },
                        { id: "symbols", label: "Symbols" },
                        { id: "flags", label: "Flags" }
                    ]

                    Repeater {
                        model: catRow.categories

                        delegate: Rectangle {
                            id: catPill
                            height: 28
                            width: pillInnerRow.implicitWidth + 20
                            radius: 14
                            color: {
                                if (root.currentCategory === modelData.id) return Theme.alpha(Theme.accent, 0.26)
                                if (pillMouse.containsMouse) return Theme.alpha(Theme.foreground, 0.12)
                                return Theme.alpha(Theme.foreground, 0.05)
                            }
                            border.color: {
                                if (root.currentCategory === modelData.id) return Theme.accent
                                if (pillMouse.containsMouse) return Theme.alpha(Theme.foreground, 0.25)
                                return "transparent"
                            }
                            border.width: 1

                            Behavior on color { ColorAnimation { duration: 120 } }
                            Behavior on border.color { ColorAnimation { duration: 120 } }

                            Row {
                                id: pillInnerRow
                                anchors.centerIn: parent
                                spacing: 5

                                Image {
                                    width: 12
                                    height: 12
                                    source: root.getCatSvg(modelData.id, root.currentCategory === modelData.id)
                                    sourceSize: Qt.size(24, 24)
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    id: catText
                                    text: modelData.label
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: (root.currentCategory === modelData.id) ? Font.Bold : Font.Medium
                                    color: (root.currentCategory === modelData.id) ? Theme.foreground : Theme.alpha(Theme.foreground, 0.68)
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                id: pillMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.currentCategory = modelData.id
                                    root.updateFilter()
                                    grid.contentY = 0
                                    searchInput.forceActiveFocus()
                                }
                            }
                        }
                    }
                }

                WheelHandler {
                    target: catFlickable
                    orientation: Qt.Horizontal
                    onWheel: function(event) {
                        var delta = event.angleDelta.y || event.angleDelta.x
                        catFlickable.contentX = Math.max(0, Math.min(catFlickable.contentWidth - catFlickable.width, catFlickable.contentX - delta * 0.8))
                    }
                }
            }

            // ── 4. EMOJI TILES GRID ──────────────────────────────────────────
            Item {
                width: parent.width
                height: 315
                clip: true

                GridView {
                    id: grid
                    anchors.fill: parent
                    anchors.rightMargin: 6
                    anchors.topMargin: 2
                    anchors.bottomMargin: 2
                    cellWidth: 48
                    cellHeight: 48
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.filteredEmojis

                    ScrollBar.vertical: ScrollBar {
                        width: 4
                        policy: ScrollBar.AsNeeded
                    }

                    delegate: Item {
                        width: 48
                        height: 48

                        required property var modelData
                        required property int index

                        readonly property bool isSelected: index === root.selectedIndex

                        Rectangle {
                            id: tile
                            anchors.centerIn: parent
                            width: 42
                            height: 42
                            radius: 10
                            color: (tileMouse.containsMouse || isSelected) ? Theme.alpha(Theme.accent, 0.25) : "transparent"
                            border.color: (tileMouse.containsMouse || isSelected) ? Theme.alpha(Theme.accent, 0.60) : "transparent"
                            border.width: 1
                            scale: tileMouse.pressed ? 0.90 : ((tileMouse.containsMouse || isSelected) ? 1.12 : 1.0)

                            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 110 } }
                            Behavior on border.color { ColorAnimation { duration: 110 } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.emoji || ""
                                font.family: "Noto Color Emoji"
                                font.pixelSize: 22
                            }

                            MouseArea {
                                id: tileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: {
                                    root.selectedIndex = index
                                    root.hoveredEmojiData = modelData
                                }
                                onClicked: {
                                    root.chooseEmoji(modelData.emoji)
                                }
                            }
                        }
                    }
                }

                // Empty state when search yields no matches
                Column {
                    anchors.centerIn: parent
                    spacing: 8
                    visible: root.filteredEmojis.length === 0

                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 34
                        height: 34
                        sourceSize: Qt.size(68, 68)
                        source: (root.currentCategory === "recent" && root.recentEmojiChars.length === 0) ? root.sparkleSvg : root.searchAccentSvg
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: (root.currentCategory === "recent" && root.recentEmojiChars.length === 0)
                              ? "No recently used emojis yet"
                              : "No emojis matching \"" + root.searchQuery + "\""
                        font.family: "Outfit"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: Theme.alpha(Theme.foreground, 0.70)
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: (root.currentCategory === "recent" && root.recentEmojiChars.length === 0)
                              ? "Pick any emoji from other tabs and it will appear here!"
                              : "Try a different search word or category filter"
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: Theme.alpha(Theme.foreground, 0.40)
                    }
                }
            }

            // ── 5. BOTTOM DETAIL / ACTION STATUS BAR ─────────────────────────
            Rectangle {
                width: parent.width
                height: 42
                radius: 12
                color: Theme.alpha(Theme.foreground, 0.04)
                border.color: Theme.alpha(Theme.foreground, 0.08)
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10

                    // Hovered Emoji Icon
                    Item {
                        width: 24
                        height: 24
                        Layout.alignment: Qt.AlignVCenter
                        Text {
                            anchors.centerIn: parent
                            visible: Boolean(root.hoveredEmojiData && root.hoveredEmojiData.emoji)
                            text: root.hoveredEmojiData ? root.hoveredEmojiData.emoji : ""
                            font.family: "Noto Color Emoji"
                            font.pixelSize: 20
                        }
                        Image {
                            anchors.centerIn: parent
                            visible: !root.hoveredEmojiData || !root.hoveredEmojiData.emoji
                            width: 18
                            height: 18
                            source: root.bulbSvg
                            sourceSize: Qt.size(36, 36)
                        }
                    }

                    // Hovered Emoji Details
                    Column {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 1

                        Text {
                            width: parent.width
                            text: {
                                if (root.hoveredEmojiData) {
                                    var n = root.hoveredEmojiData.name || "Emoji"
                                    return n.charAt(0).toUpperCase() + n.slice(1)
                                }
                                return "Hover over any emoji for preview"
                            }
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: Theme.foreground
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: {
                                if (root.hoveredEmojiData && root.hoveredEmojiData.keywords) {
                                    return root.hoveredEmojiData.category + " • " + root.hoveredEmojiData.keywords.slice(0, 4).join(", ")
                                }
                                return "Press Super + Shift + D anytime to open"
                            }
                            font.family: "Outfit"
                            font.pixelSize: 10
                            color: Theme.alpha(Theme.foreground, 0.50)
                            elide: Text.ElideRight
                        }
                    }

                    // Paste Hint Pill
                    Rectangle {
                        height: 24
                        width: pasteHintText.implicitWidth + 16
                        radius: 12
                        color: Theme.alpha(Theme.accent, 0.20)
                        border.color: Theme.alpha(Theme.accent, 0.40)
                        border.width: 1

                        Text {
                            id: pasteHintText
                            anchors.centerIn: parent
                            text: "Click to Paste ↵"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: Font.Bold
                            color: Theme.accent
                        }
                    }
                }
            }
        }
    }
}
